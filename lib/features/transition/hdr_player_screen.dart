import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database_provider.dart';
import '../../data/library_position_store.dart';
import '../../playback/backend/media3_hdr_backend.dart';
import '../../playback/queue/queue_builder.dart';
import '../../playback/repeat/repeat_controller.dart';
import '../../playback/session/playback_session.dart';
import '../player/player_gestures.dart';
import '../player/player_screen.dart';

class HdrPlayerScreen extends ConsumerStatefulWidget {
  const HdrPlayerScreen({
    required this.clips,
    this.initialIndex = 0,
    this.mode = QueueMode.sequential,
    this.repeatCount = 1,
    this.kiosk = false,
    super.key,
  }) : assert(clips.length > 0),
       assert(initialIndex >= 0 && initialIndex < clips.length);

  final List<PlaybackClip> clips;
  final int initialIndex;
  final QueueMode mode;
  final int repeatCount;
  final bool kiosk;

  @override
  ConsumerState<HdrPlayerScreen> createState() => _HdrPlayerScreenState();
}

class _HdrPlayerScreenState extends ConsumerState<HdrPlayerScreen> {
  MethodChannel? _channel;
  PlaybackSession? _session;
  late PlaybackClip _currentClip = widget.clips[widget.initialIndex];
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _ready = false;
  bool _chromeVisible = true;
  bool _fellBack = false;
  late int _repeatCount = widget.repeatCount;
  String _status = 'Opening';
  String? _error;
  String? _readyInfo;

  bool get _hdrClip => widget.clips.any((clip) => clip.isHdr);

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) {
      channel.setMethodCallHandler(null);
    }
    unawaited(_stopSession());
    _position.dispose();
    super.dispose();
  }

  Future<void> _stopSession() async {
    try {
      await _session?.saveOnExit();
    } catch (_) {}
  }

  void _onViewCreated(int id) {
    final channel = MethodChannel('loopdrift/hdr_$id');
    _channel = channel;
    channel.setMethodCallHandler(_handleEvent);
    _session = PlaybackSession(
      backend: Media3HdrBackend(channel),
      store: LibraryPositionStore(ref.read(libraryRepositoryProvider)),
    );
    unawaited(_start());
  }

  Future<void> _start() async {
    final session = _session;
    if (session == null) return;
    try {
      await session.start(
        clips: widget.clips,
        mode: widget.mode,
        firstClipId: widget.clips[widget.initialIndex].key,
      );
      if (_repeatCount != 1) {
        await session.setRepeat(_repeatCount);
      }
      _syncClip();
    } catch (error) {
      _fallbackToSdr('$error');
    }
  }

  void _syncClip() {
    final key = _session?.currentClipKey;
    if (key == null) return;
    final clip = widget.clips.firstWhere(
      (entry) => entry.key == key,
      orElse: () => widget.clips[widget.initialIndex],
    );
    if (!mounted) return;
    _position.value = _session?.position ?? Duration.zero;
    setState(() {
      _currentClip = clip;
      _duration = Duration.zero;
      _ready = false;
      _status = 'Opening ${clip.name}';
      _readyInfo = null;
      _error = null;
    });
  }

  Future<void> _handleEvent(MethodCall call) async {
    final args = call.arguments is Map
        ? call.arguments as Map<Object?, Object?>
        : <Object?, Object?>{};
    switch (call.method) {
      case 'position':
        final position = Duration(
          milliseconds: (args['positionMs'] as num?)?.toInt() ?? 0,
        );
        final duration = Duration(
          milliseconds: (args['durationMs'] as num?)?.toInt() ?? 0,
        );
        final playing = args['playing'] as bool? ?? false;
        _position.value = position < Duration.zero ? Duration.zero : position;
        _duration = duration < Duration.zero ? Duration.zero : duration;
        if (mounted && playing != _playing) {
          setState(() => _playing = playing);
        }
        await _session?.updatePosition(_position.value, duration: _duration);
      case 'ready':
        if (!mounted) return;
        final width = (args['width'] as num?)?.toInt() ?? 0;
        final height = (args['height'] as num?)?.toInt() ?? 0;
        final duration = Duration(
          milliseconds: (args['durationMs'] as num?)?.toInt() ?? 0,
        );
        if (duration > Duration.zero) _duration = duration;
        setState(() {
          _ready = true;
          _status = 'Media3 HDR';
          _readyInfo = '${width}x$height';
        });
      case 'ended':
        await _onEnded();
      case 'error':
        final message =
            '${args['code'] ?? 'ERROR'}: ${args['message'] ?? 'Media3 failed'}';
        _fallbackToSdr(message);
    }
  }

  Future<void> _onEnded() async {
    final session = _session;
    if (session == null) return;
    try {
      await session.next();
      _syncClip();
    } catch (error) {
      _fallbackToSdr('$error');
    }
  }

  void _fallbackToSdr(String reason) {
    if (_fellBack || !mounted) return;
    _fellBack = true;
    final index = widget.clips.indexWhere(
      (clip) => clip.key == _currentClip.key,
    );
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'HDR backend unavailable. Using SDR tone mapping. $reason',
        ),
      ),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(
          clips: widget.clips,
          initialIndex: index < 0 ? widget.initialIndex : index,
          mode: widget.mode,
          repeatCount: widget.repeatCount,
          kiosk: widget.kiosk,
        ),
      ),
    );
  }

  void _userInteraction() {
    if (!_chromeVisible && mounted) {
      setState(() => _chromeVisible = true);
    }
  }

  void _handleTap() {
    if (mounted) setState(() => _chromeVisible = !_chromeVisible);
  }

  void _seekBy(Duration delta) {
    var target = _position.value + delta;
    if (target.isNegative) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;
    _position.value = target;
    unawaited(_seekTo(target.inMilliseconds.toDouble()));
    _userInteraction();
  }

  Future<void> _seekTo(double positionMs) async {
    final position = Duration(milliseconds: positionMs.round());
    _position.value = position;
    await _channel?.invokeMethod('seek', {'positionMs': positionMs.round()});
    await _session?.updatePosition(position, duration: _duration);
  }

  Future<void> _togglePlay() async {
    final next = !_playing;
    await _channel?.invokeMethod(next ? 'play' : 'pause');
    if (mounted) setState(() => _playing = next);
  }

  Future<void> _previous() async {
    try {
      await _session?.previous();
      _syncClip();
    } catch (error) {
      _fallbackToSdr('$error');
    }
  }

  Future<void> _next() async {
    try {
      await _session?.next();
      _syncClip();
    } catch (error) {
      _fallbackToSdr('$error');
    }
  }

  Future<void> _cycleRepeat() async {
    const presets = RepeatController.presets;
    final index = presets.indexOf(_repeatCount);
    final next = presets[(index + 1) % presets.length];
    await _session?.setRepeat(next);
    if (mounted) setState(() => _repeatCount = next);
  }

  String get _repeatLabel {
    if (_repeatCount == RepeatController.infinite) return 'infinite';
    return '$_repeatCount';
  }

  String _format(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final showChrome = _chromeVisible;
    final maxMs = _duration.inMilliseconds <= 0
        ? 1.0
        : _duration.inMilliseconds.toDouble();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: showChrome
          ? AppBar(
              title: Row(
                children: [
                  if (_hdrClip)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade700,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'HDR',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_currentClip.name)),
                ],
              ),
            )
          : null,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PlatformViewLink(
            viewType: 'loopdrift/hdr',
            onCreatePlatformView: (params) {
              final controller = PlatformViewsService.initExpensiveAndroidView(
                id: params.id,
                viewType: 'loopdrift/hdr',
                layoutDirection: TextDirection.ltr,
                creationParams: const <String, dynamic>{},
                creationParamsCodec: const StandardMessageCodec(),
              );
              controller.addOnPlatformViewCreatedListener(_onViewCreated);
              return controller;
            },
            surfaceFactory: (context, controller) {
              return AndroidViewSurface(
                controller: controller as AndroidViewController,
                gestureRecognizers:
                    const <Factory<OneSequenceGestureRecognizer>>{},
                hitTestBehavior: PlatformViewHitTestBehavior.opaque,
              );
            },
          ),
          Positioned.fill(
            child: PlayerGestureArea(
              onTap: _handleTap,
              onDoubleTapSeek: _seekBy,
              child: const SizedBox.expand(),
            ),
          ),
          if (_error != null || !_ready)
            Positioned(
              left: 16,
              right: 16,
              top: 16,
              child: Card(
                color: Colors.black54,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error ??
                        (_readyInfo == null ? _status : '$_status $_readyInfo'),
                    style: TextStyle(
                      color: _error != null ? Colors.red : Colors.amber,
                    ),
                  ),
                ),
              ),
            ),
          if (showChrome)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: SafeArea(
                top: false,
                child: ValueListenableBuilder<Duration>(
                  valueListenable: _position,
                  builder: (context, position, child) {
                    final positionMs = position.inMilliseconds.toDouble().clamp(
                      0.0,
                      maxMs,
                    );
                    return Card(
                      color: Colors.black54,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: _previous,
                              icon: const Icon(Icons.skip_previous),
                              tooltip: 'Previous',
                            ),
                            IconButton(
                              onPressed: _togglePlay,
                              icon: Icon(
                                _playing ? Icons.pause : Icons.play_arrow,
                              ),
                              tooltip: _playing ? 'Pause' : 'Play',
                            ),
                            IconButton(
                              onPressed: _next,
                              icon: const Icon(Icons.skip_next),
                              tooltip: 'Next',
                            ),
                            IconButton(
                              onPressed: _cycleRepeat,
                              icon: const Icon(Icons.repeat),
                              tooltip: 'Repeat $_repeatLabel',
                            ),
                            Expanded(
                              child: Slider(
                                value: positionMs,
                                max: maxMs,
                                onChanged: _seekTo,
                              ),
                            ),
                            Text(
                              _format(position),
                              key: const Key('position-text'),
                            ),
                            const SizedBox(width: 8),
                            Text(_format(_duration)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
