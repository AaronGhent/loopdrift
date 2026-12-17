import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/hdr/hdr_classifier.dart';

void main() {
  test('marks PQ as HDR', () {
    expect(
      HdrClassifier.isHdr(
        const VideoProbe(
          transfer: ColorTransfer.pq,
          primaries: ColorPrimaries.bt2020,
          bitDepth: 10,
        ),
      ),
      isTrue,
    );
  });

  test('marks HLG as HDR', () {
    expect(
      HdrClassifier.isHdr(
        const VideoProbe(
          transfer: ColorTransfer.hlg,
          primaries: ColorPrimaries.bt2020,
          bitDepth: 10,
        ),
      ),
      isTrue,
    );
  });

  test('does not mark BT.2020 SDR as HDR', () {
    expect(
      HdrClassifier.isHdr(
        const VideoProbe(
          transfer: ColorTransfer.sdr,
          primaries: ColorPrimaries.bt2020,
          bitDepth: 10,
        ),
      ),
      isFalse,
    );
  });

  test('does not mark 10-bit SDR as HDR', () {
    expect(
      HdrClassifier.isHdr(
        const VideoProbe(
          transfer: ColorTransfer.sdr,
          primaries: ColorPrimaries.bt709,
          bitDepth: 10,
        ),
      ),
      isFalse,
    );
  });

  test('a missing probe stays SDR', () {
    expect(HdrClassifier.isHdr(null), isFalse);
    expect(HdrClassifier.label(null), 'SDR');
  });

  test('labels HDR and SDR', () {
    expect(
      HdrClassifier.label(const VideoProbe(transfer: ColorTransfer.hlg)),
      'HDR',
    );
    expect(
      HdrClassifier.label(const VideoProbe(transfer: ColorTransfer.sdr)),
      'SDR',
    );
  });
}
