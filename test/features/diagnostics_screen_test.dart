import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/database_provider.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/features/diagnostics/diagnostics_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late LoopdriftDatabase database;
  late LibraryRepository repository;
  const secretChannel = MethodChannel('nz.aghent.loopdrift/secret_store');
  final secrets = <String, String>{};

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
    secrets.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secretChannel, (call) async {
          final args = call.arguments as Map<Object?, Object?>;
          final key = args['key'] as String;
          if (call.method == 'write') {
            secrets[key] = args['value'] as String;
            return null;
          }
          if (call.method == 'read') return secrets[key];
          if (call.method == 'delete') {
            secrets.remove(key);
            return null;
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secretChannel, null);
    await database.close();
  });

  testWidgets('shows counts and exercises the secret store', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const MaterialApp(home: DiagnosticsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('sources: 1'), findsOneWidget);
    expect(find.textContaining('clips: 1'), findsOneWidget);

    await tester.ensureVisible(find.text('Test secret store'));
    await tester.tap(find.text('Test secret store'));
    await tester.pumpAndSettle();

    expect(find.text('Secret store ok.'), findsOneWidget);
  });
}
