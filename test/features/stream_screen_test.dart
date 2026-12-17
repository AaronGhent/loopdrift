import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/features/streams/stream_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> enterUrl(WidgetTester tester, String value) async {
    await tester.pumpWidget(const MaterialApp(home: StreamScreen()));
    await tester.enterText(find.byType(TextField).first, value);
    await tester.tap(find.text('Play stream'));
    await tester.pump();
  }

  testWidgets('rejects an unsupported scheme', (tester) async {
    await enterUrl(tester, 'ftp://example.com/video.mp4');
    expect(find.text('Use HTTP, HTTPS, or RTSP.'), findsOneWidget);
  });

  testWidgets('rejects credentials in the URL', (tester) async {
    await enterUrl(tester, 'https://user:secret@example.com/video.mp4');
    expect(find.text('Remove credentials from the URL.'), findsOneWidget);
  });

  testWidgets('rejects empty input', (tester) async {
    await enterUrl(tester, '   ');
    expect(find.text('Enter a URL.'), findsOneWidget);
  });
}
