import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/backend/media3_hdr_backend.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';
import 'package:loopdrift/playback/session/playback_session.dart';

class _MemoryStore implements PlaybackPositionStore {
  final Map<String, SavedPosition> positions = {};
  List<String>? snapshotKeys;
  int? snapshotIndex;
  QueueMode? snapshotMode;
  int? snapshotRepeat;

  @override
  Future<SavedPosition?> positionFor(String clipKey) async =>
      positions[clipKey];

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

Map<Object?, Object?> _args(MethodCall call) {
  return call.arguments as Map<Object?, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('loopdrift/test_hdr');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('maps backend calls to the native HDR player', () async {
    final backend = Media3HdrBackend(channel);
    const clip = PlaybackClip(
      key: 'hdr',
      locator: '/media/hdr.mp4',
      name: 'hdr.mp4',
      relativePath: 'hdr.mp4',
    );

    await backend.load(clip, startPositionMs: 4000, loopFile: 'no');
    await backend.play();
    await backend.seek(2000);
    await backend.setLoopFile('1');
    await backend.setLoopFile('inf');
    await backend.stop();

    expect(calls.map((call) => call.method).toList(), [
      'prepare',
      'setRepeat',
      'play',
      'seek',
      'setRepeat',
      'setRepeat',
      'stop',
    ]);
    expect(calls[0].arguments, {
      'uri': '/media/hdr.mp4',
      'startPositionMs': 4000,
      'headers': const <String, String>{},
      'mimeType': null,
    });
    expect(calls[1].arguments, {'repeatCount': 1});
    expect(calls[3].arguments, {'positionMs': 2000});
    expect(calls[4].arguments, {'repeatCount': 2});
    expect(calls[5].arguments, {'repeatCount': -1});
  });

  test('drives the queue through PlaybackSession', () async {
    final store = _MemoryStore()
      ..positions['a'] = const SavedPosition(
        positionMs: 6000,
        durationMs: 600000,
      );
    final backend = Media3HdrBackend(channel);
    final session = PlaybackSession(backend: backend, store: store);
    const clips = [
      PlaybackClip(
        key: 'a',
        locator: '/media/a.mp4',
        name: 'a.mp4',
        relativePath: 'a.mp4',
      ),
      PlaybackClip(
        key: 'b',
        locator: '/media/b.mp4',
        name: 'b.mp4',
        relativePath: 'b.mp4',
      ),
    ];

    await session.start(clips: clips, mode: QueueMode.sequential);
    expect(calls[0].method, 'prepare');
    expect(_args(calls[0])['uri'], '/media/a.mp4');
    expect(_args(calls[0])['startPositionMs'], 6000);
    expect(calls[1].method, 'setRepeat');
    expect(_args(calls[1])['repeatCount'], 1);
    expect(calls[2].method, 'play');

    await session.setRepeat(3);
    expect(_args(calls.last)['repeatCount'], 3);

    await session.updatePosition(const Duration(seconds: 12));
    expect(store.positions['a']?.positionMs, 12000);

    await session.next();
    expect(
      _args(calls.lastWhere((call) => call.method == 'prepare'))['uri'],
      '/media/b.mp4',
    );
    expect(store.snapshotIndex, 1);

    await session.saveOnExit();
    expect(calls.last.method, 'stop');
  });
}
