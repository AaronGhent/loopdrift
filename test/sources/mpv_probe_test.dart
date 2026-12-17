import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/hdr/hdr_classifier.dart';
import 'package:loopdrift/sources/probe/mpv_probe.dart';

void main() {
  test('parses HDR PQ BT.2020 10-bit mpv metadata', () {
    final result = MpvProbe.parseOutput(
      'LOOPDRIFT_META|640|360|pq|bt.2020|yuv420p10|30.000000|hevc\n',
    );
    expect(result, isNotNull);
    expect(result!.isHdr, isTrue);
    expect(result.transfer, ColorTransfer.pq);
    expect(result.primaries, ColorPrimaries.bt2020);
    expect(result.bitDepth, 10);
    expect(result.width, 640);
    expect(result.height, 360);
    expect(result.frameRate, 30);
    expect(result.codec, 'hevc');
  });

  test('parses SDR mpv metadata as not HDR', () {
    final result = MpvProbe.parseOutput(
      'LOOPDRIFT_META|1920|1080|bt.1886|bt.709|yuv420p|60.000000|h264\n',
    );
    expect(result, isNotNull);
    expect(result!.isHdr, isFalse);
    expect(result.transfer, ColorTransfer.sdr);
    expect(result.primaries, ColorPrimaries.bt709);
    expect(result.bitDepth, 8);
  });

  test('parses HLG and returns null for missing metadata', () {
    final hlg = MpvProbe.parseOutput(
      'LOOPDRIFT_META|1280|720|hlg|bt.2020|yuv420p10|50.000000|hevc\n',
    );
    expect(hlg?.transfer, ColorTransfer.hlg);
    expect(hlg?.isHdr, isTrue);
    expect(MpvProbe.parseOutput('no metadata'), isNull);
    expect(MpvProbe.parseOutput('LOOPDRIFT_META|0|0|pq|bt.2020'), isNull);
  });
}
