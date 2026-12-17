import 'cube_lut.dart';

class CubeLutBlender {
  const CubeLutBlender._();

  static CubeLut blend(CubeLut lut, double intensity) {
    if (!intensity.isFinite || intensity < 0 || intensity > 1) {
      throw ArgumentError.value(
        intensity,
        'intensity',
        'must be between 0 and 1',
      );
    }

    final identity = _identityValues(lut);
    final values = List<double>.generate(
      lut.values.length,
      (index) =>
          identity[index] + (lut.values[index] - identity[index]) * intensity,
      growable: false,
    );

    return CubeLut.fromValues(
      size: lut.size,
      title: lut.title,
      domainMin: lut.domainMin,
      domainMax: lut.domainMax,
      values: values,
    );
  }

  static List<double> _identityValues(CubeLut lut) {
    final size = lut.size;
    final values = <double>[];
    for (var blue = 0; blue < size; blue++) {
      for (var green = 0; green < size; green++) {
        for (var red = 0; red < size; red++) {
          values
            ..add(_coordinate(lut.domainMin[0], lut.domainMax[0], red, size))
            ..add(_coordinate(lut.domainMin[1], lut.domainMax[1], green, size))
            ..add(_coordinate(lut.domainMin[2], lut.domainMax[2], blue, size));
        }
      }
    }
    return values;
  }

  static double _coordinate(double min, double max, int index, int size) {
    return min + (max - min) * index / (size - 1);
  }
}
