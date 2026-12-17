import '../session/playback_session.dart';

enum PlaybackEngine {
  hdrSurface,
  desktopHdrWindow,
  desktopCrossfade,
  nativeCrossfade,
  nativeSingle,
  mediaKit,
}

PlaybackEngine selectPlaybackEngine({
  required bool isAndroid,
  bool isDesktop = false,
  required bool native,
  required bool kiosk,
  required List<PlaybackClip> clips,
  int initialIndex = 0,
  bool crossfade = false,
  int repeatCount = 1,
}) {
  if (!isAndroid) {
    if (isDesktop &&
        native &&
        !kiosk &&
        initialIndex >= 0 &&
        initialIndex < clips.length &&
        clips[initialIndex].isHdr) {
      return PlaybackEngine.desktopHdrWindow;
    }
    if (isDesktop &&
        native &&
        crossfade &&
        clips.length >= 2 &&
        clips.every((clip) => !clip.isHdr && !clip.isLive)) {
      return PlaybackEngine.desktopCrossfade;
    }
    return PlaybackEngine.mediaKit;
  }
  if (!native) return PlaybackEngine.mediaKit;
  if (clips.any((clip) => clip.isHdr)) return PlaybackEngine.hdrSurface;
  if (clips.length >= 2) return PlaybackEngine.nativeCrossfade;
  if (clips.length == 1 && !kiosk && repeatCount == 1) {
    return PlaybackEngine.nativeSingle;
  }
  return PlaybackEngine.mediaKit;
}
