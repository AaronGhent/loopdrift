import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/variants/variant_resolver.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('loopdrift_variants_');
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  File write(String relative) {
    final file = File(p.join(root.path, relative));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('');
    return file;
  }

  test('falls back to the original when no variant exists', () {
    final original = write('clip.mp4');
    expect(VariantResolver.preferred(original.path), original.path);
  });

  test('prefers a 1080p folder with the same name', () {
    final original = write('clip.mp4');
    final variant = write(p.join('1080p', 'clip.mp4'));
    expect(VariantResolver.preferred(original.path), variant.path);
  });

  test('prefers a 1080p folder with the .1080p suffix', () {
    final original = write('clip.mp4');
    final variant = write(p.join('1080p', 'clip.1080p.mp4'));
    expect(VariantResolver.preferred(original.path), variant.path);
  });

  test('prefers a sibling .1080p file', () {
    final original = write('clip.mp4');
    final variant = write('clip.1080p.mp4');
    expect(VariantResolver.preferred(original.path), variant.path);
  });

  test('leaves content URIs unchanged', () {
    const uri = 'content://media/external/video/media/1';
    expect(VariantResolver.preferred(uri), uri);
  });
}
