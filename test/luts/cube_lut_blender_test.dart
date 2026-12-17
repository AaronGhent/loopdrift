import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/luts/cube_lut.dart';
import 'package:loopdrift/luts/cube_lut_blender.dart';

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
  test('intensity zero returns the identity LUT', () {
    final lut = CubeLut.parse(whiteLut);
    final blended = CubeLutBlender.blend(lut, 0);

    expect(blended.values.sublist(0, 9), [0, 0, 0, 1, 0, 0, 0, 1, 0]);
    expect(blended.values.sublist(21), [1, 1, 1]);
  });

  test('intensity one returns the source LUT', () {
    final lut = CubeLut.parse(whiteLut);
    final blended = CubeLutBlender.blend(lut, 1);

    expect(blended.values, lut.values);
  });

  test('intensity half blends toward white', () {
    final lut = CubeLut.parse(whiteLut);
    final blended = CubeLutBlender.blend(lut, 0.5);

    expect(blended.values.sublist(0, 6), [0.5, 0.5, 0.5, 1, 0.5, 0.5]);
  });

  test('preserves the size, title, and domain', () {
    final lut = CubeLut.parse(
      whiteLut.replaceFirst(
        'LUT_3D_SIZE 2',
        'TITLE "White"\nLUT_3D_SIZE 2\nDOMAIN_MIN 0 0 0\nDOMAIN_MAX 2 2 2',
      ),
    );
    final blended = CubeLutBlender.blend(lut, 0.25);

    expect(blended.size, lut.size);
    expect(blended.title, lut.title);
    expect(blended.domainMax, lut.domainMax);
  });

  test('rejects intensities outside zero to one', () {
    final lut = CubeLut.parse(whiteLut);

    expect(() => CubeLutBlender.blend(lut, -0.1), throwsArgumentError);
    expect(() => CubeLutBlender.blend(lut, 1.1), throwsArgumentError);
    expect(() => CubeLutBlender.blend(lut, double.nan), throwsArgumentError);
  });
}
