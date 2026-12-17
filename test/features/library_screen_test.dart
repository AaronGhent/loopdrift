import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/features/library/library_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late LoopdriftDatabase database;
  late LibraryRepository repository;

  setUp(() async {
    database = LoopdriftDatabase.memory();
    repository = LibraryRepository(database);
    final sourceId = await repository.addSource(kind: 'folder', name: 'Test');
    await repository.upsertClips(
      sourceId: sourceId,
      clips: const [
        ClipDraft(
          key: 'clip',
          relPath: 'clip.mp4',
          parentPath: '',
          name: 'clip.mp4',
          locator: '/tmp/clip.mp4',
        ),
      ],
      scanToken: 1,
    );
  });

  tearDown(() => database.close());

  testWidgets('shows clips and cycles the crossfade duration', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test'), findsOneWidget);
    expect(find.text('Folders'), findsOneWidget);
    expect(find.text('Crossfade 3.0s'), findsOneWidget);
    expect(find.text('Repeat 1'), findsOneWidget);

    await tester.tap(find.text('Crossfade 3.0s'));
    await tester.pumpAndSettle();
    expect(find.text('Crossfade 4.0s'), findsOneWidget);

    await tester.tap(find.text('Repeat 1'));
    await tester.pumpAndSettle();
    expect(find.text('Repeat 2'), findsOneWidget);

    await tester.tap(find.text('Folders'));
    await tester.pumpAndSettle();

    expect(find.text('clip.mp4'), findsWidgets);
    expect(find.text('Play folder'), findsOneWidget);
  });

  testWidgets('removes a source after confirmation', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove source'));
    await tester.pumpAndSettle();
    expect(find.text('Remove source?'), findsOneWidget);

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('No sources yet.'), findsOneWidget);
    expect(await repository.sources(), isEmpty);
    expect(await repository.clipsForSource(1), isEmpty);
  });
}
