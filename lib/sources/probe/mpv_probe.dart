import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../playback/hdr/hdr_classifier.dart';
import 'video_probe.dart';

class MpvProbe {
  const MpvProbe({this.binary = 'mpv'});

  final String binary;

  static const String _playingMsg =
      'LOOPDRIFT_META|\${=video-params/w}|\${=video-params/h}|'
      '\${=video-params/gamma}|\${=video-params/primaries}|'
      '\${=video-params/pixelformat}|\${=container-fps}|'
      '\${=video-format}';

  static const String _durationMsg = 'LOOPDRIFT_DUR|\${=duration}';

  Future<int> probeDurationMs(String locator) async {
    try {
      final process = await Process.start(binary, [
        '--no-config',
        '--vo=null',
        '--ao=null',
        '--frames=1',
        '--term-playing-msg=$_durationMsg',
        locator,
      ]);
      final stdoutFuture = process.stdout
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 5), onTimeout: () => '');
      unawaited(process.stderr.drain<void>());
      final exitCode = await process.exitCode.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          process.kill();
          return -1;
        },
      );
      final output = await stdoutFuture;
      if (exitCode != 0) return 0;
      return parseDuration(output);
    } on ProcessException {
      return 0;
    } on TimeoutException {
      return 0;
    }
  }

  static int parseDuration(String output) {
    for (final line in const LineSplitter().convert(output)) {
      if (!line.startsWith('LOOPDRIFT_DUR|')) continue;
      final seconds = double.tryParse(
        line.substring('LOOPDRIFT_DUR|'.length).trim(),
      );
      if (seconds == null || seconds <= 0) return 0;
      return (seconds * 1000).round();
    }
    return 0;
  }

  Future<VideoProbeResult?> probe(String locator) async {
    if (locator.startsWith('http://') ||
        locator.startsWith('https://') ||
        locator.startsWith('rtsp://') ||
        locator.startsWith('content://')) {
      return null;
    }
    try {
      final process = await Process.start(binary, [
        '--no-config',
        '--vo=null',
        '--ao=null',
        '--frames=1',
        '--term-playing-msg=$_playingMsg',
        locator,
      ]);
      final stdoutFuture = process.stdout
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 5), onTimeout: () => '');
      final stderrFuture = process.stderr
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 5), onTimeout: () => '');
      final exitCode = await process.exitCode.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          process.kill();
          return -1;
        },
      );
      final output = await stdoutFuture;
      await stderrFuture;
      if (exitCode != 0) return null;
      return parseOutput(output);
    } on ProcessException {
      return null;
    } on TimeoutException {
      return null;
    }
  }

  static VideoProbeResult? parseOutput(String output) {
    for (final line in const LineSplitter().convert(output)) {
      if (!line.startsWith('LOOPDRIFT_META|')) continue;
      final parts = line.split('|');
      if (parts.length < 8) return null;
      final width = int.tryParse(parts[1]) ?? 0;
      final height = int.tryParse(parts[2]) ?? 0;
      if (width <= 0 || height <= 0) return null;
      final gamma = parts[3].toLowerCase();
      final primaries = parts[4].toLowerCase();
      final pixelFormat = parts[5].toLowerCase();
      final fps = double.tryParse(parts[6]);
      final codec = parts[7].trim();
      final transfer = switch (gamma) {
        'pq' => ColorTransfer.pq,
        'hlg' => ColorTransfer.hlg,
        'bt.1886' || 'srgb' || 'gamma22' => ColorTransfer.sdr,
        _ => ColorTransfer.other,
      };
      final colorPrimaries = switch (primaries) {
        'bt.2020' => ColorPrimaries.bt2020,
        'bt.709' => ColorPrimaries.bt709,
        _ => ColorPrimaries.other,
      };
      final bitDepth = switch (pixelFormat) {
        final value when value.contains('p10') => 10,
        final value when value.contains('p12') => 12,
        final value when value.contains('p16') => 16,
        _ => 8,
      };
      return VideoProbeResult(
        isHdr: HdrClassifier.isHdr(
          VideoProbe(
            transfer: transfer,
            primaries: colorPrimaries,
            bitDepth: bitDepth,
          ),
        ),
        transfer: transfer,
        primaries: colorPrimaries,
        width: width,
        height: height,
        bitDepth: bitDepth,
        frameRate: fps,
        codec: codec,
      );
    }
    return null;
  }
}
