import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/hdr/hdr_classifier.dart';
import 'package:loopdrift/sources/probe/video_probe.dart';

void main() {
  test('maps PQ to HDR', () {
    final result = VideoProbeResult.fromMap({
      'isHdr': true,
      'transfer': 'pq',
      'primaries': 'bt2020',
      'bitDepth': 10,
      'width': 3840,
      'height': 2160,
      'frameRate': 60.0,
      'codec': 'video/hevc',
    });

    expect(result.isHdr, isTrue);
    expect(result.transfer, ColorTransfer.pq);
    expect(result.primaries, ColorPrimaries.bt2020);
    expect(result.bitDepth, 10);
    expect(result.frameRate, 60.0);
    expect(result.codec, 'video/hevc');
  });

  test('maps HLG to HDR', () {
    final result = VideoProbeResult.fromMap({
      'transfer': 'hlg',
      'primaries': 'bt2020',
      'width': 1920,
      'height': 1080,
    });

    expect(result.isHdr, isTrue);
    expect(result.transfer, ColorTransfer.hlg);
  });

  test('BT.2020 with SDR transfer is not HDR', () {
    final result = VideoProbeResult.fromMap({
      'isHdr': false,
      'transfer': 'sdr',
      'primaries': 'bt2020',
      'bitDepth': 10,
      'width': 1920,
      'height': 1080,
    });

    expect(result.isHdr, isFalse);
    expect(result.primaries, ColorPrimaries.bt2020);
  });

  test('missing color metadata stays SDR', () {
    final result = VideoProbeResult.fromMap({'width': 1280, 'height': 720});

    expect(result.isHdr, isFalse);
    expect(result.transfer, ColorTransfer.other);
    expect(result.primaries, ColorPrimaries.other);
  });
}
