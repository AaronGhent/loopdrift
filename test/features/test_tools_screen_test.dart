import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/features/dev/test_tools_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('lists tools and invokes the selected tool', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TestToolsScreen(
          tools: [
            TestTool(
              title: 'One',
              subtitle: 'First tool',
              icon: Icons.play_arrow,
              onTap: () => tapped = true,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Test tools'), findsOneWidget);
    expect(find.text('One'), findsOneWidget);
    expect(find.text('First tool'), findsOneWidget);

    await tester.tap(find.text('One'));
    expect(tapped, isTrue);
  });
}
