enum ColorTransfer { sdr, pq, hlg, other }

enum ColorPrimaries { bt709, bt2020, other }

class VideoProbe {
  const VideoProbe({
    this.transfer = ColorTransfer.other,
    this.primaries = ColorPrimaries.other,
    this.bitDepth,
    this.width = 0,
    this.height = 0,
    this.frameRate,
  });

  final ColorTransfer transfer;
  final ColorPrimaries primaries;
  final int? bitDepth;
  final int width;
  final int height;
  final double? frameRate;
}

class HdrClassifier {
  const HdrClassifier._();

  static bool isHdr(VideoProbe? probe) {
    if (probe == null) return false;
    return probe.transfer == ColorTransfer.pq ||
        probe.transfer == ColorTransfer.hlg;
  }

  static String label(VideoProbe? probe) {
    return isHdr(probe) ? 'HDR' : 'SDR';
  }
}
