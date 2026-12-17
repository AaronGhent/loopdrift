import 'dart:io';

import 'package:media_kit/media_kit.dart';

import 'lut_filter_path.dart';

class LutController {
  LutController({required this.player});

  final Player player;
  String? _appliedPath;

  Future<void> applyFile(File? cubeFile) async {
    final platform = player.platform;
    if (platform is! NativePlayer) return;
    if (cubeFile == null) {
      if (_appliedPath == null) return;
      await platform.setProperty('vf', '');
      _appliedPath = null;
      return;
    }
    if (_appliedPath == cubeFile.path) return;
    await platform.setProperty(
      'vf',
      'lavfi=[lut3d=file=${lut3dFilterPath(cubeFile.path)}]',
    );
    _appliedPath = cubeFile.path;
  }
}
