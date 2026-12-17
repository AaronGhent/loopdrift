import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/features/broadcast/broadcast_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows broadcast controls, warning, and redacted preview', (
    tester,
  ) async {
    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(home: BroadcastScreen()),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Broadcast'), findsOneWidget);
    expect(find.textContaining('Software encode'), findsOneWidget);
    expect(
      find.text('Destination: rtmp://127.0.0.1:1935/live/***'),
      findsOneWidget,
    );
    expect(find.text('Program capture (desktop display)'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Start broadcast'), findsOneWidget);
  });
}
