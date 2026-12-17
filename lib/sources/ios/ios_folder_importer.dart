import 'dart:convert';

import '../../data/database.dart';
import '../../data/library_repository.dart';
import '../scan/scan_filter.dart';
import 'ios_folder_scanner.dart';

class IosFolderImporter {
  IosFolderImporter({
    required this.repository,
    this.source = const IosFolderScanner(),
    this.batchSize = 250,
  });

  final LibraryRepository repository;
  final IosFolderSource source;
  final int batchSize;

  Future<int?> importFolder() async {
    final folder = await source.pickFolder();
    if (folder == null) return null;
    final files = await source.listFolder(
      folder,
      videoExtensions: ScanFilter.videoExtensions.toList(growable: false),
    );
    final sourceId = await repository.addSource(
      kind: 'ios_folder',
      name: folder.name,
      configJson: jsonEncode({
        'name': folder.name,
        'bookmark': folder.bookmark,
      }),
    );
    final token = DateTime.now().millisecondsSinceEpoch;
    final batch = <ClipDraft>[];
    var imported = 0;

    Future<void> flush() async {
      await repository.upsertClips(
        sourceId: sourceId,
        clips: List.of(batch),
        scanToken: token,
      );
      batch.clear();
    }

    for (final file in files) {
      if (!ScanFilter.isVideoFile(file.name)) continue;
      batch.add(
        ClipDraft(
          key: 'ios:$sourceId/${file.relativePath}',
          relPath: file.relativePath,
          parentPath: file.parentPath,
          name: file.name,
          locator: file.uri,
          sizeBytes: file.sizeBytes,
          mtimeMs: file.mtimeMs,
        ),
      );
      imported++;
      if (batch.length >= batchSize) await flush();
    }
    if (batch.isNotEmpty) await flush();
    final existing = await repository.sourceById(sourceId);
    final hadClips = (existing?.clipCount ?? 0) > 0;
    if (!(imported == 0 && hadClips)) {
      await repository.deleteStaleClips(sourceId: sourceId, scanToken: token);
    }
    await repository.finishScan(sourceId: sourceId, scanToken: token);
    return imported;
  }

  Future<void> resumeBookmarks(List<SourceEntry> sources) async {
    for (final entry in sources) {
      if (entry.kind != 'ios_folder') continue;
      try {
        final decoded = jsonDecode(entry.configJson);
        if (decoded is! Map) continue;
        final bookmark = decoded['bookmark'];
        if (bookmark is! String || bookmark.isEmpty) continue;
        await source.openBookmark(bookmark);
      } catch (_) {
        // A stale or unreadable bookmark leaves the source indexed.
      }
    }
  }
}
