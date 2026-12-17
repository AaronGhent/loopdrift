import '../../data/library_repository.dart';
import '../probe/video_probe.dart';
import 'folder_scanner.dart';

class ScanResult {
  const ScanResult({
    required this.scanToken,
    required this.videosFound,
    required this.staleRemoved,
  });

  final int scanToken;
  final int videosFound;
  final int staleRemoved;
}

class ScanCoordinator {
  ScanCoordinator({
    required this.repository,
    this.scanner = const FolderScanner(),
    this.probeService,
    this.batchSize = 250,
  });

  final LibraryRepository repository;
  final FolderScanner scanner;
  final VideoProbeService? probeService;
  final int batchSize;

  Future<ScanResult> scan({
    required int sourceId,
    required String rootPath,
    int? scanToken,
  }) async {
    final token = scanToken ?? DateTime.now().millisecondsSinceEpoch;
    final batch = <ClipDraft>[];
    var videosFound = 0;
    final existing = await repository.sourceById(sourceId);
    final hadClips = (existing?.clipCount ?? 0) > 0;
    final existingByKey = {
      for (final clip in await repository.clipsForSource(sourceId))
        clip.key: clip,
    };

    await for (final video in scanner.scan(rootPath)) {
      videosFound++;
      final key = 'source:$sourceId/${video.relativePath}';
      final existingClip = existingByKey[key];
      final unchanged =
          existingClip != null &&
          existingClip.sizeBytes == video.sizeBytes &&
          existingClip.mtimeMs == video.mtimeMs;
      final probe = unchanged
          ? null
          : await probeService?.probe(video.absolutePath);
      batch.add(
        ClipDraft(
          key: key,
          relPath: video.relativePath,
          parentPath: video.parentPath,
          name: video.name,
          locator: video.absolutePath,
          sizeBytes: video.sizeBytes,
          mtimeMs: video.mtimeMs,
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
      if (batch.length >= batchSize) {
        await repository.upsertClips(
          sourceId: sourceId,
          clips: List.of(batch),
          scanToken: token,
        );
        batch.clear();
      }
    }

    if (batch.isNotEmpty) {
      await repository.upsertClips(
        sourceId: sourceId,
        clips: List.of(batch),
        scanToken: token,
      );
    }

    final staleRemoved = videosFound == 0 && hadClips
        ? 0
        : await repository.deleteStaleClips(
            sourceId: sourceId,
            scanToken: token,
          );
    await repository.finishScan(sourceId: sourceId, scanToken: token);

    return ScanResult(
      scanToken: token,
      videosFound: videosFound,
      staleRemoved: staleRemoved,
    );
  }
}
