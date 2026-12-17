import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/features/library/folder_tree.dart';

void main() {
  test('builds nested folders and totals their clips', () {
    final root = FolderTreeBuilder.build<String>(
      ['A/one.mp4', 'A/B/two.mp4', 'C/three.mp4', 'root.mp4'],
      (path) {
        final index = path.lastIndexOf('/');
        return index < 0 ? '' : path.substring(0, index);
      },
    );

    expect(root.clips, ['root.mp4']);
    expect(root.children.keys.toSet(), {'A', 'C'});
    expect(root.children['A']!.children.keys, {'B'});
    expect(root.children['A']!.clips, ['A/one.mp4']);
    expect(root.children['A']!.children['B']!.clips, ['A/B/two.mp4']);
    expect(root.children['A']!.totalClipCount, 2);
    expect(root.children['C']!.totalClipCount, 1);
    expect(root.totalClipCount, 4);
    expect(root.allClips, [
      'root.mp4',
      'A/one.mp4',
      'A/B/two.mp4',
      'C/three.mp4',
    ]);
    expect(root.children['A']!.allClips, ['A/one.mp4', 'A/B/two.mp4']);
  });
}
