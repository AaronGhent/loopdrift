import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/scan/scan_filter.dart';

void main() {
  test('accepts known video extensions case-insensitively', () {
    expect(ScanFilter.isVideoFile('clip.mp4'), isTrue);
    expect(ScanFilter.isVideoFile('clip.MKV'), isTrue);
    expect(ScanFilter.isVideoFile('clip.m2ts'), isTrue);
  });

  test('rejects non-video and extensionless files', () {
    expect(ScanFilter.isVideoFile('notes.txt'), isFalse);
    expect(ScanFilter.isVideoFile('README'), isFalse);
    expect(ScanFilter.isVideoFile('clip.'), isFalse);
  });

  test('rejects macOS resource fork files', () {
    expect(ScanFilter.isVideoFile('._clip.mp4'), isFalse);
  });

  test('skips hidden and system directories', () {
    expect(ScanFilter.isSystemDirectory('.git'), isTrue);
    expect(ScanFilter.isSystemDirectory('@eaDir'), isTrue);
    expect(ScanFilter.isSystemDirectory('#recycle'), isTrue);
    expect(ScanFilter.isSystemDirectory('System Volume Information'), isTrue);
    expect(ScanFilter.isSystemDirectory('Videos'), isFalse);
  });
}
