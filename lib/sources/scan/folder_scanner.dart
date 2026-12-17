import 'dart:io';

import 'package:path/path.dart' as p;

import 'scan_filter.dart';

class ScannedVideo {
  const ScannedVideo({
    required this.absolutePath,
    required this.relativePath,
    required this.parentPath,
    required this.name,
    required this.sizeBytes,
    required this.mtimeMs,
  });

  final String absolutePath;
  final String relativePath;
  final String parentPath;
  final String name;
  final int sizeBytes;
  final int mtimeMs;
}

class FolderScanner {
  const FolderScanner();

  Stream<ScannedVideo> scan(String rootPath) async* {
    final root = Directory(rootPath);
    if (!await root.exists()) {
      throw FileSystemException('Source root does not exist', rootPath);
    }
    yield* _walk(root, root.path);
  }

  Stream<ScannedVideo> _walk(Directory directory, String rootPath) async* {
    try {
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is Directory) {
          final name = p.basename(entity.path);
          if (ScanFilter.isSystemDirectory(name)) continue;
          yield* _walk(entity, rootPath);
          continue;
        }
        if (entity is! File) continue;

        final name = p.basename(entity.path);
        if (!ScanFilter.isVideoFile(name)) continue;

        try {
          final stat = await entity.stat();
          final relative = p
              .split(p.relative(entity.path, from: rootPath))
              .join('/');
          final parent = p.posix.dirname(relative);

          yield ScannedVideo(
            absolutePath: entity.path,
            relativePath: relative,
            parentPath: parent == '.' ? '' : parent,
            name: name,
            sizeBytes: stat.size,
            mtimeMs: stat.modified.millisecondsSinceEpoch,
          );
        } on FileSystemException {
          continue;
        }
      }
    } on FileSystemException {
      return;
    }
  }
}
