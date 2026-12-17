import 'dart:async';
import 'dart:io';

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
import '../../playback/queue/queue_builder.dart';
import '../../playback/repeat/repeat_controller.dart';
import '../../playback/resume/resume_policy.dart';
import '../../playback/session/playback_session.dart';
import '../kiosk/kiosk_controller.dart';
import '../player/lut_sheet.dart';
import '../player/player_gestures.dart';

typedef _NextPlan = ({List<String> queue, int index, String key});

class DesktopCrossfadeScreen extends ConsumerStatefulWidget {
  const DesktopCrossfadeScreen({
    required this.clips,
    this.initialIndex = 0,
    this.mode = QueueMode.sequential,
    this.repeatCount = 1,
    this.fadeDuration = const Duration(seconds: 3),
    this.kiosk = false,
    this.positionStore,
    super.key,
  }) : assert(clips.length > 0),
       assert(initialIndex >= 0 && initialIndex < clips.length);

  final List<PlaybackClip> clips;
  final int initialIndex;
  final QueueMode mode;
  final int repeatCount;
  final Duration fadeDuration;
  final bool kiosk;
  final PlaybackPositionStore? positionStore;

  @override
  ConsumerState<DesktopCrossfadeScreen> createState() =>
      _DesktopCrossfadeScreenState();
}

class _DesktopCrossfadeScreenState extends ConsumerState<DesktopCrossfadeScreen>
    with SingleTickerProviderStateMixin {
  late final Player _playerA = Player();
  late final Player _playerB = Player();
  late final VideoController _controllerA = VideoController(_playerA);
  late final VideoController _controllerB = VideoController(_playerB);
  late final Widget _videoA = Video(
    controller: _controllerA,
    fit: BoxFit.contain,
    controls: (state) => const SizedBox.shrink(),
  );
  late final Widget _videoB = Video(
    controller: _controllerB,
    fit: BoxFit.contain,
    controls: (state) => const SizedBox.shrink(),
  );
  late final LutService _lutService = LutService(
    repository: ref.read(libraryRepositoryProvider),
  );
  late final PlaybackPositionStore _store =
      widget.positionStore ??
      LibraryPositionStore(ref.read(libraryRepositoryProvider));
  late final LutController _lutA = LutController(player: _playerA);
  late final LutController _lutB = LutController(player: _playerB);
  late final AnimationController _fade;
  final ValueNotifier<double> _blend = ValueNotifier(0);
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Map<bool, Duration> _deckDurations = {};
  final Map<bool, Duration> _deckPositions = {};
  final Map<bool, bool> _deckPlaying = {};
  final KioskController _kiosk = KioskController();
  final QueueBuilder _queueBuilder = QueueBuilder();

  late final Map<String, PlaybackClip> _clipsByKey;
  late List<String> _queue;
  late int _index;
  late PlaybackClip _currentClip;
  late int _repeatCount;

  LutSelection _lutSelection = const LutSelection(
    null,
    LutService.defaultIntensity,
  );
  bool _activeIsA = true;
  bool _transitioning = false;
  bool _stopped = false;
  bool _standbyReady = false;
  String? _standbyKey;
  PlaybackClip? _standbyClip;
  _NextPlan? _nextPlan;
  Future<void>? _preloadInFlight;
  String? _preloadKey;
  Completer<void>? _fadeCompleter;
  double _fadeTarget = 0;
  Duration _duration = Duration.zero;
  Duration _lastPosition = Duration.zero;
  DateTime _lastPositionNotification = DateTime.fromMillisecondsSinceEpoch(0);
  int _loopsDone = 0;
  int _lastSavedMs = 0;
  bool _playing = false;
  String? _error;
  bool _chromeVisible = true;
  bool _fullScreen = false;
  final FocusNode _keyboardFocus = FocusNode(debugLabel: 'player');
  double _volume = 100;
  bool _muted = false;
  double _lastVolume = 100;
  Timer? _kioskTimer;
  Timer? _hideChromeTimer;

  bool get _isHdrClip => widget.clips.any((clip) => clip.isHdr);
  bool get _desktop =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  Player get _activePlayer => _activeIsA ? _playerA : _playerB;
  Player get _standbyPlayer => _activeIsA ? _playerB : _playerA;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboardFocus.requestFocus();
    });
    _fade = AnimationController(vsync: this, duration: widget.fadeDuration);
    _fade.addListener(_onFadeTick);
    _clipsByKey = {for (final clip in widget.clips) clip.key: clip};
    _queue = _queueBuilder.build(
      clips: [
        for (final clip in widget.clips)
          QueueClip(id: clip.key, relativePath: clip.relativePath),
      ],
      mode: widget.mode,
      firstClipId: widget.clips[widget.initialIndex].key,
    );
    if (_queue.isEmpty) {
      _queue = [widget.clips[widget.initialIndex].key];
    }
    final initialKey = widget.clips[widget.initialIndex].key;
    final initialQueueIndex = _queue.indexOf(initialKey);
    _index = initialQueueIndex < 0 ? 0 : initialQueueIndex;
    _currentClip =
        _clipsByKey[_queue[_index]] ?? widget.clips[widget.initialIndex];
    _repeatCount = widget.repeatCount;
    _attachPlayer(_playerA, true);
    _attachPlayer(_playerB, false);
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

  void _attachPlayer(Player player, bool isA) {
    _subscriptions
      ..add(player.stream.position.listen((value) => _onPosition(isA, value)))
      ..add(player.stream.duration.listen((value) => _onDuration(isA, value)))
      ..add(player.stream.playing.listen((value) => _onPlaying(isA, value)))
      ..add(
        player.stream.completed.listen((completed) {
          if (completed) _onCompleted(isA);
        }),
      )
      ..add(player.stream.error.listen((value) => _onError(isA, value)));
  }

  Future<void> _start() async {
    await _restoreLut();
    if (!mounted || _stopped) return;
    await _loadOnActive(_currentClip);
    await _saveSnapshot();
  }

  Future<void> _loadOnActive(PlaybackClip clip) async {
    final player = _activePlayer;
    _deckDurations.remove(_activeIsA);
    _deckPositions.remove(_activeIsA);
    _deckPlaying.remove(_activeIsA);
    _duration = Duration.zero;
    _lastPosition = Duration.zero;
    _loopsDone = 0;
    await _setLoopFile(player, _repeatCount);
    await player.open(Media(clip.locator), play: false);
    final startMs = await _startPositionFor(clip);
    if (startMs > 0) {
      await player.seek(Duration(milliseconds: startMs));
    }
    final startPosition = Duration(milliseconds: startMs);
    _position.value = startPosition;
    _deckPositions[_activeIsA] = startPosition;
    _lastPosition = startPosition;
    _lastSavedMs = startMs;
    _lastPositionNotification = DateTime.fromMillisecondsSinceEpoch(0);
    _duration = _deckDurations[_activeIsA] ?? Duration.zero;
    _error = null;
    if (mounted) {
      setState(() => _currentClip = clip);
    }
    await _applyLut();
    await player.play();
    if (mounted) setState(() => _playing = true);
    _scheduleChromeHide();
  }

  Future<int> _startPositionFor(PlaybackClip clip) async {
    if (!clip.savePosition || clip.isLive) return 0;
    try {
      final saved = await _store.positionFor(clip.key);
      final decision = ResumePolicy.decide(
        positionMs: saved?.positionMs ?? 0,
        durationMs: saved?.durationMs ?? 0,
        isLive: clip.isLive,
        firstPlay: true,
      );
      return decision == ResumeDecision.resume ? saved?.positionMs ?? 0 : 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _setLoopFile(Player player, int repeatCount) async {
    final platform = player.platform;
    if (platform is NativePlayer) {
      await platform.setProperty(
        'loop-file',
        RepeatController.mpvLoopFile(repeatCount),
      );
    }
  }

  Future<void> _savePosition(Duration position, {bool force = false}) async {
    if (!_currentClip.savePosition || _currentClip.isLive) return;
    final positionMs = position.inMilliseconds;
    if (!force && (positionMs - _lastSavedMs).abs() < 5000) return;
    _lastSavedMs = positionMs;
    try {
      await _store.savePosition(
        clipKey: _currentClip.key,
        positionMs: positionMs,
        durationMs: _duration.inMilliseconds,
      );
    } catch (_) {}
  }

  Future<void> _saveSnapshot() async {
    if (_queue.isEmpty) return;
    try {
      await _store.saveQueueSnapshot(
        clipKeys: _queue,
        currentIndex: _index,
        mode: widget.mode,
        repeatCount: _repeatCount,
      );
    } catch (_) {}
  }

  Future<void> _restoreLut() async {
    final selection = await _lutService.loadSelection();
    if (!mounted) return;
    _lutSelection = selection;
    await _applyLut();
  }

  Future<void> _applyLut() async {
    final option = _lutSelection.option;
    if (option == null || _isHdrClip) {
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
      hdr: _isHdrClip,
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

  _NextPlan? _buildNextPlan() {
    if (_queue.isEmpty) return null;
    if (_index + 1 < _queue.length) {
      return (queue: _queue, index: _index + 1, key: _queue[_index + 1]);
    }
    final lastPlayed = _currentClip.key;
    final recent = _queue
        .sublist(_queue.length > 20 ? _queue.length - 20 : 0)
        .toSet();
    final nextQueue = _queueBuilder.build(
      clips: [
        for (final clip in widget.clips)
          QueueClip(id: clip.key, relativePath: clip.relativePath),
      ],
      mode: widget.mode,
      lastPlayedClipId: lastPlayed,
      recentClipIds: recent,
    );
    if (nextQueue.isEmpty) return null;
    return (queue: nextQueue, index: 0, key: nextQueue.first);
  }

  Future<void> _ensurePreloaded() async {
    if (_stopped) return;
    final plan = _nextPlan ??= _buildNextPlan();
    if (plan == null) return;
    if (_standbyReady && _standbyKey == plan.key) return;
    final inFlight = _preloadInFlight;
    if (inFlight != null && _preloadKey == plan.key) return inFlight;
    final clip = _clipsByKey[plan.key];
    if (clip == null) return;
    final future = _preload(plan, clip);
    _preloadKey = plan.key;
    _preloadInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_preloadInFlight, future)) {
        _preloadInFlight = null;
      }
    }
  }

  Future<void> _preload(_NextPlan plan, PlaybackClip clip) async {
    final player = _standbyPlayer;
    final standbyIsA = !_activeIsA;
    _standbyReady = false;
    _standbyKey = null;
    _standbyClip = null;
    _deckDurations.remove(standbyIsA);
    _deckPositions.remove(standbyIsA);
    _deckPlaying.remove(standbyIsA);
    try {
      await _setLoopFile(player, _repeatCount);
      final startMs = await _startPositionFor(clip);
      await player.open(Media(clip.locator), play: false);
      if (startMs > 0) {
        await player.seek(Duration(milliseconds: startMs));
      }
      _deckPositions[standbyIsA] = Duration(milliseconds: startMs);
      await _waitForVideo(player);
      if (!mounted || _stopped) return;
      if (_nextPlan?.key != plan.key) return;
      _standbyClip = clip;
      _standbyKey = plan.key;
      _standbyReady = true;
    } catch (error) {
      _standbyReady = false;
      _standbyKey = null;
      _standbyClip = null;
      if (mounted) {
        setState(() => _error = 'Cannot preload ${clip.name}: $error');
      }
    }
  }

  Future<void> _waitForVideo(Player player) {
    return player.stream.videoParams
        .firstWhere((params) => params.w != null && params.h != null)
        .timeout(const Duration(seconds: 15));
  }

  void _onFadeTick() {
    _blend.value = _fade.value;
    final completer = _fadeCompleter;
    if (completer != null &&
        !completer.isCompleted &&
        (_fade.value - _fadeTarget).abs() < 0.0001) {
      completer.complete();
    }
  }

  Future<void> _runFadeTo(double target) async {
    if ((_fade.value - target).abs() < 0.0001) {
      _fade.value = target;
      _blend.value = target;
      return;
    }
    final completer = Completer<void>();
    _fadeCompleter = completer;
    _fadeTarget = target;
    _driveFade();
    try {
      await completer.future;
    } finally {
      if (identical(_fadeCompleter, completer)) {
        _fadeCompleter = null;
      }
    }
  }

  void _driveFade() {
    final target = _fadeTarget;
    final remaining = (target - _fade.value).abs();
    if (remaining <= 0.0001) return;
    final duration = Duration(
      microseconds: (widget.fadeDuration.inMicroseconds * remaining).round(),
    );
    _fade.animateTo(
      target,
      duration: duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : duration,
    );
  }

  Future<void> _togglePlayPause() async {
    _userInteraction();
    if (_transitioning && _fadeCompleter != null) {
      if (_playing) {
        await _playerA.pause();
        await _playerB.pause();
        _fade.stop();
        _hideChromeTimer?.cancel();
        if (mounted) setState(() => _playing = false);
      } else {
        await _playerA.play();
        await _playerB.play();
        _driveFade();
        if (mounted) {
          setState(() => _playing = true);
          _scheduleChromeHide();
        }
      }
      return;
    }
    final active = _activePlayer;
    if (_playing) {
      await active.pause();
      _hideChromeTimer?.cancel();
      if (mounted) setState(() => _playing = false);
    } else {
      await active.play();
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
    await _playerA.setVolume(next);
    await _playerB.setVolume(next);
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

  void _onPosition(bool isA, Duration value) {
    _deckPositions[isA] = value;
    if (isA != _activeIsA) return;
    if (value < _lastPosition - const Duration(seconds: 1) &&
        _lastPosition > const Duration(seconds: 1)) {
      _loopsDone++;
    }
    _lastPosition = value;
    final now = DateTime.now();
    if (now.difference(_lastPositionNotification) >=
        const Duration(milliseconds: 100)) {
      _lastPositionNotification = now;
      _position.value = value;
    }
    if (_currentClip.savePosition &&
        !_currentClip.isLive &&
        (value.inMilliseconds - _lastSavedMs).abs() >= 5000) {
      unawaited(_savePosition(value));
    }
    final duration = _duration;
    if (duration <= Duration.zero || _transitioning || _stopped) return;
    if (value <= Duration.zero) return;
    if (_repeatCount == RepeatController.infinite) return;
    final plays = _repeatCount < 1 ? 1 : _repeatCount;
    if (_loopsDone < plays - 1) return;
    final remaining = duration - value;
    if (remaining <= widget.fadeDuration + const Duration(milliseconds: 150)) {
      unawaited(_beginTransition());
    } else if (!_standbyReady &&
        remaining <= widget.fadeDuration + const Duration(seconds: 4)) {
      unawaited(_ensurePreloaded());
    }
  }

  void _onDuration(bool isA, Duration value) {
    _deckDurations[isA] = value;
    if (isA != _activeIsA) return;
    if (mounted && value != _duration) {
      setState(() => _duration = value);
    }
  }

  void _onPlaying(bool isA, bool value) {
    _deckPlaying[isA] = value;
    if (isA != _activeIsA) return;
    if (mounted && value != _playing) {
      setState(() => _playing = value);
    }
    if (value) {
      _scheduleChromeHide();
    } else {
      _hideChromeTimer?.cancel();
    }
  }

  void _onCompleted(bool isA) {
    if (isA != _activeIsA || _stopped) return;
    if (_repeatCount == RepeatController.infinite) return;
    if (_transitioning) return;
    unawaited(_beginTransition(immediate: true));
  }

  void _onError(bool isA, String message) {
    if (message.isEmpty) return;
    if (isA == _activeIsA) {
      if (mounted) setState(() => _error = message);
      return;
    }
    _standbyReady = false;
    _standbyKey = null;
    _standbyClip = null;
    if (mounted) setState(() => _error = 'Next clip failed: $message');
  }

  bool _shouldCut(PlaybackClip from, PlaybackClip to) {
    return from.isHdr || to.isHdr;
  }

  Future<void> _beginTransition({bool immediate = false}) async {
    if (_transitioning || _stopped) return;
    _transitioning = true;
    try {
      final plan = _nextPlan ??= _buildNextPlan();
      if (plan == null) return;
      await _ensurePreloaded();
      if (!mounted || _stopped) return;
      if (!_standbyReady || _standbyKey != plan.key) return;
      if (!immediate && !_playing) return;
      final standby = _standbyPlayer;
      final from = _activePlayer;
      final fromClip = _currentClip;
      final toClip = _standbyClip!;
      await _savePosition(_position.value, force: true);
      final fadeStart = DateTime.now();
      await standby.play();
      if (immediate ||
          widget.fadeDuration <= Duration.zero ||
          _shouldCut(fromClip, toClip)) {
        _fade.value = _activeIsA ? 1.0 : 0.0;
        _blend.value = _fade.value;
      } else {
        await _runFadeTo(_activeIsA ? 1.0 : 0.0);
      }
      if (!mounted || _stopped) return;
      final fadeMs = DateTime.now().difference(fadeStart).inMilliseconds;
      await from.stop();
      if (!mounted || _stopped) return;
      _queue = plan.queue;
      _index = plan.index;
      _currentClip = toClip;
      _activeIsA = !_activeIsA;
      _duration = _deckDurations[_activeIsA] ?? Duration.zero;
      _lastPosition = _deckPositions[_activeIsA] ?? Duration.zero;
      _loopsDone = 0;
      _lastSavedMs = _lastPosition.inMilliseconds;
      _standbyReady = false;
      _standbyKey = null;
      _standbyClip = null;
      _nextPlan = null;
      _preloadKey = null;
      _position.value = _lastPosition;
      _lastPositionNotification = DateTime.fromMillisecondsSinceEpoch(0);
      _playing = _deckPlaying[_activeIsA] ?? true;
      setState(() {
        _error = null;
        _currentClip = toClip;
      });
      if (_playing) {
        _scheduleChromeHide();
      } else {
        _hideChromeTimer?.cancel();
      }
      await _saveSnapshot();
      debugPrint(
        'Loopdrift desktop transition: ${fromClip.name} -> ${toClip.name} '
        'fadeMs=$fadeMs',
      );
      unawaited(_ensurePreloaded());
    } catch (error) {
      if (mounted) setState(() => _error = 'Transition failed: $error');
    } finally {
      _transitioning = false;
    }
  }

  Future<void> _jumpTo(int index, List<String> queue) async {
    final key = queue[index];
    final clip = _clipsByKey[key];
    if (clip == null) return;
    await _savePosition(_position.value, force: true);
    await _playerA.stop();
    await _playerB.stop();
    _standbyReady = false;
    _standbyKey = null;
    _standbyClip = null;
    _nextPlan = null;
    _preloadKey = null;
    _preloadInFlight = null;
    _fade.value = _activeIsA ? 0.0 : 1.0;
    _blend.value = _fade.value;
    _queue = queue;
    _index = index;
    _currentClip = clip;
    _loopsDone = 0;
    _lastSavedMs = 0;
    _deckDurations.remove(_activeIsA);
    _deckPositions.remove(_activeIsA);
    _deckPlaying.remove(_activeIsA);
    _lastPositionNotification = DateTime.fromMillisecondsSinceEpoch(0);
    _position.value = Duration.zero;
    if (mounted) {
      setState(() {
        _error = null;
        _currentClip = clip;
      });
    }
    await _loadOnActive(clip);
    await _saveSnapshot();
  }

  Future<void> _next() async {
    _userInteraction();
    if (_transitioning) return;
    await _beginTransition(immediate: true);
  }

  Future<void> _previous() async {
    _userInteraction();
    if (_transitioning) return;
    if (_position.value >= const Duration(seconds: 3)) {
      await _activePlayer.seek(Duration.zero);
      _position.value = Duration.zero;
      _lastSavedMs = 0;
      return;
    }
    if (_queue.isEmpty) return;
    _transitioning = true;
    try {
      final index = _index > 0 ? _index - 1 : _queue.length - 1;
      await _jumpTo(index, _queue);
    } finally {
      _transitioning = false;
    }
  }

  void _seekBy(Duration delta) {
    if (_transitioning) return;
    var target = _position.value + delta;
    if (target.isNegative) target = Duration.zero;
    if (_duration > Duration.zero && target > _duration) target = _duration;
    _position.value = target;
    unawaited(_activePlayer.seek(target));
    _userInteraction();
  }

  Future<void> _cycleRepeat() async {
    _userInteraction();
    const presets = RepeatController.presets;
    final index = presets.indexOf(_repeatCount);
    final next = presets[(index + 1) % presets.length];
    _repeatCount = next;
    _loopsDone = 0;
    await _setLoopFile(_playerA, next);
    await _setLoopFile(_playerB, next);
    if (mounted) setState(() {});
    await _saveSnapshot();
  }

  String get _repeatLabel {
    return _repeatCount == RepeatController.infinite ? 'inf' : '$_repeatCount';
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
    if (!mounted || widget.kiosk || !_playing || _error != null) return;
    _hideChromeTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted || widget.kiosk || !_playing || _error != null) return;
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

  @override
  void dispose() {
    _stopped = true;
    _kioskTimer?.cancel();
    _hideChromeTimer?.cancel();
    if (widget.kiosk) unawaited(_exitKiosk());
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    final finalPosition = _position.value;
    unawaited(_shutdown(finalPosition));
    final fadeCompleter = _fadeCompleter;
    if (fadeCompleter != null && !fadeCompleter.isCompleted) {
      fadeCompleter.complete();
    }
    _fade.stop();
    _fade.dispose();
    _blend.dispose();
    _position.dispose();
    _keyboardFocus.dispose();
    super.dispose();
  }

  Future<void> _shutdown(Duration finalPosition) async {
    await _savePosition(finalPosition, force: true);
    await _saveSnapshot();
    await _playerA.stop();
    await _playerB.stop();
    await _playerA.dispose();
    await _playerB.dispose();
  }

  String _format(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _duration.inMilliseconds <= 0
        ? 1.0
        : _duration.inMilliseconds.toDouble();
    final showChrome = _chromeVisible;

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
        autofocus: true,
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
                    child: RepaintBoundary(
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
                  ),
                ),
                if (_error != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 16,
                    child: Card(
                      color: Colors.black54,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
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
                          final sliderMs = position.inMilliseconds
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
                                  Expanded(
                                    child: Slider(
                                      value: sliderMs,
                                      max: maxMs,
                                      onChanged: (value) {
                                        final target = Duration(
                                          milliseconds: value.round(),
                                        );
                                        _position.value = target;
                                        unawaited(_activePlayer.seek(target));
                                      },
                                    ),
                                  ),
                                  Text(
                                    _format(position),
                                    key: const Key('position-text'),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(_format(_duration)),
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
}
