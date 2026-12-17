import 'dart:io';

import 'package:loopdrift/luts/cube_lut.dart';
import 'package:loopdrift/luts/cube_lut_blender.dart';

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln(
      'Usage: dart run tool/blend_lut.dart <input.cube> <intensity> <output.cube>',
    );
    exitCode = 64;
    return;
  }
  final source = File(args[0]);
  if (!source.existsSync()) {
    stderr.writeln('Missing LUT: ${args[0]}');
    exitCode = 66;
    return;
  }
  final intensity = double.tryParse(args[1]);
  if (intensity == null || intensity < 0 || intensity > 1) {
    stderr.writeln('Intensity must be between 0 and 1.');
    exitCode = 65;
    return;
  }
  try {
    final lut = CubeLut.parse(source.readAsStringSync());
    final blended = CubeLutBlender.blend(lut, intensity);
    File(args[2]).writeAsStringSync(blended.toCubeText());
    stdout.writeln('Wrote ${args[2]} at ${(intensity * 100).round()}%');
  } on FormatException catch (error) {
    stderr.writeln('Invalid LUT: ${error.message}');
    exitCode = 65;
  }
}
