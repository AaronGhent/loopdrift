import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/app/loopdrift_app.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/features/home/home_screen.dart';

void main() {
  testWidgets('home screen shows the three source tiles', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LoopdriftApp()));

    expect(find.text('Loopdrift'), findsOneWidget);
    expect(find.byType(SourceTile), findsNWidgets(3));
    expect(find.text('Local and USB'), findsOneWidget);
    expect(find.text('Network'), findsOneWidget);
    expect(find.text('Streams'), findsOneWidget);
  });

  testWidgets('tab moves focus between source tiles', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LoopdriftApp()));
    await tester.pumpAndSettle();

    final before = FocusManager.instance.primaryFocus;
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    expect(FocusManager.instance.primaryFocus, isNot(same(before)));
  });

  testWidgets('the Network tile opens the SMB form', (tester) async {
    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const LoopdriftApp(),
      ),
    );

    await tester.tap(find.text('Network'));
    await tester.pumpAndSettle();

    expect(find.text('SMB'), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Save and scan'), findsOneWidget);
  });
}
