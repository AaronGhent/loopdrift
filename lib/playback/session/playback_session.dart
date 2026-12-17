import '../queue/queue_builder.dart';
import '../repeat/repeat_controller.dart';
import '../resume/resume_policy.dart';

class PlaybackClip {
  const PlaybackClip({
    required this.key,
    required this.locator,
    required this.name,
    required this.relativePath,
    this.isLive = false,
    this.isHdr = false,
    this.savePosition = true,
    this.mpvOptions = const {},
    this.httpHeaders = const {},
  });

  final String key;
  final String locator;
  final String name;
  final String relativePath;
  final bool isLive;
  final bool isHdr;
  final bool savePosition;
  final Map<String, String> mpvOptions;
  final Map<String, String> httpHeaders;
}

class SavedPosition {
  const SavedPosition({required this.positionMs, required this.durationMs});

  final int positionMs;
  final int durationMs;
}

abstract interface class PlaybackPositionStore {
  Future<SavedPosition?> positionFor(String clipKey);

  Future<void> savePosition({
    required String clipKey,
    required int positionMs,
    required int durationMs,
  });

  Future<void> saveQueueSnapshot({
    required List<String> clipKeys,
    required int currentIndex,
    required QueueMode mode,
    required int repeatCount,
  });
}

abstract interface class PlaybackBackend {
  Future<void> load(
    PlaybackClip clip, {
    required int startPositionMs,
    required String loopFile,
  });

  Future<void> play();

  Future<void> stop();

  Future<void> seek(int positionMs);

  Future<void> setLoopFile(String loopFile);
}

class PlaybackSession {
  PlaybackSession({
    required this.backend,
    required this.store,
    QueueBuilder? queueBuilder,
  }) : _queueBuilder = queueBuilder ?? QueueBuilder();

  final PlaybackBackend backend;
  final PlaybackPositionStore store;
  final QueueBuilder _queueBuilder;

  List<PlaybackClip> _clips = const [];
  List<String> _queue = const [];
  int _index = -1;
  int _repeatCount = 1;
  QueueMode _mode = QueueMode.shuffle;
  Duration _position = Duration.zero;
  int _lastSavedMs = 0;
  int _durationMs = 0;
  bool _currentSavesPosition = true;
  String? _currentKey;

  List<String> get queue => List.unmodifiable(_queue);
  int get currentIndex => _index;
  int get repeatCount => _repeatCount;
  Duration get position => _position;
  String? get currentClipKey => _currentKey;

  Future<void> start({
    required List<PlaybackClip> clips,
    QueueMode mode = QueueMode.shuffle,
    String? firstClipId,
  }) async {
    _clips = List.unmodifiable(clips);
    _mode = mode;
    _queue = _queueBuilder.build(
      clips: [
        for (final clip in _clips)
          QueueClip(id: clip.key, relativePath: clip.relativePath),
      ],
      mode: mode,
      firstClipId: firstClipId,
    );
    if (_queue.isEmpty) return;
    _index = 0;
    _currentKey = _queue[_index];
    await _playCurrent();
    await _saveSnapshot();
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    await _savePosition(force: true);

    if (_index + 1 >= _queue.length) {
      final lastPlayed = _currentKey;
      final recent = _queue
          .sublist(_queue.length > 20 ? _queue.length - 20 : 0)
          .toSet();
      _queue = _queueBuilder.build(
        clips: [
          for (final clip in _clips)
            QueueClip(id: clip.key, relativePath: clip.relativePath),
        ],
        mode: _mode,
        lastPlayedClipId: lastPlayed,
        recentClipIds: recent,
      );
      _index = 0;
    } else {
      _index++;
    }

    _currentKey = _queue[_index];
    await _playCurrent();
    await _saveSnapshot();
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_position >= const Duration(seconds: 3)) {
      await backend.seek(0);
      _position = Duration.zero;
      _lastSavedMs = 0;
      return;
    }
    _index = _index > 0 ? _index - 1 : _queue.length - 1;
    _currentKey = _queue[_index];
    await _playCurrent();
    await _saveSnapshot();
  }

  Future<void> setRepeat(int count) async {
    final loopFile = RepeatController.mpvLoopFile(count);
    _repeatCount = count;
    await backend.setLoopFile(loopFile);
  }

  Future<void> updatePosition(Duration position, {Duration? duration}) async {
    _position = position;
    if (duration != null) _durationMs = duration.inMilliseconds;
    final key = _currentKey;
    if (key == null || !_currentSavesPosition) return;
    if (position.inMilliseconds - _lastSavedMs < 5000) return;
    _lastSavedMs = position.inMilliseconds;
    await store.savePosition(
      clipKey: key,
      positionMs: position.inMilliseconds,
      durationMs: _durationMs,
    );
  }

  Future<void> saveOnExit() async {
    await _savePosition(force: true);
    await _saveSnapshot();
    await backend.stop();
  }

  Future<void> reconnectCurrent() async {
    await _playCurrent();
  }

  Future<void> _playCurrent() async {
    final key = _currentKey;
    if (key == null) return;
    final clip = _clips.firstWhere((clip) => clip.key == key);
    _currentSavesPosition = clip.savePosition && !clip.isLive;
    final saved = await store.positionFor(key);
    final decision = ResumePolicy.decide(
      positionMs: saved?.positionMs ?? 0,
      durationMs: saved?.durationMs ?? 0,
      isLive: clip.isLive,
      firstPlay: true,
    );
    final startMs = decision == ResumeDecision.resume
        ? (saved?.positionMs ?? 0)
        : 0;
    _position = Duration(milliseconds: startMs);
    _lastSavedMs = startMs;
    _durationMs = saved?.durationMs ?? 0;

    await backend.load(
      clip,
      startPositionMs: startMs,
      loopFile: RepeatController.mpvLoopFile(_repeatCount),
    );
    await backend.play();
  }

  Future<void> _savePosition({bool force = false}) async {
    final key = _currentKey;
    if (key == null || !_currentSavesPosition) return;
    if (!force && _lastSavedMs == _position.inMilliseconds) return;
    _lastSavedMs = _position.inMilliseconds;
    await store.savePosition(
      clipKey: key,
      positionMs: _position.inMilliseconds,
      durationMs: _durationMs,
    );
  }

  Future<void> _saveSnapshot() async {
    if (_queue.isEmpty) return;
    await store.saveQueueSnapshot(
      clipKeys: _queue,
      currentIndex: _index,
      mode: _mode,
      repeatCount: _repeatCount,
    );
  }
}
