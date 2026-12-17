import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/backend/engine_selector.dart';
import 'package:loopdrift/playback/backend/mpv_window_backend.dart';
import 'package:loopdrift/playback/session/playback_session.dart';

class _FakeDesktopBackend implements DesktopHdrWindowBackend {
  int calls = 0;
  PlaybackClip? lastClip;
  int? lastStartMs;
  PlaybackPositionStore? lastStore;

  @override
  Future<MpvWindowResult> openWindow({
    required PlaybackClip clip,
    required int startPositionMs,
    PlaybackPositionStore? store,
  }) async {
    calls++;
    lastClip = clip;
    lastStartMs = startPositionMs;
    lastStore = store;
    return const MpvWindowResult(
      positionMs: 4200,
      durationMs: 60000,
      exitCode: 0,
    );
  }
}

void main() {
  const hdr = PlaybackClip(
    key: 'hdr',
    locator: '/media/hdr.mp4',
    name: 'hdr.mp4',
    relativePath: 'hdr.mp4',
    isHdr: true,
  );
  const sdr = PlaybackClip(
    key: 'sdr',
    locator: '/media/sdr.mp4',
    name: 'sdr.mp4',
    relativePath: 'sdr.mp4',
  );

  test('builds gpu-next args for unix and d3d11 for windows', () {
    final unix = MpvWindowOptions.args(
      locator: '/media/hdr.mp4',
      startPositionMs: 4200,
      ipcPath: '/tmp/mpv.sock',
      isWindows: false,
    );
    expect(unix, contains('--vo=gpu-next'));
    expect(unix, contains('--target-colorspace-hint=yes'));
    expect(unix, contains('--start=4.200'));
    expect(unix, contains('--input-ipc-server=/tmp/mpv.sock'));
    expect(unix, isNot(contains('--gpu-api=d3d11')));
    expect(unix.last, '/media/hdr.mp4');

    final windows = MpvWindowOptions.args(
      locator: '/media/hdr.mp4',
      startPositionMs: 0,
      ipcPath: r'\\.\pipe\loopdrift',
      isWindows: true,
    );
    expect(windows, contains('--gpu-api=d3d11'));
    expect(windows, contains('--start=0.000'));
  });

  test('opens the window only for HDR clips on desktop', () async {
    final backend = _FakeDesktopBackend();
    final router = DesktopHdrRouter(backend: backend, isDesktop: true);

    final sdrResult = await router.play(clip: sdr, startPositionMs: 1000);
    expect(sdrResult, isNull);
    expect(backend.calls, 0);

    final hdrResult = await router.play(clip: hdr, startPositionMs: 4200);
    expect(hdrResult?.positionMs, 4200);
    expect(backend.calls, 1);
    expect(backend.lastClip, hdr);
    expect(backend.lastStartMs, 4200);
    expect(router.sessionWindowActive, isFalse);
  });

  test('force SDR and non-desktop skip the window', () async {
    final backend = _FakeDesktopBackend();
    await DesktopHdrRouter(
      backend: backend,
      isDesktop: true,
      forceSdr: true,
    ).play(clip: hdr, startPositionMs: 0);
    await DesktopHdrRouter(
      backend: backend,
      isDesktop: false,
    ).play(clip: hdr, startPositionMs: 0);
    expect(backend.calls, 0);
  });

  test('mode switch selects the desktop window only for an HDR first clip', () {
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
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [sdr, hdr],
      ),
      PlaybackEngine.mediaKit,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: true,
        clips: [hdr],
      ),
      PlaybackEngine.mediaKit,
    );
    expect(
      selectPlaybackEngine(
        isAndroid: false,
        isDesktop: true,
        native: true,
        kiosk: false,
        clips: [hdr],
      ),
      PlaybackEngine.desktopHdrWindow,
    );
  });
}
