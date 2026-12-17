import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/playback/backend/media3_hdr_backend.dart';
import 'package:loopdrift/playback/backend/media_kit_backend.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';
import 'package:loopdrift/playback/session/playback_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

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

class _RecordingBackend implements PlaybackBackend {
  _RecordingBackend(this.delegate);

  final PlaybackBackend delegate;
  final loads = <({PlaybackClip clip, int startMs, String loopFile})>[];
  final loopFiles = <String>[];
  final seeks = <int>[];
  int plays = 0;
  int stops = 0;

  @override
  Future<void> load(
    PlaybackClip clip, {
    required int startPositionMs,
    required String loopFile,
  }) async {
    loads.add((clip: clip, startMs: startPositionMs, loopFile: loopFile));
    await delegate.load(
      clip,
      startPositionMs: startPositionMs,
      loopFile: loopFile,
    );
  }

  @override
  Future<void> play() async {
    plays++;
    await delegate.play();
  }

  @override
  Future<void> stop() async {
    stops++;
    await delegate.stop();
  }

  @override
  Future<void> seek(int positionMs) async {
    seeks.add(positionMs);
    await delegate.seek(positionMs);
  }

  @override
  Future<void> setLoopFile(String loopFile) async {
    loopFiles.add(loopFile);
    await delegate.setLoopFile(loopFile);
  }
}

typedef _Harness = ({
  PlaybackBackend backend,
  List<PlaybackClip> clips,
  Future<void> Function() waitStarted,
  Future<void> Function() dispose,
});

Future<void> _runContract(
  String name,
  Future<_Harness> Function(WidgetTester tester) create,
) async {
  testWidgets('$name satisfies the backend contract', (tester) async {
    final store = _MemoryStore()
      ..positions['a'] = const SavedPosition(
        positionMs: 6000,
        durationMs: 600000,
      );
    final harness = await create(tester);
    addTearDown(harness.dispose);
    final recording = _RecordingBackend(harness.backend);
    final session = PlaybackSession(backend: recording, store: store);
    final clips = harness.clips;

    await session.start(clips: clips, mode: QueueMode.sequential);
    await harness.waitStarted();
    expect(recording.loads.first.clip.locator, clips[0].locator);
    expect(recording.loads.first.startMs, 6000);
    expect(recording.loads.first.loopFile, 'no');
    expect(recording.plays, 1);

    await session.setRepeat(2);
    expect(recording.loopFiles.last, '1');

    await session.updatePosition(const Duration(seconds: 12));
    expect(store.positions['a']?.positionMs, 12000);

    await session.previous();
    expect(recording.seeks.last, 0);

    await session.next();
    expect(recording.loads.last.clip.locator, clips[1].locator);
    expect(recording.loads.last.startMs, 0);
    expect(store.snapshotIndex, 1);

    await session.saveOnExit();
    expect(recording.stops, 1);
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  _runContract('Media3HdrBackend', (tester) async {
    const channel = MethodChannel('loopdrift/contract_hdr');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async => null);
    return (
      backend: Media3HdrBackend(channel),
      clips: const [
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
      ],
      waitStarted: () async {},
      dispose: () async {
        messenger.setMockMethodCallHandler(channel, null);
      },
    );
  });

  _runContract('MediaKitPlaybackBackend', (tester) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_contract_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final video = File(p.join(root.path, 'clip.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc2=size=320x180:rate=30',
      '-t',
      '20',
      '-pix_fmt',
      'yuv420p',
      video.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());
    MediaKit.ensureInitialized();
    final player = Player();
    final controller = VideoController(player);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Video(
            controller: controller,
            controls: (state) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await player.open(Media(video.path));
    return (
      backend: MediaKitPlaybackBackend(player),
      clips: [
        PlaybackClip(
          key: 'a',
          locator: video.path,
          name: 'a.mp4',
          relativePath: 'a.mp4',
        ),
        PlaybackClip(
          key: 'b',
          locator: video.path,
          name: 'b.mp4',
          relativePath: 'b.mp4',
        ),
      ],
      waitStarted: () async {
        final deadline = DateTime.now().add(const Duration(seconds: 10));
        while (DateTime.now().isBefore(deadline)) {
          if (player.state.playing &&
              player.state.duration > Duration.zero) {
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        throw StateError('media_kit did not start playback');
      },
      dispose: () async {
        await player.dispose();
      },
    );
  });
}
