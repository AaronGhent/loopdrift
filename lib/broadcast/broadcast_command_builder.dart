import '../luts/lut_filter_path.dart';
import 'broadcast_controller.dart';

class BroadcastCommandBuilder {
  const BroadcastCommandBuilder._();

  static List<String> ffmpegArgs({
    required String input,
    required String destinationUrl,
    BroadcastEncoderSettings settings = const BroadcastEncoderSettings(),
    String? lutPath,
    String videoEncoder = 'libx264',
  }) {
    final clamped = settings.clamped();
    final outputFormat = destinationUrl.startsWith('srt://') ? 'mpegts' : 'flv';
    final keyframeInterval = clamped.fps * clamped.keyframeIntervalSeconds;
    final filters = <String>[
      'scale=${clamped.width}:${clamped.height}:force_original_aspect_ratio=decrease',
      'pad=${clamped.width}:${clamped.height}:(ow-iw)/2:(oh-ih)/2',
      if (lutPath != null && lutPath.isNotEmpty)
        'lut3d=file=${lut3dFilterPath(lutPath)}',
      'format=yuv420p',
    ];

    return [
      'ffmpeg',
      '-hide_banner',
      '-loglevel',
      'error',
      '-progress',
      'pipe:1',
      '-nostats',
      '-re',
      '-i',
      input,
      '-vf',
      filters.join(','),
      '-c:v',
      videoEncoder,
      if (videoEncoder == 'libx264') '-preset',
      if (videoEncoder == 'libx264') 'veryfast',
      if (videoEncoder == 'libx264') '-profile:v',
      if (videoEncoder == 'libx264') 'high',
      '-b:v',
      '${clamped.bitrateKbps}k',
      '-maxrate',
      '${clamped.bitrateKbps}k',
      '-bufsize',
      '${clamped.bitrateKbps * 2}k',
      '-r',
      '${clamped.fps}',
      '-g',
      '$keyframeInterval',
      '-pix_fmt',
      'yuv420p',
      '-c:a',
      'aac',
      '-b:a',
      '160k',
      '-ar',
      '48000',
      '-ac',
      '2',
      '-f',
      outputFormat,
      destinationUrl,
    ];
  }
}
