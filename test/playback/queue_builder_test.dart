import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';

void main() {
  const clips = [
    QueueClip(id: 'a1', relativePath: 'A/one.mp4'),
    QueueClip(id: 'a2', relativePath: 'A/two.mp4'),
    QueueClip(id: 'a3', relativePath: 'A/three.mp4'),
    QueueClip(id: 'b1', relativePath: 'B/one.mp4'),
    QueueClip(id: 'b2', relativePath: 'B/two.mp4'),
    QueueClip(id: 'c1', relativePath: 'C/one.mp4'),
  ];

  test('sequential sorts by normalized path', () {
    final queue = QueueBuilder().build(
      clips: clips.reversed.toList(),
      mode: QueueMode.sequential,
    );

    expect(queue, ['a1', 'a3', 'a2', 'b1', 'b2', 'c1']);
  });

  test('sequential starts with the selected clip', () {
    final queue = QueueBuilder().build(
      clips: clips,
      mode: QueueMode.sequential,
      firstClipId: 'b2',
    );

    expect(queue.first, 'b2');
    expect(queue.toSet(), clips.map((clip) => clip.id).toSet());
  });

  test('global shuffle contains each clip once and is seeded', () {
    final first = QueueBuilder(
      random: Random(7),
    ).build(clips: clips, mode: QueueMode.shuffle);
    final second = QueueBuilder(
      random: Random(7),
    ).build(clips: clips, mode: QueueMode.shuffle);

    expect(first, second);
    expect(first.toSet(), clips.map((clip) => clip.id).toSet());
    expect(first.length, clips.length);
  });

  test('global shuffle avoids the last played clip first when possible', () {
    for (var seed = 0; seed < 20; seed++) {
      final queue = QueueBuilder(
        random: Random(seed),
      ).build(clips: clips, mode: QueueMode.shuffle, lastPlayedClipId: 'a1');

      expect(queue.first, isNot('a1'));
    }
  });

  test('global shuffle avoids recent clips at refill when possible', () {
    final recent = clips.map((clip) => clip.id).take(5).toSet();

    for (var seed = 0; seed < 20; seed++) {
      final queue = QueueBuilder(
        random: Random(seed),
      ).build(clips: clips, mode: QueueMode.shuffle, recentClipIds: recent);

      expect(queue.first, 'c1');
    }
  });

  test('global shuffle starts with the selected clip', () {
    final queue = QueueBuilder(
      random: Random(3),
    ).build(clips: clips, mode: QueueMode.shuffle, firstClipId: 'b2');

    expect(queue.first, 'b2');
  });

  test('folder shuffle keeps each folder contiguous', () {
    for (var seed = 0; seed < 20; seed++) {
      final queue = QueueBuilder(
        random: Random(seed),
      ).build(clips: clips, mode: QueueMode.folderShuffle);

      expect(queue.toSet(), clips.map((clip) => clip.id).toSet());
      expect(_isContiguous(queue, clips, 'A'), isTrue);
      expect(_isContiguous(queue, clips, 'B'), isTrue);
      expect(_isContiguous(queue, clips, 'C'), isTrue);
    }
  });

  test(
    'folder shuffle starts the selected clip then the rest of its folder',
    () {
      final queue = QueueBuilder(
        random: Random(11),
      ).build(clips: clips, mode: QueueMode.folderShuffle, firstClipId: 'b2');

      expect(queue.first, 'b2');
      expect(queue.sublist(0, 2).toSet(), {'b1', 'b2'});
      expect(_isContiguous(queue, clips, 'A'), isTrue);
      expect(_isContiguous(queue, clips, 'B'), isTrue);
      expect(_isContiguous(queue, clips, 'C'), isTrue);
    },
  );

  test('duplicate ids collapse to one queue item', () {
    final queue = QueueBuilder().build(
      clips: const [
        QueueClip(id: 'a', relativePath: 'a.mp4'),
        QueueClip(id: 'a', relativePath: 'a.mp4'),
      ],
      mode: QueueMode.sequential,
    );

    expect(queue, ['a']);
  });
}

bool _isContiguous(List<String> queue, List<QueueClip> clips, String folder) {
  final indexes = <int>[];
  for (var index = 0; index < queue.length; index++) {
    final clip = clips.firstWhere((item) => item.id == queue[index]);
    if (clip.parentPath == folder) indexes.add(index);
  }
  if (indexes.isEmpty) return true;
  return indexes.last - indexes.first + 1 == indexes.length;
}
