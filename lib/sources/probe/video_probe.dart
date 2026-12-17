import 'dart:io';

import 'package:flutter/services.dart';

import '../../playback/hdr/hdr_classifier.dart';
import 'mpv_probe.dart';

class VideoProbeResult {
  const VideoProbeResult({
    required this.isHdr,
    required this.transfer,
    required this.primaries,
    required this.width,
    required this.height,
    this.bitDepth,
    this.frameRate,
    this.codec,
  });

  final bool isHdr;
  final ColorTransfer transfer;
  final ColorPrimaries primaries;
  final int width;
  final int height;
  final int? bitDepth;
  final double? frameRate;
  final String? codec;

  factory VideoProbeResult.fromMap(Map<Object?, Object?> map) {
    final transfer = switch (map['transfer']) {
      'pq' => ColorTransfer.pq,
      'hlg' => ColorTransfer.hlg,
      'sdr' => ColorTransfer.sdr,
      _ => ColorTransfer.other,
    };
    final primaries = switch (map['primaries']) {
      'bt709' => ColorPrimaries.bt709,
      'bt2020' => ColorPrimaries.bt2020,
      _ => ColorPrimaries.other,
    };
    return VideoProbeResult(
      isHdr:
          map['isHdr'] as bool? ??
          (transfer == ColorTransfer.pq || transfer == ColorTransfer.hlg),
      transfer: transfer,
      primaries: primaries,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      bitDepth: (map['bitDepth'] as num?)?.toInt(),
      frameRate: (map['frameRate'] as num?)?.toDouble(),
      codec: map['codec'] as String?,
    );
  }
}

class VideoProbeService {
  const VideoProbeService();

  static const MethodChannel _channel = MethodChannel(
    'nz.aghent.loopdrift/video_probe',
  );

  Future<VideoProbeResult?> probe(String uri) async {
    try {
      final map = await _channel.invokeMapMethod<Object?, Object?>('probe', {
        'uri': uri,
      });
      if (map == null) return null;
      return VideoProbeResult.fromMap(map);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      if (Platform.isLinux || Platform.isMacOS || Platform.isWindows) {
        return const MpvProbe().probe(uri);
      }
      return null;
    }
  }
}
