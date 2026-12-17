import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/database_provider.dart';
import '../../data/library_position_store.dart';
import '../../luts/lut_service.dart';
import '../../playback/queue/queue_builder.dart';
import '../../playback/repeat/repeat_controller.dart';
import '../../playback/session/playback_session.dart';
import '../player/lut_sheet.dart';

class NativeCrossfadeScreen extends ConsumerStatefulWidget {
  const NativeCrossfadeScreen({
    required this.clips,
    this.initialIndex = 0,
    this.fadeDuration = const Duration(milliseconds: 3000),
    this.hold = const Duration(seconds: 9),
    this.loop = false,
    this.kiosk = false,
    this.preferSoftware = false,
    this.repeatCount = 1,
    this.cutMode = false,
    this.positionStore,
    this.queueMode = QueueMode.sequential,
    super.key,
  }) : assert(clips.length >= 2);

  final List<PlaybackClip> clips;
  final int initialIndex;
  final Duration fadeDuration;
  final Duration hold;
  final bool loop;
  final bool kiosk;
  final bool preferSoftware;
  final int repeatCount;
  final bool cutMode;
  final PlaybackPositionStore? positionStore;
  final QueueMode queueMode;

  @override
  ConsumerState<NativeCrossfadeScreen> createState() =>
      _NativeCrossfadeScreenState();
}

class _NativeCrossfadeScreenState extends ConsumerState<NativeCrossfadeScreen> {
  late final LutService _lutService = LutService(
    repository: ref.read(libraryRepositoryProvider),
  );
  LutSelection _lutSelection = const LutSelection(
    null,
    LutService.defaultIntensity,
  );
  bool get _hdrClip => widget.clips.any((clip) => clip.isHdr);
  MethodChannel? _channel;
  PlaybackSession? _session;
  Timer? _holdTimer;
  final Set<int> _readySlots = {};
  final Map<int, Duration> _durations = {};
  final Map<int, int> _slotStartMs = {};
  final Map<int, Duration> _positions = {};
  int _active = 0;
  bool _running = false;
  bool _waitingForReady = false;
  bool _forceSkip = false;
  String _status = 'Preparing';
  String? _error;
  Map<Object?, Object?>? _metrics;

  @override
  void initState() {
    super.initState();
    if (widget.kiosk) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
      unawaited(WakelockPlus.enable());
    }
  }

  int get _initialIndex {
    if (widget.initialIndex < 0) return 0;
    if (widget.initialIndex >= widget.clips.length) {
      return widget.clips.length - 1;
    }
    return widget.initialIndex;
  }

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('loopdrift/crossfade_$id');
    _channel = channel;
    final session = PlaybackSession(
      store:
          widget.positionStore ??
          LibraryPositionStore(ref.read(libraryRepositoryProvider)),
    );
    _session = session;
    channel.setMethodCallHandler(_handle);
    unawaited(_restoreLut());
    unawaited(_start(session));
  }

  Future<void> _start(PlaybackSession session) async {
    await session.startExternal(
      clips: widget.clips,
      mode: widget.queueMode,
      firstClipId: widget.clips[_initialIndex].key,
      repeatCount: widget.repeatCount,
    );
    if (!mounted) return;
    final first = session.currentClip;
    if (first == null) return;
    await _prepare(
      0,
      first,
      visible: true,
      preloadOnly: false,
      startPositionMs: session.position.inMilliseconds,
    );
    final next = session.peekNextClip(allowRefill: widget.loop);
    if (next == null) return;
    final startMs = await session.startPositionFor(next);
    await _prepare(
      1,
      next,
      visible: false,
      preloadOnly: true,
      startPositionMs: startMs,
    );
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
      await _channel?.invokeMethod('setLut', {'path': null});
      return;
    }
    try {
      final file = await _lutService.blendedFile(
        option,
        _lutSelection.intensity,
      );
      if (!mounted) return;
      await _channel?.invokeMethod('setLut', {'path': file.path});
    } catch (error) {
      if (mounted) setState(() => _error = 'LUT failed: $error');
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
      if (mounted) setState(() => _error = 'LUT import failed: $error');
      return null;
    }
  }

  Future<void> _prepare(
    int slot,
    PlaybackClip clip, {
    required bool visible,
    required bool preloadOnly,
    required int startPositionMs,
  }) async {
    _readySlots.remove(slot);
    _slotStartMs[slot] = startPositionMs;
    _positions[slot] = Duration(milliseconds: startPositionMs);
    await _channel?.invokeMethod('prepare', {
      'index': slot,
      'uri': clip.locator,
      'preferSoftware': widget.preferSoftware,
      'visible': visible,
      'preloadOnly': preloadOnly,
      'startPositionMs': startPositionMs,
    });
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'ready':
        final args = call.arguments as Map<Object?, Object?>?;
        final index = (args?['index'] as num?)?.toInt() ?? 0;
        _durations[index] = Duration(
          milliseconds: (args?['durationMs'] as num?)?.toInt() ?? 0,
        );
        _readySlots.add(index);
        if (_forceSkip && index == 1 - _active) {
          _forceSkip = false;
          _waitingForReady = false;
          _scheduleCrossfade(index, holdOverride: Duration.zero);
        } else if (!_running &&
            _readySlots.contains(0) &&
            _readySlots.contains(1)) {
          _running = true;
          _scheduleCrossfade(1);
        } else if (_waitingForReady && index == 1 - _active) {
          _waitingForReady = false;
          _scheduleCrossfade(index);
        }
      case 'metrics':
        final args = call.arguments as Map<Object?, Object?>?;
        _active = (args?['to'] as num?)?.toInt() ?? (1 - _active);
        if (mounted) {
          setState(() {
            _metrics = args;
            _status = 'Playing';
          });
        }
        final session = _session;
        if (session == null) return;
        await session.advanceExternal(
          positionMs: _positions[_active]?.inMilliseconds ?? 0,
          durationMs: _durations[_active]?.inMilliseconds ?? 0,
          allowRefill: widget.loop,
        );
        final next = session.peekNextClip(allowRefill: widget.loop);
        if (next == null) {
          if (mounted) setState(() => _status = 'Done');
          return;
        }
        final standby = 1 - _active;
        _waitingForReady = true;
        if (mounted) setState(() => _status = 'Preloading');
        final startMs = await session.startPositionFor(next);
        await _prepare(
          standby,
          next,
          visible: false,
          preloadOnly: true,
          startPositionMs: startMs,
        );
      case 'position':
        final args = call.arguments as Map<Object?, Object?>?;
        final slot = (args?['index'] as num?)?.toInt();
        if (slot == null || slot != _active) return;
        _positions[slot] = Duration(
          milliseconds: (args?['positionMs'] as num?)?.toInt() ?? 0,
        );
        final durationMs = (args?['durationMs'] as num?)?.toInt() ?? 0;
        if (durationMs > 0) {
          _durations[slot] = Duration(milliseconds: durationMs);
        }
        unawaited(
          _session?.updatePosition(
            _positions[slot]!,
            duration: _durations[slot],
          ),
        );
      case 'error':
        final args = call.arguments as Map<Object?, Object?>?;
        final index = (args?['index'] as num?)?.toInt();
        if (mounted) {
          setState(() {
            _error = '${args?['message'] ?? 'Playback failed'}';
          });
        }
        if (index != null && index == 1 - _active) {
          final standby = index;
          final session = _session;
          final next = session?.peekNextClip(allowRefill: widget.loop);
          if (session == null || next == null) return;
          _waitingForReady = true;
          final startMs = await session.startPositionFor(next);
          await _prepare(
            standby,
            next,
            visible: false,
            preloadOnly: true,
            startPositionMs: startMs,
          );
        }
    }
  }

  void _scheduleCrossfade(int to, {Duration? holdOverride}) {
    _holdTimer?.cancel();
    final activeDuration = _durations[_active] ?? Duration.zero;
    final startMs = _slotStartMs[_active] ?? 0;
    final repeatCount = _session?.repeatCount ?? widget.repeatCount;
    final plays = repeatCount == RepeatController.infinite || repeatCount < 1
        ? 1
        : repeatCount;
    var hold =
        holdOverride ??
        (activeDuration > Duration.zero
            ? activeDuration * plays -
                  Duration(milliseconds: startMs) -
                  widget.fadeDuration -
                  const Duration(milliseconds: 150)
            : widget.hold);
    if (hold.isNegative) hold = Duration.zero;
    if (mounted) setState(() => _status = 'Crossfading');
    _holdTimer = Timer(hold, () {
      unawaited(
        _channel?.invokeMethod(widget.cutMode ? 'cut' : 'crossfade', {
          'to': to,
          'durationMs': widget.fadeDuration.inMilliseconds,
        }),
      );
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    unawaited(_session?.saveOnExit());
    final channel = _channel;
    if (channel != null) {
      channel.setMethodCallHandler(null);
      unawaited(channel.invokeMethod('dispose'));
    }
    if (widget.kiosk) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
      unawaited(WakelockPlus.disable());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _metrics;
    return Scaffold(
      appBar: widget.kiosk
          ? null
          : AppBar(
              title: const Text('Crossfade'),
              actions: [
                IconButton(
                  onPressed: _openLut,
                  icon: const Icon(Icons.palette),
                  tooltip: 'LUT',
                ),
              ],
            ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AndroidView(
            viewType: 'loopdrift/crossfade',
            onPlatformViewCreated: _onPlatformViewCreated,
            layoutDirection: TextDirection.ltr,
          ),
          if (!widget.kiosk && _error != null)
            Positioned(
              left: 24,
              right: 24,
              top: 24,
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (!widget.kiosk)
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Card(
                color: Colors.black54,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_status),
                      if (metrics != null) ...[
                        const SizedBox(height: 8),
                        Text('preload A ${metrics['preloadA']} ms'),
                        Text('preload B ${metrics['preloadB']} ms'),
                        Text('fade ${metrics['fadeMs']} ms'),
                        Text(
                          'drops A ${metrics['dropsA']}, '
                          'B ${metrics['dropsB']}',
                        ),
                      ],
                      Text(
                        'fade target ${widget.fadeDuration.inMilliseconds} ms',
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
