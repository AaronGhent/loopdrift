import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../data/database_provider.dart';
import '../../luts/lut_controller.dart';
import '../../luts/lut_service.dart';
import '../../playback/session/playback_session.dart';
import '../player/lut_sheet.dart';

class CrossfadeMetrics {
  const CrossfadeMetrics({
    required this.fromClip,
    required this.toClip,
    required this.preloadMs,
    required this.fadeMs,
    required this.dropsA,
    required this.dropsB,
  });

  final String fromClip;
  final String toClip;
  final int preloadMs;
  final int fadeMs;
  final int dropsA;
  final int dropsB;
}

class CrossfadeScreen extends ConsumerStatefulWidget {
  const CrossfadeScreen({
    required this.clips,
    this.fadeDuration = const Duration(milliseconds: 1500),
    this.cutMode = false,
    super.key,
  });

  final List<PlaybackClip> clips;
  final Duration fadeDuration;
  final bool cutMode;

  @override
  ConsumerState<CrossfadeScreen> createState() => _CrossfadeScreenState();
}

class _CrossfadeScreenState extends ConsumerState<CrossfadeScreen>
    with SingleTickerProviderStateMixin {
  late final Player _a = Player();
  late final Player _b = Player();
  late final VideoController _aController = VideoController(_a);
  late final VideoController _bController = VideoController(_b);
  late final LutService _lutService = LutService(
    repository: ref.read(libraryRepositoryProvider),
  );
  late final LutController _lutA = LutController(player: _a);
  late final LutController _lutB = LutController(player: _b);
  LutSelection _lutSelection = const LutSelection(
    null,
    LutService.defaultIntensity,
  );
  bool get _hdrClip => widget.clips.any((clip) => clip.isHdr);
  late final Widget _videoA = Video(
    controller: _aController,
    fit: BoxFit.contain,
    controls: (state) => const SizedBox.shrink(),
  );
  late final Widget _videoB = Video(
    controller: _bController,
    fit: BoxFit.contain,
    controls: (state) => const SizedBox.shrink(),
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: widget.fadeDuration,
  );
  final ValueNotifier<double> _blend = ValueNotifier(0);
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _activeIsA = true;
  bool _running = false;
  late bool _cutMode = widget.cutMode;
  String _status = 'Ready';
  String _currentClip = '';
  CrossfadeMetrics? _lastMetrics;

  @override
  void initState() {
    super.initState();
    _fade.addListener(() => _blend.value = _fade.value);
    _subscriptions
      ..add(_a.stream.error.listen(_onError))
      ..add(_b.stream.error.listen(_onError));
    unawaited(_restoreLut());
    unawaited(_run());
  }

  Future<void> _restoreLut() async {
    final selection = await _lutService.loadSelection();
    if (!mounted) return;
    setState(() => _lutSelection = selection);
    await _applyLut();
  }

  Future<void> _applyLut() async {
    final option = _lutSelection.option;
    if (option == null || _hdrClip) {
      await _lutA.applyFile(null);
      await _lutB.applyFile(null);
      return;
    }
    try {
      final file = await _lutService.blendedFile(
        option,
        _lutSelection.intensity,
      );
      if (!mounted) return;
      await _lutA.applyFile(file);
      await _lutB.applyFile(file);
    } catch (error) {
      if (mounted) setState(() => _status = 'LUT failed: $error');
    }
  }

  Future<void> _openLut() async {
    final options = await _lutService.available();
    if (!mounted) return;
    final result = await showLutSheet(
      context,
      options: options,
      hdr: _hdrClip,
      selected: _lutSelection.option,
      intensity: _lutSelection.intensity,
      onImport: _importLut,
    );
    if (result == null) return;
    await _lutService.saveSelection(result);
    if (mounted) setState(() => _lutSelection = result);
    await _applyLut();
  }

  Future<LutOption?> _importLut() async {
    try {
      return await _lutService.importCube();
    } catch (error) {
      if (mounted) setState(() => _status = 'LUT import failed: $error');
      return null;
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_a.dispose());
    unawaited(_b.dispose());
    _fade.dispose();
    _blend.dispose();
    super.dispose();
  }

  void _onError(String error) {
    if (mounted) setState(() => _status = error);
  }

  Future<int> _frameDrops(Player player) async {
    final platform = player.platform;
    if (platform is NativePlayer) {
      final value = await platform.getProperty('frame-drop-count');
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  Future<void> _run() async {
    if (_running || widget.clips.length < 2) return;
    _running = true;
    try {
      setState(() => _status = 'Opening ${widget.clips.first.name}');
      _currentClip = widget.clips.first.name;
      await _a.open(Media(widget.clips.first.locator));
      await _waitForVideo(_a);
      await _applyLut();
      await _a.play();
      _blend.value = 0;
      _activeIsA = true;

      for (var index = 1; index < widget.clips.length; index++) {
        await _crossfadeTo(widget.clips[index]);
      }
      setState(() => _status = 'Done');
    } catch (error) {
      if (mounted) setState(() => _status = 'Failed: $error');
    } finally {
      _running = false;
    }
  }

  Future<void> _crossfadeTo(PlaybackClip clip) async {
    final from = _activeIsA ? 'A' : 'B';
    final to = _activeIsA ? 'B' : 'A';
    final standby = _activeIsA ? _b : _a;
    final fromPlayer = _activeIsA ? _a : _b;
    final fromClip = _currentClip;

    setState(() => _status = 'Preloading ${clip.name} on $to');
    final preloadStart = DateTime.now();
    await standby.open(Media(clip.locator), play: false);
    await _waitForVideo(standby);
    await _applyLut();
    final preloadMs = DateTime.now().difference(preloadStart).inMilliseconds;
    await standby.play();

    final startDropsA = await _frameDrops(_a);
    final startDropsB = await _frameDrops(_b);
    final fadeStart = DateTime.now();
    if (_cutMode) {
      setState(() => _status = 'Cut $from to $to');
      _fade.value = _activeIsA ? 1 : 0;
      _blend.value = _fade.value;
    } else {
      setState(() => _status = 'Crossfade $from to $to');
      if (_activeIsA) {
        await _fade.forward(from: 0);
      } else {
        await _fade.reverse(from: 1);
      }
    }
    final fadeMs = DateTime.now().difference(fadeStart).inMilliseconds;

    await fromPlayer.stop();
    _activeIsA = !_activeIsA;
    _currentClip = clip.name;

    final endDropsA = await _frameDrops(_a);
    final endDropsB = await _frameDrops(_b);
    final metrics = CrossfadeMetrics(
      fromClip: fromClip,
      toClip: clip.name,
      preloadMs: preloadMs,
      fadeMs: fadeMs,
      dropsA: _dropDelta(startDropsA, endDropsA),
      dropsB: _dropDelta(startDropsB, endDropsB),
    );
    if (mounted) setState(() => _lastMetrics = metrics);
    debugPrint(
      'Loopdrift transition: mode=${_cutMode ? 'cut' : 'crossfade'} '
      'from=$from to=$to fromClip=$fromClip toClip=${clip.name} '
      'preloadMs=$preloadMs fadeMs=$fadeMs '
      'dropsA=${metrics.dropsA} dropsB=${metrics.dropsB} '
      'startA=$startDropsA endA=$endDropsA '
      'startB=$startDropsB endB=$endDropsB',
    );
  }

  int _dropDelta(int start, int end) => end >= start ? end - start : end;

  Future<void> _waitForVideo(Player player) async {
    await player.stream.videoParams
        .firstWhere((params) => params.w != null && params.h != null)
        .timeout(const Duration(seconds: 15));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transition test'),
        actions: [
          IconButton(
            onPressed: _openLut,
            icon: const Icon(Icons.palette),
            tooltip: 'LUT',
          ),
          IconButton(
            onPressed: () {
              setState(() => _cutMode = !_cutMode);
            },
            icon: Icon(_cutMode ? Icons.content_cut : Icons.gradient),
            tooltip: _cutMode ? 'Cut mode' : 'Crossfade mode',
          ),
          IconButton(
            onPressed: _running ? null : _run,
            icon: const Icon(Icons.replay),
            tooltip: 'Run again',
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ValueListenableBuilder<double>(
                  valueListenable: _blend,
                  child: _videoA,
                  builder: (context, value, child) {
                    return Opacity(opacity: 1 - value, child: child);
                  },
                ),
                ValueListenableBuilder<double>(
                  valueListenable: _blend,
                  child: _videoB,
                  builder: (context, value, child) {
                    return Opacity(opacity: value, child: child);
                  },
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: _MetricsPanel(
              status: _status,
              metrics: _lastMetrics,
              fadeDuration: widget.fadeDuration,
              cutMode: _cutMode,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsPanel extends StatelessWidget {
  const _MetricsPanel({
    required this.status,
    required this.metrics,
    required this.fadeDuration,
    required this.cutMode,
  });

  final String status;
  final CrossfadeMetrics? metrics;
  final Duration fadeDuration;
  final bool cutMode;

  @override
  Widget build(BuildContext context) {
    final metrics = this.metrics;
    return Card(
      color: Colors.black54,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(status),
            if (metrics != null) ...[
              const SizedBox(height: 8),
              Text('${metrics.fromClip} -> ${metrics.toClip}'),
              Text(
                'preload ${metrics.preloadMs} ms, '
                '${cutMode ? 'cut' : 'fade'} ${metrics.fadeMs} ms',
              ),
              Text('drops A ${metrics.dropsA}, B ${metrics.dropsB}'),
            ],
            const SizedBox(height: 8),
            Text(
              '${cutMode ? 'cut' : 'fade'} target '
              '${fadeDuration.inMilliseconds} ms',
            ),
          ],
        ),
      ),
    );
  }
}
