import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/luts/cube_lut.dart';

const validLut = '''
TITLE "Test LUT"
LUT_3D_SIZE 2
DOMAIN_MIN 0 0 0
DOMAIN_MAX 1 1 1
0 0 0
1 0 0
0 1 0
1 1 0
0 0 1
1 0 1
0 1 1
1 1 1
''';

void main() {
  test('parses a valid 2x2x2 LUT', () {
    final lut = CubeLut.parse(validLut);

    expect(lut.size, 2);
    expect(lut.title, 'Test LUT');
    expect(lut.values.length, 24);
    expect(lut.domainMin, [0, 0, 0]);
    expect(lut.domainMax, [1, 1, 1]);
  });

  test('ignores comments and blank lines', () {
    final lut = CubeLut.parse('''
# comment
LUT_3D_SIZE 2

0 0 0
1 0 0
0 1 0
1 1 0
0 0 1
1 0 1
0 1 1
1 1 1
''');

    expect(lut.values.length, 24);
  });

  test('rejects a missing size', () {
    expect(() => CubeLut.parse('0 0 0'), throwsA(isA<FormatException>()));
  });

  test('rejects sizes outside 2 to 64', () {
    expect(
      () => CubeLut.parse('LUT_3D_SIZE 1'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => CubeLut.parse('LUT_3D_SIZE 65'),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects 1D LUTs', () {
    expect(
      () => CubeLut.parse('LUT_1D_SIZE 16'),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects the wrong number of values', () {
    expect(
      () => CubeLut.parse('LUT_3D_SIZE 2\n0 0 0'),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects non-finite values', () {
    final source = validLut.replaceFirst('1 1 1', 'NaN 1 1');
    expect(() => CubeLut.parse(source), throwsA(isA<FormatException>()));
  });

  test('rejects an invalid domain', () {
    final source = validLut.replaceFirst(
      'DOMAIN_MAX 1 1 1',
      'DOMAIN_MAX 0 0 0',
    );
    expect(() => CubeLut.parse(source), throwsA(isA<FormatException>()));
  });

  test('rejects a file over the size cap', () {
    final source = validLut + ('#' * CubeLut.maxBytes);
    expect(() => CubeLut.parse(source), throwsA(isA<FormatException>()));
  });
}
