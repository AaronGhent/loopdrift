import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import '../../data/database_provider.dart';
import '../../data/library_position_store.dart';
import '../../luts/lut_controller.dart';
import '../../luts/lut_service.dart';
import '../../playback/backend/media_kit_backend.dart';
import '../../playback/queue/queue_builder.dart';
import '../../playback/repeat/repeat_controller.dart';
import '../../playback/session/playback_session.dart';
import '../../sources/stream/stream_lifecycle.dart';
import '../../sources/stream/stream_probe.dart';
import '../../sources/stream/stream_url.dart';
import '../kiosk/kiosk_controller.dart';
import 'lut_sheet.dart';
import 'player_gestures.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({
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
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final Player _player = Player();
  late final VideoController _controller = VideoController(_player);
  late final Widget _video = Video(
    controller: _controller,
    fit: BoxFit.contain,
    controls: (state) => const SizedBox.shrink(),
  );
  late final PlaybackSession _session;
  late final LutService _lutService = LutService(
    repository: ref.read(libraryRepositoryProvider),
  );
  late final LutController _lutController = LutController(player: _player);
  LutSelection _lutSelection = const LutSelection(
    null,
    LutService.defaultIntensity,
  );
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final KioskController _kiosk = KioskController();

  Timer? _kioskTimer;
  Timer? _hideChromeTimer;
  bool _chromeVisible = true;
  bool _fullScreen = false;
  final FocusNode _keyboardFocus = FocusNode(debugLabel: 'player');
  double _volume = 100;
  bool _muted = false;
  double _lastVolume = 100;
  late PlaybackClip _currentClip = widget.clips[widget.initialIndex];
  late int _repeatCount = widget.repeatCount;
  Duration _duration = Duration.zero;
  bool _playing = false;
  String? _error;
  DateTime _lastPositionUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  StreamWatchdog? _watchdog;
  Timer? _watchdogTimer;
  Timer? _reconnectTimer;
  Timer? _liveTimer;
  final ReconnectBackoff _backoff = ReconnectBackoff();
  bool _reconnecting = false;
  bool _liveDetected = false;
  bool? _probeLive;
  String? _statusMessage;

  bool get _isStreamClip => StreamLocator.isStream(_currentClip.locator);
  bool get _live => _currentClip.isLive || _liveDetected || _probeLive == true;
  bool get _desktop =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    if (widget.kiosk || _desktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _keyboardFocus.requestFocus();
      });
    }
    _session = PlaybackSession(
      backend: MediaKitPlaybackBackend(_player),
      store: LibraryPositionStore(ref.read(libraryRepositoryProvider)),
    );
    unawaited(_restoreLut());
    _subscriptions
      ..add(
        _player.stream.position.listen((value) {
          final now = DateTime.now();
          if (now.difference(_lastPositionUpdate) <
              const Duration(milliseconds: 100)) {
            return;
          }
          _lastPositionUpdate = now;
          _position.value = value;
          unawaited(_session.updatePosition(value, duration: _duration));
          if (_isStreamClip && value > Duration.zero) _onStreamProgress();
        }),
      )
      ..add(
        _player.stream.duration.listen((value) {
          if (mounted) {
            setState(() {
              _duration = value;
              if (_isStreamClip && value > Duration.zero) {
                _liveDetected = false;
              }
            });
          }
          if (_isStreamClip && value > Duration.zero) _liveTimer?.cancel();
        }),
      )
      ..add(
        _player.stream.playing.listen((value) {
          if (mounted) setState(() => _playing = value);
          if (value) {
            _scheduleChromeHide();
          } else {
            _hideChromeTimer?.cancel();
          }
          if (value && _isStreamClip && _duration <= Duration.zero) {
            _liveTimer?.cancel();
            _liveTimer = Timer(const Duration(milliseconds: 1500), () {
              if (!mounted) return;
              if (_isStreamClip &&
                  _duration <= Duration.zero &&
                  _position.value > Duration.zero &&
                  !_liveDetected) {
                setState(() => _liveDetected = true);
              }
            });
          }
        }),
      )
      ..add(
        _player.stream.completed.listen((completed) {
          if (completed) unawaited(_next());
        }),
      )
      ..add(
        _player.stream.error.listen((value) {
          if (_isStreamClip) {
            _handleStreamFailure(value.isEmpty ? 'Stream error.' : value);
          } else if (mounted) {
            setState(() => _error = value);
          }
        }),
      );

    if (widget.kiosk) {
      _kiosk.enter();
      unawaited(_enterKiosk());
      _kioskTimer = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => _tickKiosk(),
      );
    }

    unawaited(_start());
  }

  Future<void> _toggleFullScreen() async {
    if (!(Platform.isLinux || Platform.isWindows || Platform.isMacOS)) return;
    _userInteraction();
    try {
      final next = !_fullScreen;
      await windowManager.setFullScreen(next);
      if (mounted) setState(() => _fullScreen = next);
    } catch (_) {}
  }

  Future<void> _enterKiosk() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await _setWakelock(true);
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      try {
        await windowManager.setFullScreen(true);
        _fullScreen = true;
      } catch (_) {}
    }
  }

  Future<void> _exitKiosk() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await _setWakelock(false);
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      try {
        await windowManager.setFullScreen(false);
        _fullScreen = false;
      } catch (_) {}
    }
  }

  Future<void> _setWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  void _tickKiosk() {
    final action = _kiosk.tick(const Duration(milliseconds: 500));
    if (action == KioskAction.hideChrome && _chromeVisible && mounted) {
      setState(() => _chromeVisible = false);
    }
  }

  void _scheduleChromeHide() {
    _hideChromeTimer?.cancel();
    if (!mounted ||
        widget.kiosk ||
        !_playing ||
        _error != null ||
        _statusMessage != null) {
      return;
    }
    _hideChromeTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted || widget.kiosk || !_playing) return;
      if (_error != null || _statusMessage != null) return;
      if (_chromeVisible) setState(() => _chromeVisible = false);
    });
  }

  void _userInteraction() {
    _kiosk.interact();
    if (!_chromeVisible && mounted) {
      setState(() => _chromeVisible = true);
    }
    _scheduleChromeHide();
  }

  void _handleTap() {
    if (widget.kiosk) {
      _userInteraction();
      return;
    }
    if (!mounted) return;
    final next = !_chromeVisible;
    _hideChromeTimer?.cancel();
    setState(() => _chromeVisible = next);
    if (next) _scheduleChromeHide();
  }

  Future<void> _togglePlayPause() async {
    _userInteraction();
    if (_playing) {
      await _player.pause();
      _hideChromeTimer?.cancel();
      if (mounted) setState(() => _playing = false);
    } else {
      await _player.play();
      if (mounted) {
        setState(() => _playing = true);
        _scheduleChromeHide();
      }
    }
  }

  Future<void> _setVolume(double value) async {
    final next = value.clamp(0.0, 100.0);
    _volume = next;
    _muted = next <= 0;
    if (!_muted) _lastVolume = next;
    if (mounted) setState(() {});
    await _player.setVolume(next);
  }

  Future<void> _toggleMute() async {
    _userInteraction();
    if (_muted || _volume <= 0) {
      await _setVolume(_lastVolume <= 0 ? 100 : _lastVolume);
    } else {
      _lastVolume = _volume;
      await _setVolume(0);
    }
  }

  void _nudgeVolume(double delta) {
    _userInteraction();
    unawaited(_setVolume((_volume + delta).clamp(0.0, 100.0)));
  }

  void _seekBy(Duration delta) {
    if (_live) return;
    var target = _position.value + delta;
    if (target.isNegative) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;
    _position.value = target;
    unawaited(_player.seek(target));
    _userInteraction();
  }

  void _resetStreamState() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _liveTimer?.cancel();
    _liveTimer = null;
    _watchdog = null;
    _backoff.reset();
    _liveDetected = false;
    _probeLive = null;
    _reconnecting = false;
    _statusMessage = null;
    _error = null;
  }

  void _startWatchdog() {
    if (!_isStreamClip) return;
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
    if (_playing && _position.value > Duration.zero) {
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
        _statusMessage != null ||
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
    final needsRebuild =
        _statusMessage != null || _error != null || _reconnecting;
    _reconnecting = false;
    if (!mounted || !needsRebuild) return;
    setState(() {
      _statusMessage = null;
      _error = null;
    });
  }

  void _handleStreamFailure(String message) {
    if (!mounted) return;
    if (!_isStreamClip) {
      setState(() => _error = message);
      return;
    }
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _liveTimer?.cancel();
    _reconnectTimer?.cancel();
    if (_backoff.exhausted) {
      setState(() {
        _reconnecting = false;
        _statusMessage = null;
        _error = '$message Reconnect attempts exhausted.';
      });
      return;
    }
    final delay = _backoff.next();
    setState(() {
      _reconnecting = true;
      _error = null;
      _statusMessage = 'Reconnecting in ${delay.inSeconds}s';
    });
    _reconnectTimer = Timer(delay, () {
      if (mounted) unawaited(_retryStream());
    });
  }

  Future<void> _retryStream() async {
    if (!mounted || !_isStreamClip) return;
    setState(() {
      _reconnecting = false;
      _statusMessage = 'Reconnecting';
      _error = null;
      _duration = Duration.zero;
      _position.value = Duration.zero;
    });
    _startWatchdog();
    try {
      await _session.reconnectCurrent();
    } catch (error) {
      _handleStreamFailure('$error');
    }
  }

  Future<void> _start() async {
    _resetStreamState();
    if (_isStreamClip) {
      _startWatchdog();
      unawaited(_detectLive());
    }
    await _session.start(
      clips: widget.clips,
      mode: widget.mode,
      firstClipId: _currentClip.key,
    );
    if (_repeatCount != 1) {
      await _session.setRepeat(_repeatCount);
    }
    await _applyLut();
  }

  Future<void> _restoreLut() async {
    final selection = await _lutService.loadSelection();
    if (!mounted) return;
    setState(() => _lutSelection = selection);
    await _applyLut();
  }

  Future<void> _applyLut() async {
    final option = _lutSelection.option;
    if (option == null || _currentClip.isHdr) {
      await _lutController.applyFile(null);
      return;
    }
    try {
      final file = await _lutService.blendedFile(
        option,
        _lutSelection.intensity,
      );
      if (!mounted) return;
      await _lutController.applyFile(file);
    } catch (error) {
      if (mounted) setState(() => _error = 'LUT failed: $error');
    }
  }

  Future<void> _openLut() async {
    _userInteraction();
    final options = await _lutService.available();
    if (!mounted) return;
    final result = await showLutSheet(
      context,
      options: options,
      hdr: _currentClip.isHdr,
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

  Future<void> _detectLive() async {
    final clip = _currentClip;
    if (!_isStreamClip || clip.isLive) return;
    final uri = Uri.tryParse(clip.locator);
    if (uri == null) return;
    final live = await StreamProbe.detectLive(uri, headers: clip.httpHeaders);
    if (!mounted) return;
    setState(() => _probeLive = live);
  }

  @override
  void dispose() {
    _watchdogTimer?.cancel();
    _reconnectTimer?.cancel();
    _liveTimer?.cancel();
    _kioskTimer?.cancel();
    _hideChromeTimer?.cancel();
    if (widget.kiosk) unawaited(_exitKiosk());
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _position.dispose();
    unawaited(_session.saveOnExit().whenComplete(_player.dispose));
    _keyboardFocus.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    await _session.next();
    _syncCurrentClip();
  }

  Future<void> _previous() async {
    await _session.previous();
    _syncCurrentClip();
  }

  void _syncCurrentClip() {
    final key = _session.currentClipKey;
    if (key == null) return;
    final clip = widget.clips.where((clip) => clip.key == key).firstOrNull;
    if (clip == null) return;
    _resetStreamState();
    if (mounted) {
      setState(() {
        _currentClip = clip;
        _duration = Duration.zero;
      });
    }
    if (_isStreamClip) _startWatchdog();
    unawaited(_applyLut());
  }

  Future<void> _cycleRepeat() async {
    if (_live) return;
    const presets = RepeatController.presets;
    final index = presets.indexOf(_repeatCount);
    final next = presets[(index + 1) % presets.length];
    await _session.setRepeat(next);
    if (mounted) setState(() => _repeatCount = next);
  }

  String get _repeatLabel {
    return _repeatCount == RepeatController.infinite ? 'inf' : '$_repeatCount';
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _duration.inMilliseconds <= 0
        ? 1.0
        : _duration.inMilliseconds.toDouble();
    final showChrome = _chromeVisible;
    final live = _live;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          Navigator.of(context).maybePop();
        },
        const SingleActivator(LogicalKeyboardKey.keyF): () {
          if (!widget.kiosk) unawaited(_toggleFullScreen());
        },
        const SingleActivator(LogicalKeyboardKey.space): () {
          unawaited(_togglePlayPause());
        },
        const SingleActivator(LogicalKeyboardKey.keyK): () {
          unawaited(_togglePlayPause());
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          _seekBy(const Duration(seconds: -10));
        },
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          _seekBy(const Duration(seconds: 10));
        },
        const SingleActivator(LogicalKeyboardKey.arrowUp): () {
          _nudgeVolume(5);
        },
        const SingleActivator(LogicalKeyboardKey.arrowDown): () {
          _nudgeVolume(-5);
        },
        const SingleActivator(LogicalKeyboardKey.keyM): () {
          unawaited(_toggleMute());
        },
      },
      child: Focus(
        focusNode: _keyboardFocus,
        autofocus: widget.kiosk || _desktop,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).maybePop();
            return KeyEventResult.handled;
          }
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.keyF &&
              !widget.kiosk) {
            unawaited(_toggleFullScreen());
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Scaffold(
          appBar: showChrome
              ? AppBar(
                  title: Text(_currentClip.name),
                  actions: [
                    IconButton(
                      onPressed: _openLut,
                      icon: const Icon(Icons.palette),
                      tooltip: 'LUT',
                    ),
                  ],
                )
              : null,
          body: MouseRegion(
            cursor: showChrome ? MouseCursor.defer : SystemMouseCursors.none,
            onHover: (_) {
              if (!widget.kiosk) _userInteraction();
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: (node, event) {
                    _userInteraction();
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.escape) {
                      Navigator.of(context).maybePop();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: PlayerGestureArea(
                    onTap: _handleTap,
                    onDoubleTapSeek: _seekBy,
                    child: RepaintBoundary(child: _video),
                  ),
                ),
                if (_error != null || _statusMessage != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 16,
                    child: Card(
                      color: Colors.black54,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _error ?? _statusMessage!,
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
                          final positionMs = position.inMilliseconds
                              .toDouble()
                              .clamp(0.0, maxMs);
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
                                    onPressed: _togglePlayPause,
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
                                  if (!live)
                                    IconButton(
                                      onPressed: _cycleRepeat,
                                      icon: const Icon(Icons.repeat),
                                      tooltip: 'Repeat $_repeatLabel',
                                    ),
                                  if (_desktop) ...[
                                    IconButton(
                                      onPressed: _toggleMute,
                                      icon: Icon(
                                        _muted || _volume <= 0
                                            ? Icons.volume_off
                                            : (_volume < 50
                                                  ? Icons.volume_down
                                                  : Icons.volume_up),
                                      ),
                                      tooltip: _muted ? 'Unmute' : 'Mute',
                                    ),
                                    SizedBox(
                                      width: 90,
                                      child: Slider(
                                        value: _volume,
                                        max: 100,
                                        onChanged: (value) {
                                          _userInteraction();
                                          unawaited(_setVolume(value));
                                        },
                                      ),
                                    ),
                                  ],
                                  if (!live) ...[
                                    Expanded(
                                      child: Slider(
                                        value: positionMs,
                                        max: maxMs,
                                        onChanged: (value) {
                                          unawaited(
                                            _player.seek(
                                              Duration(
                                                milliseconds: value.round(),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    Text(
                                      _format(position),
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
                                  if (_desktop)
                                    IconButton(
                                      onPressed: _toggleFullScreen,
                                      icon: Icon(
                                        _fullScreen
                                            ? Icons.fullscreen_exit
                                            : Icons.fullscreen,
                                      ),
                                      tooltip: _fullScreen
                                          ? 'Exit full screen'
                                          : 'Full screen',
                                    ),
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
          ),
        ),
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
