import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/broadcast/broadcast_controller.dart';
import 'package:loopdrift/broadcast/broadcast_service.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/features/transition/crossfade_screen.dart';
import 'package:loopdrift/playback/session/playback_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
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

Future<Map<String, int>> _geometry(String windowId) async {
  final result = Process.runSync('xdotool', [
    'getwindowgeometry',
    '--shell',
    windowId,
  ]);
  final values = <String, int>{};
  for (final line in (result.stdout as String).split('\n')) {
    final parts = line.split('=');
    if (parts.length == 2) {
      values[parts[0]] = int.tryParse(parts[1].trim()) ?? 0;
    }
  }
  return values;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('desktop program capture spike streams the window to MediaMTX', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_capture_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    Future<String> makeClip(String name, String color) async {
      final path = p.join(root.path, name);
      final generated = Process.runSync('ffmpeg', [
        '-y',
        '-f',
        'lavfi',
        '-i',
        'color=c=$color:size=640x360:rate=30',
        '-t',
        '20',
        '-c:v',
        'libx264',
        '-preset',
        'ultrafast',
        '-pix_fmt',
        'yuv420p',
        path,
      ]);
      expect(generated.exitCode, 0, reason: generated.stderr.toString());
      return path;
    }

    final red = await makeClip('red.mp4', '0xFF0000');
    final blue = await makeClip('blue.mp4', '0x0000FF');
    MediaKit.ensureInitialized();
    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: MaterialApp(
          home: CrossfadeScreen(
            clips: [
              PlaybackClip(
                key: 'red',
                locator: red,
                name: 'red.mp4',
                relativePath: 'red.mp4',
              ),
              PlaybackClip(
                key: 'blue',
                locator: blue,
                name: 'blue.mp4',
                relativePath: 'blue.mp4',
              ),
            ],
            fadeDuration: const Duration(seconds: 15),
          ),
        ),
      ),
    );
    await tester.pump();
    await Future<void>.delayed(const Duration(seconds: 3));
    await tester.pump();

    final search = Process.runSync('xdotool', [
      'search',
      '--onlyvisible',
      '--name',
      'loopdrift',
    ]);
    final ids = (search.stdout as String)
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    expect(ids, isNotEmpty);
    final windowId = ids.last.trim();
    final geometry = await _geometry(windowId);
    final x = geometry['X'] ?? 0;
    final y = geometry['Y'] ?? 0;
    final width = (geometry['WIDTH'] ?? 0) & ~1;
    final height = (geometry['HEIGHT'] ?? 0) & ~1;
    expect(width, greaterThan(0));
    expect(height, greaterThan(0));

    final service = BroadcastService();
    addTearDown(service.dispose);
    final watch = Stopwatch()..start();
    await service.startProgram(
      destinationUrl: 'rtmp://127.0.0.1:1935/live/program',
      display: Platform.environment['DISPLAY'] ?? ':0.0',
      offsetX: x,
      offsetY: y,
      settings: BroadcastEncoderSettings(
        width: width,
        height: height,
        fps: 30,
        bitrateKbps: 2000,
      ),
    );
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      if (service.current.state == BroadcastState.live &&
          service.current.bitrateKbps > 0) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(service.current.state, BroadcastState.live);
    final probeDeadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(probeDeadline)) {
      if (await _probe('rtsp://127.0.0.1:8554/live/program')) break;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    watch.stop();
    // ignore: avoid_print
    print(
      'Program capture live latency ms: ${watch.elapsedMilliseconds} '
      'drops=${service.current.droppedFrames} fps=${service.current.fps}',
    );

    final frame = File(p.join(root.path, 'frame.png'));
    final grab = Process.runSync('ffmpeg', [
      '-y',
      '-loglevel',
      'error',
      '-i',
      'rtsp://127.0.0.1:8554/live/program',
      '-frames:v',
      '1',
      frame.path,
    ]);
    expect(grab.exitCode, 0, reason: grab.stderr.toString());
    final pixel = Process.runSync('python3', [
      '-c',
      'from PIL import Image;'
          'im=Image.open("${frame.path}").convert("RGB");'
          'w,h=im.size;'
          'p=im.getpixel((w//2, h//2));'
          'print(",".join(str(c) for c in p))',
    ]);
    final rgb = (pixel.stdout as String)
        .trim()
        .split(',')
        .map(int.parse)
        .toList();
    // ignore: avoid_print
    print('Program capture center pixel: $rgb');
    expect(rgb[0] + rgb[1] + rgb[2], greaterThan(30));

    await service.stop();
    expect(service.current.state, BroadcastState.stopped);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
