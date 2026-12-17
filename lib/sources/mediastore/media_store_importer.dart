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
    final hadClips = (existing?.clipCount ?? 0) > 0;
    final sourceId =
        existing?.id ??
        await repository.addSource(kind: 'mediaStore', name: 'Device videos');
    final token = DateTime.now().millisecondsSinceEpoch;
    final existingByKey = {
      for (final clip in await repository.clipsForSource(sourceId))
        clip.key: clip,
    };

    final clips = <ClipDraft>[];
    for (final video in videos) {
      final key = 'mediastore:${video.volumeName}:${video.id}';
      final existingClip = existingByKey[key];
      final unchanged =
          existingClip != null &&
          existingClip.sizeBytes == video.sizeBytes &&
          existingClip.mtimeMs == video.dateModifiedMs;
      final probe = unchanged ? null : await probeService.probe(video.uri);
      clips.add(
        ClipDraft(
          key: key,
          relPath: '${video.relativePath}${video.name}',
          parentPath: video.relativePath.replaceFirst(RegExp(r'/$'), ''),
          name: video.name,
          locator: video.playableLocator,
          sizeBytes: video.sizeBytes,
          mtimeMs: video.dateModifiedMs,
          durationMs: video.durationMs,
          width: unchanged ? null : (probe?.width ?? video.width),
          height: unchanged ? null : (probe?.height ?? video.height),
          videoCodec: probe?.codec,
          bitDepth: probe?.bitDepth,
          transfer: probe?.transfer.name,
          primaries: probe?.primaries.name,
          frameRate: probe?.frameRate,
          isHdr: probe?.isHdr,
        ),
      );
    }

    await repository.upsertClips(
      sourceId: sourceId,
      clips: clips,
      scanToken: token,
    );
    if (!(videos.isEmpty && hadClips)) {
      await repository.deleteStaleClips(sourceId: sourceId, scanToken: token);
    }
    await repository.finishScan(sourceId: sourceId, scanToken: token);
    return videos.length;
  }
}
