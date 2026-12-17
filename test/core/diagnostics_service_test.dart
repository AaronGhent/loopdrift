import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/core/diagnostics/diagnostics_service.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';

void main() {
  test('collects source, clip, HDR, position, and snapshot counts', () async {
    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final repository = LibraryRepository(database);
    final sourceId = await repository.addSource(kind: 'folder', name: 'Test');
    await repository.upsertClips(
      sourceId: sourceId,
      clips: const [
        ClipDraft(
          key: 'a',
          relPath: 'a.mp4',
          parentPath: '',
          name: 'a.mp4',
          locator: '/a.mp4',
          isHdr: true,
        ),
        ClipDraft(
          key: 'b',
          relPath: 'b.mp4',
          parentPath: '',
          name: 'b.mp4',
          locator: '/b.mp4',
        ),
      ],
      scanToken: 1,
    );
    await repository.savePosition(
      clipKey: 'a',
      positionMs: 1000,
      durationMs: 2000,
    );
    await repository.saveQueueSnapshot(
      clipKeys: ['a', 'b'],
      currentIndex: 0,
      mode: QueueMode.sequential,
      repeatCount: 1,
    );

    final report = await DiagnosticsService(repository).collect();

    expect(report.sources, 1);
    expect(report.clips, 2);
    expect(report.hdrClips, 1);
    expect(report.positions, 1);
    expect(report.hasQueueSnapshot, isTrue);
    expect(report.toText(), contains('hdr clips: 1'));
  });
}
