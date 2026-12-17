import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/features/library/folder_screen.dart';
import 'package:loopdrift/features/library/folder_tree.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('plays all nested folder clips and queues them on clip tap', (
    tester,
  ) async {
    final clips = [
      const ClipEntry(
        id: 1,
        sourceId: 1,
        key: 'one',
        relPath: 'one.mp4',
        parentPath: '',
        name: 'one.mp4',
        locator: '/tmp/one.mp4',
        sizeBytes: 1,
        mtimeMs: 0,
        durationMs: 0,
        width: 0,
        height: 0,
        isHdr: false,
        lastSeenScan: 1,
        errorCount: 0,
      ),
      const ClipEntry(
        id: 2,
        sourceId: 1,
        key: 'two',
        relPath: 'sub/two.mp4',
        parentPath: 'sub',
        name: 'two.mp4',
        locator: '/tmp/sub/two.mp4',
        sizeBytes: 1,
        mtimeMs: 0,
        durationMs: 0,
        width: 0,
        height: 0,
        isHdr: false,
        lastSeenScan: 1,
        errorCount: 0,
      ),
    ];
    final root = FolderTreeBuilder.build<ClipEntry>(
      clips,
      (clip) => clip.parentPath,
    );
    List<ClipEntry>? played;
    QueueMode? mode;
    ClipEntry? opened;
    List<ClipEntry>? openedQueue;

    await tester.pumpWidget(
      MaterialApp(
        home: FolderScreen(
          title: 'root',
          node: root,
          onOpen: (clip, queue) {
            opened = clip;
            openedQueue = queue;
          },
          onPlayFolder: (queue, queueMode) {
            played = queue;
            mode = queueMode;
          },
        ),
      ),
    );

    await tester.tap(find.text('Play folder'));
    await tester.pump();
    expect(played?.map((clip) => clip.key), ['one', 'two']);
    expect(mode, QueueMode.sequential);

    await tester.tap(find.text('one.mp4').first);
    await tester.pump();
    expect(opened?.key, 'one');
    expect(openedQueue?.map((clip) => clip.key), ['one', 'two']);
  });
}
