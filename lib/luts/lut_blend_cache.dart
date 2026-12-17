import 'cube_lut.dart';
import 'cube_lut_blender.dart';

class LutBlendCache {
  final Map<String, CubeLut> _cache = {};

  int get length => _cache.length;

  CubeLut blend({
    required String hash,
    required CubeLut lut,
    required double intensity,
  }) {
    final key = '$hash:${intensity.toStringAsFixed(3)}';
    return _cache.putIfAbsent(key, () => CubeLutBlender.blend(lut, intensity));
  }

  void clear() => _cache.clear();
}
