import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/luts/lut_catalog.dart';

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
}
