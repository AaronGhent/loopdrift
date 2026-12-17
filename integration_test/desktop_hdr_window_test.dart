import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/playback/backend/mpv_window_backend.dart';
import 'package:loopdrift/playback/session/playback_session.dart';
import 'package:loopdrift/sources/probe/mpv_probe.dart';
import 'package:path/path.dart' as p;

class _MemoryStore implements PlaybackPositionStore {
  int? positionMs;
  int? durationMs;

  @override
  Future<SavedPosition?> positionFor(String clipKey) async {
    if (positionMs == null) return null;
    return SavedPosition(
      positionMs: positionMs!,
      durationMs: durationMs ?? 0,
    );
  }

  @override
  Future<void> savePosition({
    required String clipKey,
    required int positionMs,
    required int durationMs,
  }) async {
    this.positionMs = positionMs;
    this.durationMs = durationMs;
  }

  @override
  Future<void> saveQueueSnapshot({
    required List<String> clipKeys,
    required int currentIndex,
    required dynamic mode,
    required int repeatCount,
  }) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('opens an HDR clip in mpv and returns at the same position', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_mpv_window_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final video = File(p.join(root.path, 'hdr.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc2=size=320x180:rate=30',
      '-t',
      '6',
      '-vf',
      'format=yuv420p10le,setparams=color_primaries=bt2020:'
          'color_trc=smpte2084:colorspace=bt2020nc',
      '-c:v',
      'libx265',
      '-profile:v',
      'main10',
      '-pix_fmt',
      'yuv420p10le',
      '-x265-params',
      'level-idc=3.1:colorprim=bt2020:transfer=smpte2084:'
          'colormatrix=bt2020nc:log-level=error',
      '-an',
      video.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    final probe = await const MpvProbe().probe(video.path);
    expect(probe, isNotNull);
    expect(probe!.isHdr, isTrue);

    final store = _MemoryStore();
    final backend = MpvWindowBackend();
    final clip = PlaybackClip(
      key: 'hdr',
      locator: video.path,
      name: 'hdr.mp4',
      relativePath: 'hdr.mp4',
      isHdr: true,
    );
    final resultFuture = backend.openWindow(
      clip: clip,
      startPositionMs: 0,
      store: store,
    );
    await tester.pump(const Duration(seconds: 2));
    await Future<void>.delayed(const Duration(seconds: 2));
    await backend.closeWindow();
    final result = await resultFuture;

    expect(result.exitCode, 0);
    expect(result.positionMs, greaterThan(500));
    expect(store.positionMs, result.positionMs);
    expect(store.durationMs, greaterThanOrEqualTo(5000));
  });
}
