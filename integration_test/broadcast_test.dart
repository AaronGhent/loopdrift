import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/broadcast/broadcast_controller.dart';
import 'package:loopdrift/broadcast/broadcast_service.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/luts/lut_service.dart';
import 'package:path/path.dart' as p;

Future<bool> _probe(String url) async {
  final process = await Process.start('ffprobe', [
    '-v',
    'error',
    '-show_entries',
    'stream=codec_name',
    '-of',
    'default=nw=1',
    url,
  ]);
  unawaited(process.stderr.drain<void>());
  final output = process.stdout.transform(utf8.decoder).join();
  try {
    final code = await process.exitCode.timeout(const Duration(seconds: 10));
    final text = await output;
    return code == 0 && text.contains('h264');
  } on TimeoutException {
    process.kill();
    return false;
  }
}

Future<void> _waitLive(BroadcastService service) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    if (service.current.state == BroadcastState.live &&
        service.current.bitrateKbps > 0) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw StateError('broadcast did not go live: ${service.current.state}');
}

Future<void> _waitProbe(String url) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    if (await _probe(url)) return;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  throw StateError('MediaMTX output never became probeable at $url');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('publishes RTMP and SRT with a LUT to MediaMTX', (tester) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_broadcast_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final clip = File(p.join(root.path, 'clip.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc2=size=320x180:rate=30',
      '-f',
      'lavfi',
      '-i',
      'sine=frequency=440:sample_rate=48000',
      '-t',
      '8',
      '-c:v',
      'libx264',
      '-preset',
      'ultrafast',
      '-pix_fmt',
      'yuv420p',
      '-c:a',
      'aac',
      '-shortest',
      clip.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final lutService = LutService(
      repository: LibraryRepository(database),
      storageDir: Directory(p.join(root.path, 'luts')),
    );
    final teal = (await lutService.available()).firstWhere(
      (option) => option.id == 'teal_and_orange',
    );
    final lut = await lutService.blendedFile(teal, 0.6);

    const settings = BroadcastEncoderSettings(
      width: 640,
      height: 360,
      fps: 30,
      bitrateKbps: 1000,
    );

    final rtmp = BroadcastService();
    addTearDown(rtmp.dispose);
    final rtmpWatch = Stopwatch()..start();
    await rtmp.start(
      inputPath: clip.path,
      destinationUrl: 'rtmp://127.0.0.1:1935/live/test',
      settings: settings,
      lutPath: lut.path,
    );
    await _waitLive(rtmp);
    await _waitProbe('rtsp://127.0.0.1:8554/live/test');
    rtmpWatch.stop();
    // ignore: avoid_print
    print(
      'RTMP live latency ms: ${rtmpWatch.elapsedMilliseconds} '
      'drops=${rtmp.current.droppedFrames} fps=${rtmp.current.fps} '
      'bitrate=${rtmp.current.bitrateKbps}',
    );
    await rtmp.stop();
    expect(rtmp.current.state, BroadcastState.stopped);

    final srt = BroadcastService();
    addTearDown(srt.dispose);
    final srtWatch = Stopwatch()..start();
    await srt.start(
      inputPath: clip.path,
      destinationUrl: 'srt://127.0.0.1:8890?streamid=publish:srt',
      settings: settings,
      lutPath: lut.path,
    );
    await _waitLive(srt);
    await _waitProbe('rtsp://127.0.0.1:8554/srt');
    srtWatch.stop();
    // ignore: avoid_print
    print(
      'SRT live latency ms: ${srtWatch.elapsedMilliseconds} '
      'drops=${srt.current.droppedFrames} fps=${srt.current.fps} '
      'bitrate=${srt.current.bitrateKbps}',
    );
    await srt.stop();
    expect(srt.current.state, BroadcastState.stopped);
  });
}
