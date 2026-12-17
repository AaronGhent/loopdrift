import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/mediastore/media_store_scanner.dart';

void main() {
  test('maps the volume name and prefers a direct path', () {
    final video = MediaStoreVideo.fromMap({
      'id': 42,
      'volumeName': 'external_primary',
      'uri': 'content://media/external_primary/video/media/42',
      'name': 'clip.mp4',
      'relativePath': 'Movies/',
      'durationMs': 12000,
      'sizeBytes': 100,
      'dateModifiedMs': 1700000000000,
      'width': 1280,
      'height': 720,
      'mimeType': 'video/mp4',
      'dataPath': '/storage/emulated/0/Movies/clip.mp4',
    });

    expect(video.volumeName, 'external_primary');
    expect(video.playableLocator, '/storage/emulated/0/Movies/clip.mp4');
  });

  test('falls back to the content URI when no path exists', () {
    final video = MediaStoreVideo.fromMap({
      'id': 7,
      'volumeName': '1234-5678',
      'uri': 'content://media/1234-5678/video/media/7',
      'name': 'clip.mp4',
      'relativePath': 'Movies/',
      'durationMs': 5000,
      'sizeBytes': 100,
      'dateModifiedMs': 1700000000000,
      'width': 1920,
      'height': 1080,
      'mimeType': 'video/mp4',
      'dataPath': null,
    });

    expect(video.volumeName, '1234-5678');
    expect(video.playableLocator, 'content://media/1234-5678/video/media/7');
  });
}
