import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/backend/engine_selector.dart';
import 'package:loopdrift/playback/session/playback_session.dart';

void main() {
  const sdr = PlaybackClip(
    key: 'sdr',
    locator: '/media/sdr.mp4',
    name: 'sdr.mp4',
    relativePath: 'sdr.mp4',
  );
  const sdr2 = PlaybackClip(
    key: 'sdr2',
    locator: '/media/sdr2.mp4',
    name: 'sdr2.mp4',
    relativePath: 'sdr2.mp4',
  );
  const hdr = PlaybackClip(
    key: 'hdr',
    locator: '/media/hdr.mp4',
    name: 'hdr.mp4',
    relativePath: 'hdr.mp4',
    isHdr: true,
  );

  test('Android HDR clips use the SurfaceView backend', () {
    expect(
      selectPlaybackEngine(
        isAndroid: true,
        native: true,
        kiosk: false,
        clips: [hdr],
      ),
      PlaybackEngine.hdrSurface,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: true,
        native: true,
        kiosk: false,
        clips: [sdr, hdr],
      ),
      PlaybackEngine.hdrSurface,
    );
  });

  test('Android SDR queues keep the native TextureView engines', () {
    expect(
      selectPlaybackEngine(
        isAndroid: true,
        native: true,
        kiosk: false,
        clips: [sdr, sdr2],
      ),
      PlaybackEngine.nativeCrossfade,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: true,
        native: true,
        kiosk: false,
        clips: [sdr],
      ),
      PlaybackEngine.nativeSingle,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: true,
        native: true,
        kiosk: true,
        clips: [sdr],
      ),
      PlaybackEngine.mediaKit,
    );
  });

  test('desktop and non-native playback use media_kit', () {
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        native: true,
        kiosk: false,
        clips: [hdr, sdr],
      ),
      PlaybackEngine.mediaKit,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [hdr, sdr],
      ),
      PlaybackEngine.desktopHdrWindow,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: true,
        native: false,
        kiosk: false,
        clips: [sdr, sdr2],
      ),
      PlaybackEngine.mediaKit,
    );
  });

  test('desktop SDR queues use the crossfade screen when enabled', () {
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [sdr, sdr2],
        crossfade: true,
      ),
      PlaybackEngine.desktopCrossfade,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [sdr],
        crossfade: true,
      ),
      PlaybackEngine.mediaKit,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [sdr, hdr],
        crossfade: true,
      ),
      PlaybackEngine.mediaKit,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [sdr, sdr2],
        crossfade: false,
      ),
      PlaybackEngine.mediaKit,
    );
  });
}
