import 'dart:io';

import 'package:flutter/services.dart';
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
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('kiosk hides chrome, shows it on interaction, and exits', (
    tester,
  ) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_kiosk_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    final video = File(p.join(root.path, 'kiosk.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc=size=320x240:rate=30',
      '-t',
      '3',
      '-pix_fmt',
      'yuv420p',
      video.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final repository = LibraryRepository(database);
    final sourceId = await repository.addSource(kind: 'folder', name: 'Kiosk');
    await ScanCoordinator(
      repository: repository,
    ).scan(sourceId: sourceId, rootPath: root.path, scanToken: 1);

    MediaKit.ensureInitialized();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const LoopdriftApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Loopdrift'), findsOneWidget);
    await tester.tap(find.text('Local and USB'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kiosk test'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await Future<void>.delayed(const Duration(seconds: 4));
    await tester.pump();

    expect(find.byIcon(Icons.skip_next), findsNothing);

    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byIcon(Icons.skip_next), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Test tools'), findsOneWidget);
    expect(find.byIcon(Icons.skip_next), findsNothing);
  });
}
