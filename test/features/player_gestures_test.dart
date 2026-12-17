import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/features/player/player_gestures.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('single tap toggles and double tap seeks 10 seconds', (
    tester,
  ) async {
    var taps = 0;
    final seeks = <Duration>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 200,
              child: PlayerGestureArea(
                onTap: () => taps++,
                onDoubleTapSeek: seeks.add,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
    final topLeft = tester.getTopLeft(find.byType(PlayerGestureArea));

    await tester.tapAt(topLeft + const Offset(250, 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(taps, 1);
    expect(seeks, isEmpty);

    await tester.tapAt(topLeft + const Offset(250, 100));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(topLeft + const Offset(250, 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(taps, 1);
    expect(seeks, [const Duration(seconds: 10)]);

    await tester.tapAt(topLeft + const Offset(50, 100));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(topLeft + const Offset(50, 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(seeks, [const Duration(seconds: 10), const Duration(seconds: -10)]);
  });
}
