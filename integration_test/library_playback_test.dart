import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/app/loopdrift_app.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/sources/scan/scan_coordinator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('scans a folder and starts playback', (tester) async {
    final ffmpeg = Process.runSync('ffmpeg', ['-version']);
    if (ffmpeg.exitCode != 0) {
      fail('ffmpeg is required for this integration test.');
    }

    final root = Directory.systemTemp.createTempSync('loopdrift_it_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    final video = File(p.join(root.path, 'test_video.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc=size=320x240:rate=30',
      '-t',
      '8',
      '-pix_fmt',
      'yuv420p',
      video.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());
    expect(video.existsSync(), isTrue);

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final repository = LibraryRepository(database);
    final sourceId = await repository.addSource(kind: 'folder', name: 'Test');
    final scan = await ScanCoordinator(
      repository: repository,
    ).scan(sourceId: sourceId, rootPath: root.path, scanToken: 1);
    expect(scan.videosFound, 1);

    MediaKit.ensureInitialized();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const LoopdriftApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Local and USB'));
    await tester.pumpAndSettle();

    expect(find.text('Test'), findsOneWidget);
    await tester.tap(find.text('Play all'));
    await tester.pumpAndSettle();

    expect(find.text('test_video.mp4'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(Video), findsOneWidget);

    await Future<void>.delayed(const Duration(seconds: 4));
    await tester.pump();

    if (find.byKey(const Key('position-text')).evaluate().isEmpty) {
      final size = tester.getSize(find.byType(Scaffold));
      await tester.tapAt(Offset(size.width / 2, size.height / 2));
      await tester.pump(const Duration(milliseconds: 500));
    }

    final position = tester
        .widget<Text>(find.byKey(const Key('position-text')))
        .data;
    expect(position, isNot('00:00'));
  });
}
