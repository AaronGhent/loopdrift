import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database_provider.dart';
import '../../luts/lut_service.dart';
import '../../playback/resume/resume_policy.dart';
import '../../playback/session/playback_session.dart';
import '../../sources/stream/stream_lifecycle.dart';
import '../../sources/stream/stream_probe.dart';
import '../../sources/stream/stream_url.dart';
import '../player/lut_sheet.dart';
import '../player/player_gestures.dart';

class NativeSinglePlayerScreen extends ConsumerStatefulWidget {
  const NativeSinglePlayerScreen({
    required this.clip,
    this.positionStore,
    super.key,
  });

  final PlaybackClip clip;
  final PlaybackPositionStore? positionStore;

  @override
  ConsumerState<NativeSinglePlayerScreen> createState() =>
      _NativeSinglePlayerScreenState();
}

class _NativeSinglePlayerScreenState
    extends ConsumerState<NativeSinglePlayerScreen> {
  late final LutService _lutService = LutService(
    repository: ref.read(libraryRepositoryProvider),
  );
  LutSelection _lutSelection = const LutSelection(
    null,
    LutService.defaultIntensity,
  );
  MethodChannel? _channel;
  Timer? _timer;
  String _status = 'Preparing';
  String? _error;
  Map<Object?, Object?>? _metrics;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  bool _controlsVisible = true;
  int _lastSavedMs = 0;
  StreamWatchdog? _watchdog;
  Timer? _watchdogTimer;
  Timer? _reconnectTimer;
  Timer? _liveTimer;
  final ReconnectBackoff _backoff = ReconnectBackoff();
  bool _reconnecting = false;
  bool _liveDetected = false;
  bool? _probeLive;

  bool get _isStream => StreamLocator.isStream(widget.clip.locator);
  bool get _live => widget.clip.isLive || _liveDetected || _probeLive == true;

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('loopdrift/crossfade_$id');
    _channel = channel;
    channel.setMethodCallHandler(_handle);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _poll(channel));
    unawaited(_restoreLut());
    unawaited(_start(channel));
  }

  Future<void> _restoreLut() async {
    final selection = await _lutService.loadSelection();
    if (!mounted) return;
    setState(() => _lutSelection = selection);
    await _applyLut();
  }

  Future<void> _applyLut() async {
    final option = _lutSelection.option;
    if (option == null || widget.clip.isHdr) {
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
      hdr: widget.clip.isHdr,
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

  Future<void> _start(MethodChannel channel) async {
    final clip = widget.clip;
    final store = widget.positionStore;
    var startMs = 0;
    if (store != null && clip.savePosition && !clip.isLive) {
      final saved = await store.positionFor(clip.key);
      final decision = ResumePolicy.decide(
        positionMs: saved?.positionMs ?? 0,
        durationMs: saved?.durationMs ?? 0,
        isLive: clip.isLive,
        firstPlay: true,
      );
      if (decision == ResumeDecision.resume) {
        startMs = saved?.positionMs ?? 0;
      }
    }
    _position = Duration(milliseconds: startMs);
    _lastSavedMs = startMs;
    if (_isStream) {
      _startWatchdog();
      unawaited(_detectLive());
    }
    await _prepare(channel, startMs);
    await _applyLut();
  }

  Future<void> _detectLive() async {
    if (!_isStream || widget.clip.isLive) return;
    final uri = Uri.tryParse(widget.clip.locator);
    if (uri == null) return;
    final live = await StreamProbe.detectLive(
      uri,
      headers: widget.clip.httpHeaders,
    );
    if (!mounted) return;
    setState(() => _probeLive = live);
  }

  Future<void> _prepare(MethodChannel channel, int startMs) {
    final clip = widget.clip;
    return channel.invokeMethod('prepare', {
      'index': 0,
      'uri': clip.locator,
      'preferSoftware': false,
      'startPositionMs': startMs,
      'headers': clip.httpHeaders,
      'mimeType': StreamLocator.mimeTypeFor(clip.locator),
    });
  }

  void _startWatchdog() {
    if (!_isStream) return;
    _watchdog = StreamWatchdog()..start();
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _tickWatchdog();
    });
  }

  void _tickWatchdog() {
    if (!mounted || _reconnecting) return;
    final watchdog = _watchdog;
    if (watchdog == null) return;
    if (_position > Duration.zero) {
      _clearStreamLoading();
      return;
    }
    if (watchdog.tick(const Duration(milliseconds: 500)) ==
        WatchdogAction.fail) {
      _handleStreamFailure('Stream timed out.');
    }
  }

  void _onStreamProgress() {
    if (_watchdogTimer != null ||
        _status != 'Playing' ||
        _error != null ||
        _reconnecting) {
      _clearStreamLoading();
    }
  }

  void _clearStreamLoading() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _watchdog = null;
    _backoff.reset();
    _reconnecting = false;
    if (!mounted) return;
    if (_status != 'Playing' || _error != null) {
      setState(() {
        if (_error == null) _status = 'Playing';
        _error = null;
      });
    }
  }

  void _handleStreamFailure(String message) {
    if (!mounted) return;
    if (!_isStream) {
      setState(() {
        _error = message;
        _status = 'Error';
      });
      return;
    }
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _liveTimer?.cancel();
    _reconnectTimer?.cancel();
    if (_backoff.exhausted) {
      setState(() {
        _reconnecting = false;
        _status = 'Error';
        _error = '$message Reconnect attempts exhausted.';
      });
      return;
    }
    final delay = _backoff.next();
    setState(() {
      _reconnecting = true;
      _error = null;
      _status = 'Reconnecting in ${delay.inSeconds}s';
    });
    _reconnectTimer = Timer(delay, () {
      if (mounted) unawaited(_retryStream());
    });
  }

  Future<void> _retryStream() async {
    final channel = _channel;
    if (!mounted || channel == null || !_isStream) return;
    setState(() {
      _reconnecting = false;
      _status = 'Reconnecting';
      _error = null;
      _duration = Duration.zero;
      _position = Duration.zero;
    });
    _startWatchdog();
    try {
      await _prepare(channel, 0);
    } catch (error) {
      _handleStreamFailure('$error');
    }
  }

  void _maybeDetectLive() {
    if (!_isStream || widget.clip.isLive) return;
    if (_duration > Duration.zero) {
      _liveTimer?.cancel();
      _liveTimer = null;
      if (_liveDetected && mounted) {
        setState(() => _liveDetected = false);
      }
      return;
    }
    if (_playing && _position > Duration.zero && _liveTimer == null) {
      _liveTimer = Timer(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        _liveTimer = null;
        if (_isStream &&
            _duration <= Duration.zero &&
            _position > Duration.zero &&
            !_liveDetected) {
          setState(() => _liveDetected = true);
        }
      });
    }
  }

  Future<void> _savePosition({bool force = false}) async {
    final store = widget.positionStore;
    final clip = widget.clip;
    if (store == null || !clip.savePosition || clip.isLive) return;
    final positionMs = _position.inMilliseconds;
    if (!force && positionMs - _lastSavedMs < 5000) return;
    _lastSavedMs = positionMs;
    await store.savePosition(
      clipKey: clip.key,
      positionMs: positionMs,
      durationMs: _duration.inMilliseconds,
    );
  }

  Future<void> _handle(MethodCall call) async {
    switch (call.method) {
      case 'ready':
        _clearStreamLoading();
        if (mounted) setState(() => _status = 'Playing');
        await _channel?.invokeMethod('setRepeat', {'repeat': false});
      case 'position':
        final args = call.arguments as Map<Object?, Object?>?;
        final rawPosition = (args?['positionMs'] as num?)?.toInt() ?? 0;
        final rawDuration = (args?['durationMs'] as num?)?.toInt() ?? 0;
        final nativeLive = args?['live'] as bool? ?? false;
        final seekable = args?['seekable'] as bool?;
        if (mounted) {
          setState(() {
            _position = Duration(
              milliseconds: rawPosition < 0 ? 0 : rawPosition,
            );
            _duration = Duration(
              milliseconds: rawDuration > 0 ? rawDuration : 0,
            );
            _playing = args?['playing'] as bool? ?? false;
            if (_isStream && !widget.clip.isLive) {
              final detected = nativeLive || seekable == false;
              if (detected) _liveDetected = true;
            }
          });
        }
        unawaited(_savePosition());
        if (_isStream) {
          if (_position > Duration.zero) _onStreamProgress();
          _maybeDetectLive();
        }
      case 'error':
        final args = call.arguments as Map<Object?, Object?>?;
        final message = '${args?['message'] ?? 'Playback failed'}';
        if (_isStream) {
          _handleStreamFailure(message);
        } else if (mounted) {
          setState(() {
            _error = message;
            _status = 'Error';
          });
        }
    }
  }

  Future<void> _poll(MethodChannel channel) async {
    try {
      final value = await channel.invokeMethod<Map<Object?, Object?>>(
        'metrics',
      );
      if (mounted && value != null) {
        setState(() => _metrics = value);
      }
    } catch (_) {}
  }

  Future<void> _togglePlay() async {
    await _channel?.invokeMethod(_playing ? 'pause' : 'play');
  }

  Future<void> _seek(double value) async {
    await _channel?.invokeMethod('seek', {'positionMs': value.round()});
  }

  void _handleTap() {
    if (mounted) setState(() => _controlsVisible = !_controlsVisible);
  }

  void _seekBy(Duration delta) {
    if (_live) return;
    var target = _position + delta;
    if (target.isNegative) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;
    _position = target;
    unawaited(_seek(target.inMilliseconds.toDouble()));
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _watchdogTimer?.cancel();
    _reconnectTimer?.cancel();
    _liveTimer?.cancel();
    unawaited(_savePosition(force: true));
    final channel = _channel;
    if (channel != null) {
      channel.setMethodCallHandler(null);
      unawaited(channel.invokeMethod('dispose'));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _metrics;
    final maxMs = _duration.inMilliseconds <= 0
        ? 1.0
        : _duration.inMilliseconds.toDouble();
    final positionMs = _position.inMilliseconds.toDouble().clamp(0.0, maxMs);
    final live = _live;

    return Scaffold(
      appBar: _controlsVisible
          ? AppBar(
              title: Text(widget.clip.name),
              actions: [
                IconButton(
                  onPressed: _openLut,
                  icon: const Icon(Icons.palette),
                  tooltip: 'LUT',
                ),
              ],
            )
          : null,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AndroidView(
            viewType: 'loopdrift/crossfade',
            onPlatformViewCreated: _onPlatformViewCreated,
            layoutDirection: TextDirection.ltr,
          ),
          Positioned.fill(
            child: PlayerGestureArea(
              onTap: _handleTap,
              onDoubleTapSeek: _seekBy,
              child: const SizedBox.expand(),
            ),
          ),
          if (_error != null)
            Positioned(
              left: 24,
              right: 24,
              top: 24,
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (_controlsVisible)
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
                        const SizedBox(height: 4),
                        Text(
                          'frames A ${metrics['framesA']}, '
                          'drops A ${metrics['dropsA']}',
                        ),
                      ],
                      Row(
                        children: [
                          IconButton(
                            onPressed: _togglePlay,
                            icon: Icon(
                              _playing ? Icons.pause : Icons.play_arrow,
                            ),
                            tooltip: _playing ? 'Pause' : 'Play',
                          ),
                          if (!live) ...[
                            Expanded(
                              child: Slider(
                                value: positionMs,
                                max: maxMs,
                                onChanged: _seek,
                              ),
                            ),
                            Text(
                              _format(_position),
                              key: const Key('position-text'),
                            ),
                            const SizedBox(width: 8),
                            Text(_format(_duration)),
                          ] else ...[
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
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

  String _format(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}
