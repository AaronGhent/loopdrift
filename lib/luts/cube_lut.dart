class CubeLut {
  CubeLut._({
    required this.size,
    required this.title,
    required this.domainMin,
    required this.domainMax,
    required this.values,
  });

  static const int maxSize = 64;
  static const int maxBytes = 4 * 1024 * 1024;

  final int size;
  final String? title;
  final List<double> domainMin;
  final List<double> domainMax;
  final List<double> values;

  factory CubeLut.fromValues({
    required int size,
    required List<double> values,
    String? title,
    List<double> domainMin = const [0, 0, 0],
    List<double> domainMax = const [1, 1, 1],
  }) {
    if (size < 2 || size > maxSize) {
      throw ArgumentError.value(size, 'size', 'must be between 2 and $maxSize');
    }
    if (domainMin.length != 3 || domainMax.length != 3) {
      throw ArgumentError('LUT domains must have three values.');
    }
    for (var channel = 0; channel < 3; channel++) {
      final min = domainMin[channel];
      final max = domainMax[channel];
      if (!min.isFinite || !max.isFinite || max <= min) {
        throw ArgumentError('LUT domain is invalid.');
      }
    }
    final expected = size * size * size * 3;
    if (values.length != expected) {
      throw ArgumentError.value(
        values.length,
        'values',
        'expected $expected values',
      );
    }
    for (final value in values) {
      if (!value.isFinite) throw ArgumentError('LUT values must be finite.');
    }
    return CubeLut._(
      size: size,
      title: title,
      domainMin: List.unmodifiable(domainMin),
      domainMax: List.unmodifiable(domainMax),
      values: List.unmodifiable(values),
    );
  }

  factory CubeLut.parse(String source) {
    if (source.length > maxBytes) {
      throw const FormatException('LUT file is larger than the size cap.');
    }

    int? size;
    String? title;
    var domainMin = const [0.0, 0.0, 0.0];
    var domainMax = const [1.0, 1.0, 1.0];
    final values = <double>[];
    var sawSize = false;

    for (final rawLine in source.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final parts = line.split(RegExp(r'\s+'));
      final key = parts.first.toUpperCase();

      if (key == 'TITLE') {
        title = line.substring(5).trim().replaceAll('"', '');
        continue;
      }

      if (key == 'LUT_3D_SIZE') {
        if (parts.length != 2) {
          throw const FormatException('LUT_3D_SIZE needs one value.');
        }
        final parsed = int.tryParse(parts[1]);
        if (parsed == null || parsed < 2 || parsed > maxSize) {
          throw const FormatException(
            'LUT_3D_SIZE must be between 2 and $maxSize.',
          );
        }
        size = parsed;
        sawSize = true;
        continue;
      }

      if (key == 'LUT_1D_SIZE') {
        throw const FormatException('1D LUTs are not supported.');
      }

      if (key == 'DOMAIN_MIN') {
        domainMin = _parseTriple(parts, key);
        continue;
      }

      if (key == 'DOMAIN_MAX') {
        domainMax = _parseTriple(parts, key);
        continue;
      }

      if (!sawSize || size == null) {
        throw const FormatException('LUT values appear before LUT_3D_SIZE.');
      }

      if (parts.length != 3) {
        throw const FormatException('LUT rows must have three values.');
      }

      for (final part in parts) {
        final value = double.tryParse(part);
        if (value == null || !value.isFinite) {
          throw FormatException('Invalid LUT value: $part');
        }
        values.add(value);
      }
    }

    if (size == null) {
      throw const FormatException('Missing LUT_3D_SIZE.');
    }

    for (var channel = 0; channel < 3; channel++) {
      if (!domainMin[channel].isFinite ||
          !domainMax[channel].isFinite ||
          domainMax[channel] <= domainMin[channel]) {
        throw const FormatException('LUT domain is invalid.');
      }
    }

    final expected = size * size * size * 3;
    if (values.length != expected) {
      throw FormatException(
        'Expected $expected LUT values, found ${values.length}.',
      );
    }

    return CubeLut._(
      size: size,
      title: title,
      domainMin: List.unmodifiable(domainMin),
      domainMax: List.unmodifiable(domainMax),
      values: List.unmodifiable(values),
    );
  }

  String toCubeText() {
    final buffer = StringBuffer()
      ..writeln('TITLE "${title ?? 'Loopdrift LUT'}"')
      ..writeln('LUT_3D_SIZE $size')
      ..writeln('DOMAIN_MIN ${domainMin.join(' ')}')
      ..writeln('DOMAIN_MAX ${domainMax.join(' ')}');
    for (var index = 0; index < values.length; index += 3) {
      buffer.writeln(
        '${values[index]} ${values[index + 1]} ${values[index + 2]}',
      );
    }
    return buffer.toString();
  }

  static List<double> _parseTriple(List<String> parts, String key) {
    if (parts.length != 4) {
      throw FormatException('$key needs three values.');
    }
    final triple = <double>[];
    for (final part in parts.sublist(1)) {
      final value = double.tryParse(part);
      if (value == null || !value.isFinite) {
        throw FormatException('Invalid $key value: $part');
      }
      triple.add(value);
    }
    return triple;
  }
}
