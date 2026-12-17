import 'dart:convert';

import '../../data/library_repository.dart';
import '../probe/video_probe.dart';
import '../scan/scan_filter.dart';
import 'saf_scanner.dart';

class SafImporter {
  SafImporter({
    required this.repository,
    this.source = const SafScanner(),
    this.probeService = const VideoProbeService(),
    this.batchSize = 250,
  });

  final LibraryRepository repository;
  final SafTreeSource source;
  final VideoProbeService probeService;
  final int batchSize;

  Future<int?> importTree() async {
    final tree = await source.pickTree();
    if (tree == null) return null;
    final files = await source.listTree(
      tree,
      videoExtensions: ScanFilter.videoExtensions.toList(growable: false),
      systemDirectories: ScanFilter.systemDirectories.toList(growable: false),
    );
    final sourceId = await repository.addSource(
      kind: 'saf',
      name: tree.name,
      configJson: jsonEncode({'treeUri': tree.uri}),
    );
    final token = DateTime.now().millisecondsSinceEpoch;
    final batch = <ClipDraft>[];
    var imported = 0;
    final existingByKey = {
      for (final clip in await repository.clipsForSource(sourceId))
        clip.key: clip,
    };

    Future<void> flush() async {
      await repository.upsertClips(
        sourceId: sourceId,
        clips: List.of(batch),
        scanToken: token,
      );
      batch.clear();
    }

    for (final file in files) {
      final key = 'saf:$sourceId/${file.relativePath}';
      final existingClip = existingByKey[key];
      final unchanged =
          existingClip != null &&
          existingClip.sizeBytes == file.sizeBytes &&
          existingClip.mtimeMs == file.mtimeMs;
      final probe = unchanged ? null : await probeService.probe(file.uri);
      batch.add(
        ClipDraft(
          key: key,
          relPath: file.relativePath,
          parentPath: file.parentPath,
          name: file.name,
          locator: file.uri,
          sizeBytes: file.sizeBytes,
          mtimeMs: file.mtimeMs,
          width: probe?.width,
          height: probe?.height,
          videoCodec: probe?.codec,
          bitDepth: probe?.bitDepth,
          transfer: probe?.transfer.name,
          primaries: probe?.primaries.name,
          frameRate: probe?.frameRate,
          isHdr: probe?.isHdr,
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
}
