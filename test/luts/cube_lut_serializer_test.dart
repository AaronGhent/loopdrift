import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/luts/cube_lut.dart';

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
  test('round trips a cube LUT through text', () {
    final original = CubeLut.parse(whiteLut);
    final restored = CubeLut.parse(original.toCubeText());

    expect(restored.size, original.size);
    expect(restored.values, original.values);
    expect(restored.domainMin, original.domainMin);
    expect(restored.domainMax, original.domainMax);
  });
}
