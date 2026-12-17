import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/features/transition/desktop_crossfade_screen.dart';
import 'package:loopdrift/playback/queue/queue_builder.dart';
import 'package:loopdrift/playback/session/playback_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('desktop queue crossfades between two clips', (tester) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_crossfade_it_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    for (final name in ['first.mp4', 'second.mp4']) {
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
        p.join(root.path, name),
      ]);
      expect(generated.exitCode, 0, reason: generated.stderr.toString());
    }

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final clips = [
      PlaybackClip(
        key: 'first',
        locator: p.join(root.path, 'first.mp4'),
        name: 'first.mp4',
        relativePath: 'first.mp4',
      ),
      PlaybackClip(
        key: 'second',
        locator: p.join(root.path, 'second.mp4'),
        name: 'second.mp4',
        relativePath: 'second.mp4',
      ),
    ];

    MediaKit.ensureInitialized();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: MaterialApp(
          home: DesktopCrossfadeScreen(
            clips: clips,
            mode: QueueMode.sequential,
            fadeDuration: const Duration(seconds: 1),
          ),
        ),
      ),
    );
    await tester.pump();

    double deckOpacity(int index) {
      final video = find.byType(Video).at(index);
      final opacity = find.ancestor(of: video, matching: find.byType(Opacity));
      return tester.widget<Opacity>(opacity.first).opacity;
    }

    expect(find.byType(Video), findsNWidgets(2));
    var sawBlend = false;
    final blendDeadline = DateTime.now().add(const Duration(seconds: 6));
    while (DateTime.now().isBefore(blendDeadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();
      final a = deckOpacity(0);
      final b = deckOpacity(1);
      if (a > 0.2 && a < 0.8 && b > 0.2 && b < 0.8) {
        sawBlend = true;
        break;
      }
    }
    expect(sawBlend, isTrue, reason: 'Expected visible dual-deck blending.');

    if (find.byTooltip('Pause').evaluate().isEmpty) {
      final size = tester.getSize(find.byType(Scaffold));
      await tester.tapAt(Offset(size.width / 2, size.height / 2));
      await tester.pump();
    }
    await tester.tap(find.byTooltip('Pause'));
    final pauseDeadline = DateTime.now().add(const Duration(seconds: 2));
    while (DateTime.now().isBefore(pauseDeadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
      if (find.byTooltip('Play').evaluate().isNotEmpty) break;
    }
    expect(find.byTooltip('Play'), findsOneWidget);
    final pausedA = deckOpacity(0);
    final pausedB = deckOpacity(1);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await tester.pump();
    expect((deckOpacity(0) - pausedA).abs(), lessThan(0.02));
    expect((deckOpacity(1) - pausedB).abs(), lessThan(0.02));
    expect(find.text('second.mp4'), findsNothing);

    await tester.tap(find.byTooltip('Play'));
    var sawSecondTitle = false;
    final finishDeadline = DateTime.now().add(const Duration(seconds: 6));
    while (DateTime.now().isBefore(finishDeadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();
      if (find.text('second.mp4').evaluate().isNotEmpty) {
        sawSecondTitle = true;
        if (deckOpacity(0) < 0.05 && deckOpacity(1) > 0.95) break;
      }
    }
    expect(
      sawSecondTitle,
      isTrue,
      reason: 'Expected the queue to advance to the second clip.',
    );
    expect(deckOpacity(0), lessThan(0.05));
    expect(deckOpacity(1), greaterThan(0.95));
  });
}
