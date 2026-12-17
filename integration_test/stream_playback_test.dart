import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/app/loopdrift_app.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('plays a local HLS stream', (tester) async {
    final root = Directory.systemTemp.createTempSync('loopdrift_stream_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    final video = File(p.join(root.path, 'stream.mp4'));
    final generated = Process.runSync('ffmpeg', [
      '-y',
      '-f',
      'lavfi',
      '-i',
      'testsrc2=size=640x360:rate=30',
      '-t',
      '10',
      '-pix_fmt',
      'yuv420p',
      video.path,
    ]);
    expect(generated.exitCode, 0, reason: generated.stderr.toString());

    final hls = Process.runSync('ffmpeg', [
      '-y',
      '-i',
      video.path,
      '-c',
      'copy',
      '-f',
      'hls',
      '-hls_time',
      '1',
      '-hls_list_size',
      '0',
      p.join(root.path, 'playlist.m3u8'),
    ]);
    expect(hls.exitCode, 0, reason: hls.stderr.toString());

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final relative = request.uri.path == '/'
          ? 'playlist.m3u8'
          : request.uri.path.substring(1);
      final file = File(p.join(root.path, relative));
      if (!await file.exists()) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final contentType = switch (p.extension(file.path)) {
        '.m3u8' => 'application/vnd.apple.mpegurl',
        '.ts' => 'video/mp2t',
        '.mp4' => 'video/mp4',
        _ => 'application/octet-stream',
      };
      request.response.headers.contentType = ContentType.parse(contentType);
      await request.response.addStream(file.openRead());
      await request.response.close();
    });

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);

    MediaKit.ensureInitialized();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const LoopdriftApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Streams'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Stream URL'), findsOneWidget);
    final url = 'http://127.0.0.1:${server.port}/playlist.m3u8';
    await tester.enterText(find.byType(TextField).first, url);
    await tester.tap(find.text('Play stream'));
    await tester.pump();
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
