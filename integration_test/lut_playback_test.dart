import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/luts/lut_controller.dart';
import 'package:loopdrift/luts/lut_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

Future<List<int>> _centerPixel(Uint8List png, Directory dir, String name) async {
  final file = File(p.join(dir.path, name));
  await file.writeAsBytes(png);
  final result = Process.runSync('python3', [
    '-c',
    'from PIL import Image;'
        'im=Image.open("${file.path}").convert("RGB");'
        'w,h=im.size;'
        'print(",".join(str(c) for c in im.getpixel((w//2, h//2))))',
  ]);
  if (result.exitCode != 0) {
    throw StateError('pixel read failed: ${result.stderr}');
  }
  return (result.stdout as String).trim().split(',').map(int.parse).toList();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('applies Teal and Orange at 60 percent through media_kit', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_lut_it_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final video = File(p.join(root.path, 'blue.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'color=c=0x0000B0:size=640x360:rate=30',
      '-t',
      '8',
      '-pix_fmt',
      'yuv420p',
      video.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final repository = LibraryRepository(database);
    final storage = Directory(p.join(root.path, 'storage'));
    final service = LutService(repository: repository, storageDir: storage);
    final option = (await service.available()).firstWhere(
      (entry) => entry.id == 'teal_and_orange',
    );
    final blended = await service.blendedFile(option, 0.6);

    MediaKit.ensureInitialized();
    final player = Player();
    addTearDown(player.dispose);
    final videoController = VideoController(player);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Video(
            controller: videoController,
            controls: (state) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await player.open(Media(video.path));
    await Future<void>.delayed(const Duration(seconds: 2));
    await tester.pump();

    final rawShot = await player.platform!.screenshot(format: 'image/png');
    expect(rawShot, isNotNull);
    final raw = await _centerPixel(rawShot!, root, 'raw.png');
    expect(raw[0], lessThan(35));
    expect(raw[1], lessThan(35));
    expect(raw[2], inInclusiveRange(130, 200));

    final lutController = LutController(player: player);
    await lutController.applyFile(blended);
    await Future<void>.delayed(const Duration(seconds: 1));
    final gradedShot = await player.platform!.screenshot(format: 'image/png');
    expect(gradedShot, isNotNull);
    final graded = await _centerPixel(gradedShot!, root, 'graded.png');
    // ignore: avoid_print
    print('LUT raw=$raw graded=$graded');
    expect(graded[0], lessThan(35));
    expect(graded[1], lessThan(35));
    expect(graded[2], greaterThan(raw[2] + 20));

    await lutController.applyFile(null);
    await Future<void>.delayed(const Duration(seconds: 1));
    final clearedShot = await player.platform!.screenshot(format: 'image/png');
    expect(clearedShot, isNotNull);
    final cleared = await _centerPixel(clearedShot!, root, 'cleared.png');
    expect(cleared[2], lessThan(graded[2] - 15));
  });
}
