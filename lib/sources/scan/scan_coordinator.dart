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

    await for (final video in scanner.scan(rootPath)) {
      videosFound++;
      final probe = await probeService?.probe(video.absolutePath);
      batch.add(
        ClipDraft(
          key: 'source:$sourceId/${video.relativePath}',
          relPath: video.relativePath,
          parentPath: video.parentPath,
          name: video.name,
          locator: video.absolutePath,
          sizeBytes: video.sizeBytes,
          mtimeMs: video.mtimeMs,
          width: probe?.width ?? 0,
          height: probe?.height ?? 0,
          videoCodec: probe?.codec,
          bitDepth: probe?.bitDepth,
          transfer: probe?.transfer.name,
          primaries: probe?.primaries.name,
          frameRate: probe?.frameRate,
          isHdr: probe?.isHdr ?? false,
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

    final staleRemoved = await repository.deleteStaleClips(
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
