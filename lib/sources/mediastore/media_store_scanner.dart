import 'package:flutter/services.dart';

class MediaStoreVideo {
  const MediaStoreVideo({
    required this.id,
    required this.volumeName,
    required this.uri,
    required this.name,
    required this.relativePath,
    required this.durationMs,
    required this.sizeBytes,
    required this.dateModifiedMs,
    required this.width,
    required this.height,
    required this.mimeType,
    this.dataPath,
  });

  final int id;
  final String volumeName;
  final String uri;
  final String name;
  final String relativePath;
  final int durationMs;
  final int sizeBytes;
  final int dateModifiedMs;
  final int width;
  final int height;
  final String? mimeType;
  final String? dataPath;

  String get playableLocator {
    final path = dataPath;
    if (path != null && path.isNotEmpty) return path;
    return uri;
  }

  factory MediaStoreVideo.fromMap(Map<Object?, Object?> map) {
    return MediaStoreVideo(
      id: (map['id'] as num?)?.toInt() ?? 0,
      volumeName: map['volumeName'] as String? ?? 'external',
      uri: map['uri'] as String? ?? '',
      name: map['name'] as String? ?? '',
      relativePath: map['relativePath'] as String? ?? '',
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      dateModifiedMs: (map['dateModifiedMs'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      mimeType: map['mimeType'] as String?,
      dataPath: map['dataPath'] as String?,
    );
  }
}

class MediaStoreScanner {
  const MediaStoreScanner();

  static const MethodChannel _channel = MethodChannel(
    'nz.aghent.loopdrift/media_store',
  );

  Future<bool> hasPermission() async {
    return await _channel.invokeMethod<bool>('hasPermission') ?? false;
  }

  Future<bool> requestPermission() async {
    return await _channel.invokeMethod<bool>('requestPermission') ?? false;
  }

  Future<List<MediaStoreVideo>> listVideos() async {
    final rows =
        await _channel.invokeListMethod<Map<Object?, Object?>>('listVideos') ??
        const [];
    return rows.map(MediaStoreVideo.fromMap).toList(growable: false);
  }
}
