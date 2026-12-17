import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/scan/folder_scanner.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('loopdrift_scan_');
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  void write(String relativePath) {
    final file = File(p.join(root.path, relativePath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('');
  }

  test('finds video files and skips hidden and system folders', () async {
    write('A/one.mp4');
    write('A/two.txt');
    write('B/three.mkv');
    write('.hidden/four.mp4');
    write('@eaDir/five.mp4');
    write('._six.mp4');
    write('seven.MP4');

    final videos = await const FolderScanner().scan(root.path).toList();
    final paths = videos.map((video) => video.relativePath).toSet();

    expect(paths, {'A/one.mp4', 'B/three.mkv', 'seven.MP4'});
    expect(
      videos.firstWhere((video) => video.name == 'one.mp4').parentPath,
      'A',
    );
  });

  test('returns no videos for a missing root', () async {
    final videos = await const FolderScanner()
        .scan(p.join(root.path, 'missing'))
        .toList();

    expect(videos, isEmpty);
  });

  test('walks a 10k file tree', () async {
    for (var folder = 0; folder < 100; folder++) {
      final directory = Directory(p.join(root.path, 'folder_$folder'))
        ..createSync(recursive: true);
      for (var file = 0; file < 100; file++) {
        final extension = file < 5 ? 'mp4' : 'txt';
        File(
          p.join(directory.path, 'file_$file.$extension'),
        ).writeAsStringSync('');
      }
    }

    final count = await const FolderScanner()
        .scan(root.path)
        .fold<int>(0, (count, _) => count + 1);

    expect(count, 500);
  });
}
