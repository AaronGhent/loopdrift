import 'dart:io';

import 'broadcast_controller.dart';

class ProgramCaptureCommandBuilder {
  const ProgramCaptureCommandBuilder._();

  static List<String> ffmpegArgs({
    required String destinationUrl,
    required String display,
    BroadcastEncoderSettings settings = const BroadcastEncoderSettings(),
    int offsetX = 0,
    int offsetY = 0,
    String? platform,
    String videoEncoder = 'libx264',
  }) {
    final clamped = settings.clamped();
    final os = platform ?? Platform.operatingSystem;
    final outputFormat = destinationUrl.startsWith('srt://') ? 'mpegts' : 'flv';
    final keyframeInterval = clamped.fps * clamped.keyframeIntervalSeconds;
    final input = <String>[];
    switch (os) {
      case 'windows':
        input.addAll([
          '-f',
          'gdigrab',
          '-framerate',
          '${clamped.fps}',
          '-video_size',
          '${clamped.width}x${clamped.height}',
          '-i',
          'desktop',
        ]);
      case 'macos':
        input.addAll([
          '-f',
          'avfoundation',
          '-framerate',
          '${clamped.fps}',
          '-capture_cursor',
          '0',
          '-i',
          '1:none',
        ]);
      default:
        final source = offsetX == 0 && offsetY == 0
            ? display
            : '$display+$offsetX,$offsetY';
        input.addAll([
          '-f',
          'x11grab',
          '-framerate',
          '${clamped.fps}',
          '-video_size',
          '${clamped.width}x${clamped.height}',
          '-i',
          source,
        ]);
    }
    return [
      'ffmpeg',
      '-hide_banner',
      '-loglevel',
      'error',
      '-progress',
      'pipe:1',
      '-nostats',
      ...input,
      '-f',
      'lavfi',
      '-i',
      'anullsrc=channel_layout=stereo:sample_rate=48000',
      '-c:v',
      videoEncoder,
      if (videoEncoder == 'libx264') '-preset',
      if (videoEncoder == 'libx264') 'veryfast',
      if (videoEncoder == 'libx264') '-profile:v',
      if (videoEncoder == 'libx264') 'high',
      '-pix_fmt',
      'yuv420p',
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
