import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/broadcast/broadcast_command_builder.dart';
import 'package:loopdrift/broadcast/broadcast_controller.dart';

void main() {
  test('builds RTMP H.264 and AAC arguments', () {
    final args = BroadcastCommandBuilder.ffmpegArgs(
      input: '/media/clip.mp4',
      destinationUrl: 'rtmp://example.com/app/key',
    );

    expect(args, containsAllInOrder(['-i', '/media/clip.mp4']));
    expect(args, containsAllInOrder(['-c:v', 'libx264']));
    expect(args, containsAllInOrder(['-b:v', '6000k']));
    expect(args, containsAllInOrder(['-g', '120']));
    expect(args, containsAllInOrder(['-c:a', 'aac']));
    expect(args, containsAllInOrder(['-ar', '48000']));
    expect(args, containsAllInOrder(['-f', 'flv']));
    expect(args.last, 'rtmp://example.com/app/key');
  });

  test('uses MPEG-TS for SRT destinations', () {
    final args = BroadcastCommandBuilder.ffmpegArgs(
      input: '/media/clip.mp4',
      destinationUrl: 'srt://example.com:9000',
    );

    expect(args, containsAllInOrder(['-f', 'mpegts']));
  });

  test('uses clamped encoder settings', () {
    final args = BroadcastCommandBuilder.ffmpegArgs(
      input: '/media/clip.mp4',
      destinationUrl: 'rtmp://example.com/app',
      settings: const BroadcastEncoderSettings(
        fps: 120,
        bitrateKbps: 99999,
        keyframeIntervalSeconds: 20,
      ),
    );

    expect(args, containsAllInOrder(['-b:v', '20000k']));
    expect(args, containsAllInOrder(['-r', '60']));
    expect(args, containsAllInOrder(['-g', '600']));
  });
}
