import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/sources/scan/scan_coordinator.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late LoopdriftDatabase db;
  late LibraryRepository repository;

  setUp(() {
    root = Directory.systemTemp.createTempSync('loopdrift_coordinator_');
    db = LoopdriftDatabase.memory();
    repository = LibraryRepository(db);
  });

  tearDown(() async {
    await db.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  void write(String relativePath) {
    final file = File(p.join(root.path, relativePath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('video');
  }

  test('scans a folder, batches clips, and records the source count', () async {
    write('A/one.mp4');
    write('B/two.mkv');
    final sourceId = await repository.addSource(kind: 'folder', name: 'Root');

    final result = await ScanCoordinator(
      repository: repository,
      batchSize: 1,
    ).scan(sourceId: sourceId, rootPath: root.path, scanToken: 1);

    expect(result.videosFound, 2);
    expect(result.staleRemoved, 0);
    expect(await repository.clipsForSource(sourceId), hasLength(2));
    expect((await repository.sources()).single.clipCount, 2);
  });

  test('removes clips that disappeared before the next scan', () async {
    write('A/one.mp4');
    write('A/two.mp4');
    final sourceId = await repository.addSource(kind: 'folder', name: 'Root');
    final coordinator = ScanCoordinator(repository: repository);

    await coordinator.scan(
      sourceId: sourceId,
      rootPath: root.path,
      scanToken: 1,
    );
    File(p.join(root.path, 'A/two.mp4')).deleteSync();
    final result = await coordinator.scan(
      sourceId: sourceId,
      rootPath: root.path,
      scanToken: 2,
    );

    expect(result.staleRemoved, 1);
    final clips = await repository.clipsForSource(sourceId);
    expect(clips.single.key, 'source:$sourceId/A/one.mp4');
    expect((await repository.sources()).single.clipCount, 1);
  });
}
