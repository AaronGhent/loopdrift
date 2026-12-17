import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';

void main() {
  late LoopdriftDatabase db;
  late LibraryRepository repo;

  setUp(() {
    db = LoopdriftDatabase.memory();
    repo = LibraryRepository(db);
  });

  tearDown(() => db.close());

  ClipDraft clip(String name, {int sizeBytes = 10}) {
    return ClipDraft(
      key: 'source:1/$name',
      relPath: 'Folder/$name',
      parentPath: 'Folder',
      name: name,
      locator: '/media/Folder/$name',
      sizeBytes: sizeBytes,
    );
  }

  test('upserts clips and reports the source count after a scan', () async {
    final sourceId = await repo.addSource(kind: 'folder', name: 'Folder');

    await repo.upsertClips(
      sourceId: sourceId,
      clips: [clip('a.mp4'), clip('b.mp4')],
      scanToken: 1,
    );
    await repo.finishScan(sourceId: sourceId, scanToken: 1);

    final sources = await repo.sources();
    expect(sources.single.clipCount, 2);
    expect(await repo.clipsForSource(sourceId), hasLength(2));
  });

  test('a complete scan deletes stale clips and updates the count', () async {
    final sourceId = await repo.addSource(kind: 'folder', name: 'Folder');

    await repo.upsertClips(
      sourceId: sourceId,
      clips: [clip('a.mp4'), clip('b.mp4')],
      scanToken: 1,
    );
    await repo.upsertClips(
      sourceId: sourceId,
      clips: [clip('a.mp4', sizeBytes: 99)],
      scanToken: 2,
    );
    final removed = await repo.deleteStaleClips(
      sourceId: sourceId,
      scanToken: 2,
    );
    await repo.finishScan(sourceId: sourceId, scanToken: 2);

    expect(removed, 1);
    final clips = await repo.clipsForSource(sourceId);
    expect(clips.single.key, 'source:1/a.mp4');
    expect(clips.single.sizeBytes, 99);
    expect((await repo.sources()).single.clipCount, 1);
  });

  test('deleting a source cascades to clips and positions', () async {
    final sourceId = await repo.addSource(kind: 'folder', name: 'Folder');
    await repo.upsertClips(
      sourceId: sourceId,
      clips: [clip('a.mp4')],
      scanToken: 1,
    );
    final clipKey = (await repo.clipsForSource(sourceId)).single.key;
    await repo.savePosition(
      clipKey: clipKey,
      positionMs: 120000,
      durationMs: 600000,
    );

    await repo.removeSource(sourceId);

    expect(await repo.clipsForSource(sourceId), isEmpty);
    expect(await repo.positionFor(clipKey), isNull);
    expect(await repo.sources(), isEmpty);
  });

  test('saves and loads the last queue snapshot', () async {
    await repo.saveQueueSnapshot(
      clipKeys: ['a', 'b', 'c'],
      currentIndex: 1,
      mode: QueueMode.folderShuffle,
      repeatCount: 2,
    );

    final snapshot = await repo.loadQueueSnapshot();
    expect(snapshot, isNotNull);
    expect(snapshot!.clipKeysJson, '["a","b","c"]');
    expect(snapshot.currentIndex, 1);
    expect(snapshot.shuffleMode, 'folderShuffle');
    expect(snapshot.repeatCount, 2);
  });

  test('stores settings, history, LUTs, and broadcast destinations', () async {
    await repo.setSetting('shuffle', 'global');
    expect(await repo.setting('shuffle'), 'global');

    await repo.recordHistory('source:1/a.mp4');
    final history = await db.select(db.historyEntries).get();
    expect(history.single.clipKey, 'source:1/a.mp4');

    final lutId = await repo.addLut(
      name: 'Teal and Orange',
      path: '/luts/teal.cube',
      hash: 'abc',
      bundled: true,
    );
    expect(lutId, isPositive);

    final destinationId = await repo.addBroadcastDestination(
      kind: 'rtmps',
      name: 'Twitch',
      url: 'rtmps://live.example.com/app',
      keyRef: 'twitch-key',
    );
    expect(destinationId, isPositive);
  });
}
