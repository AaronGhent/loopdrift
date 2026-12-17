import '../../data/library_repository.dart';
import '../probe/video_probe.dart';
import 'media_store_scanner.dart';

class MediaStoreImporter {
  MediaStoreImporter({
    required this.repository,
    this.scanner = const MediaStoreScanner(),
    this.probeService = const VideoProbeService(),
  });

  final LibraryRepository repository;
  final MediaStoreScanner scanner;
  final VideoProbeService probeService;

  Future<int> importVideos() async {
    if (!await scanner.hasPermission()) {
      final granted = await scanner.requestPermission();
      if (!granted) {
        throw StateError('Media permission was not granted.');
      }
    }

    final videos = await scanner.listVideos();
    final existing = await repository.sourceByKind('mediaStore');
    final sourceId =
        existing?.id ??
        await repository.addSource(kind: 'mediaStore', name: 'Device videos');
    final token = DateTime.now().millisecondsSinceEpoch;

    final clips = <ClipDraft>[];
    for (final video in videos) {
      final probe = await probeService.probe(video.uri);
      clips.add(
        ClipDraft(
          key: 'mediastore:${video.volumeName}:${video.id}',
          relPath: '${video.relativePath}${video.name}',
          parentPath: video.relativePath.replaceFirst(RegExp(r'/$'), ''),
          name: video.name,
          locator: video.playableLocator,
          sizeBytes: video.sizeBytes,
          mtimeMs: video.dateModifiedMs,
          durationMs: video.durationMs,
          width: probe?.width ?? video.width,
          height: probe?.height ?? video.height,
          videoCodec: probe?.codec,
          bitDepth: probe?.bitDepth,
          transfer: probe?.transfer.name,
          primaries: probe?.primaries.name,
          frameRate: probe?.frameRate,
          isHdr: probe?.isHdr ?? false,
        ),
      );
    }

    await repository.upsertClips(
      sourceId: sourceId,
      clips: clips,
      scanToken: token,
    );
    await repository.deleteStaleClips(sourceId: sourceId, scanToken: token);
    await repository.finishScan(sourceId: sourceId, scanToken: token);
    return videos.length;
  }
}
