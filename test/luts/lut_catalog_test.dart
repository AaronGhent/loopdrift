import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/luts/cube_lut.dart';
import 'package:loopdrift/luts/lut_blend_cache.dart';
import 'package:loopdrift/luts/lut_catalog.dart';

const whiteLut = '''
LUT_3D_SIZE 2
1 1 1
1 1 1
1 1 1
1 1 1
1 1 1
1 1 1
1 1 1
1 1 1
''';

void main() {
  test('catalog lists only the six owned LUTs', () {
    expect(LutCatalog.bundled, hasLength(6));
    expect(LutCatalog.bundled.map((lut) => lut.id).toSet(), {
      'animate_diff_pop',
      'teal_and_orange',
      'cyberpunk_neon',
      'bleach_bypass',
      'warm_film',
      'cool_moonlight',
    });
    expect(
      LutCatalog.bundled.every(
        (lut) => lut.assetPath.startsWith('assets/luts/'),
      ),
      isTrue,
    );
  });

  test('blend cache reuses the same hash and intensity', () {
    final lut = CubeLut.parse(whiteLut);
    final cache = LutBlendCache();

    final first = cache.blend(hash: 'abc', lut: lut, intensity: 0.5);
    final second = cache.blend(hash: 'abc', lut: lut, intensity: 0.5);
    final third = cache.blend(hash: 'abc', lut: lut, intensity: 0.6);

    expect(identical(first, second), isTrue);
    expect(identical(first, third), isFalse);
    expect(cache.length, 2);
  });

  test('clear empties the cache', () {
    final lut = CubeLut.parse(whiteLut);
    final cache = LutBlendCache()..blend(hash: 'abc', lut: lut, intensity: 0.5);

    cache.clear();
    expect(cache.length, 0);
  });
}
