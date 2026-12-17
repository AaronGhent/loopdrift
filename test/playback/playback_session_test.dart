import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';
import 'package:loopdrift/playback/session/playback_session.dart';

class FakeBackend implements PlaybackBackend {
  final List<PlaybackClip> loaded = [];
  final List<int> startPositions = [];
  final List<String> loopFiles = [];
  int playCount = 0;
  int stopCount = 0;
  int? lastSeek;

  @override
  Future<void> load(
    PlaybackClip clip, {
    required int startPositionMs,
    required String loopFile,
  }) async {
    loaded.add(clip);
    startPositions.add(startPositionMs);
    loopFiles.add(loopFile);
  }

  @override
  Future<void> play() async => playCount++;

  @override
  Future<void> stop() async => stopCount++;

  @override
  Future<void> seek(int positionMs) async => lastSeek = positionMs;

  @override
  Future<void> setLoopFile(String loopFile) async => loopFiles.add(loopFile);
}

class FakeStore implements PlaybackPositionStore {
  final Map<String, SavedPosition> positions = {};
  List<String>? snapshotKeys;
  int? snapshotIndex;
  QueueMode? snapshotMode;
  int? snapshotRepeat;

  @override
  Future<SavedPosition?> positionFor(String clipKey) async {
    return positions[clipKey];
  }

  @override
  Future<void> savePosition({
    required String clipKey,
    required int positionMs,
    required int durationMs,
  }) async {
    positions[clipKey] = SavedPosition(
      positionMs: positionMs,
      durationMs: durationMs,
    );
  }

  @override
  Future<void> saveQueueSnapshot({
    required List<String> clipKeys,
    required int currentIndex,
    required QueueMode mode,
    required int repeatCount,
  }) async {
    snapshotKeys = clipKeys;
    snapshotIndex = currentIndex;
    snapshotMode = mode;
    snapshotRepeat = repeatCount;
  }
}

const clips = [
  PlaybackClip(
    key: 'a',
    locator: '/media/a.mp4',
    name: 'a.mp4',
    relativePath: 'A/a.mp4',
  ),
  PlaybackClip(
    key: 'b',
    locator: '/media/b.mp4',
    name: 'b.mp4',
    relativePath: 'B/b.mp4',
  ),
  PlaybackClip(
    key: 'c',
    locator: '/media/c.mp4',
    name: 'c.mp4',
    relativePath: 'C/c.mp4',
  ),
];

void main() {
  late FakeBackend backend;
  late FakeStore store;
  late PlaybackSession session;

  setUp(() {
    backend = FakeBackend();
    store = FakeStore();
    session = PlaybackSession(backend: backend, store: store);
  });

  test('starts the queue and loads the first clip', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);

    expect(session.queue, ['a', 'b', 'c']);
    expect(backend.loaded.single.key, 'a');
    expect(backend.startPositions.single, 0);
    expect(backend.loopFiles.single, 'no');
    expect(store.snapshotKeys, ['a', 'b', 'c']);
    expect(store.snapshotIndex, 0);
  });

  test('resumes a saved position on the first play', () async {
    store.positions['a'] = const SavedPosition(
      positionMs: 60000,
      durationMs: 600000,
    );

    await session.start(clips: clips, mode: QueueMode.sequential);

    expect(backend.startPositions.single, 60000);
    expect(session.position, const Duration(minutes: 1));
  });

  test('ignores a saved position inside the start guard', () async {
    store.positions['a'] = const SavedPosition(
      positionMs: 3000,
      durationMs: 600000,
    );

    await session.start(clips: clips, mode: QueueMode.sequential);

    expect(backend.startPositions.single, 0);
  });

  test('next loads the following clip and saves the snapshot', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);

    await session.next();

    expect(backend.loaded.last.key, 'b');
    expect(store.snapshotIndex, 1);
  });

  test('previous seeks to the start after three seconds', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);
    await session.updatePosition(const Duration(seconds: 4));

    await session.previous();

    expect(backend.lastSeek, 0);
    expect(backend.loaded.single.key, 'a');
  });

  test('previous loads the previous clip before three seconds', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);
    await session.next();
    await session.updatePosition(const Duration(seconds: 1));

    await session.previous();

    expect(backend.loaded.last.key, 'a');
  });

  test('repeat changes the mpv loop file and the next load', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);

    await session.setRepeat(3);
    expect(session.repeatCount, 3);
    expect(backend.loopFiles.last, '2');

    await session.next();
    expect(backend.loopFiles.last, '2');
  });

  test('saves the position every five seconds', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);

    await session.updatePosition(const Duration(seconds: 4));
    expect(store.positions['a'], isNull);

    await session.updatePosition(const Duration(seconds: 5));
    expect(store.positions['a']?.positionMs, 5000);
  });

  test('stream clips skip position saves', () async {
    const stream = PlaybackClip(
      key: 'stream',
      locator: 'http://example.com/live.m3u8',
      name: 'live.m3u8',
      relativePath: 'live.m3u8',
      isLive: true,
      savePosition: false,
    );

    await session.start(clips: const [stream]);
    await session.updatePosition(
      const Duration(seconds: 12),
      duration: const Duration(seconds: 30),
    );
    await session.saveOnExit();

    expect(store.positions, isEmpty);
  });

  test('save on exit stores the position and stops the backend', () async {
    await session.start(clips: clips, mode: QueueMode.sequential);
    await session.updatePosition(const Duration(seconds: 12));

    await session.saveOnExit();

    expect(store.positions['a']?.positionMs, 12000);
    expect(backend.stopCount, 1);
  });
}
