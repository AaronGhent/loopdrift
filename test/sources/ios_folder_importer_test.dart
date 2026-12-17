import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/sources/ios/ios_folder_importer.dart';
import 'package:loopdrift/sources/ios/ios_folder_scanner.dart';
import 'package:loopdrift/sources/saf/saf_scanner.dart';

class _FakeIosSource implements IosFolderSource {
  _FakeIosSource({required this.folder, required this.files});

  final IosFolder? folder;
  final List<SafFile> files;
  final List<String> openedBookmarks = [];
  List<String>? videoExtensions;

  @override
  Future<IosFolder?> pickFolder() async => folder;

  @override
  Future<void> openBookmark(String bookmark) async {
    openedBookmarks.add(bookmark);
  }

  @override
  Future<List<SafFile>> listFolder(
    IosFolder folder, {
    required List<String> videoExtensions,
  }) async {
    this.videoExtensions = videoExtensions;
    return files;
  }
}

void main() {
  late LoopdriftDatabase database;
  late LibraryRepository repository;

  setUp(() {
    database = LoopdriftDatabase.memory();
    repository = LibraryRepository(database);
  });

  tearDown(() => database.close());

  test(
    'imports an iOS folder and persists the security-scoped bookmark',
    () async {
      final source = _FakeIosSource(
        folder: const IosFolder(name: 'Files', bookmark: 'Ym9va21hcms='),
        files: const [
          SafFile(
            uri: '/private/var/mobile/Files/clip.mp4',
            name: 'clip.mp4',
            relativePath: 'clip.mp4',
            parentPath: '',
            sizeBytes: 123,
            mtimeMs: 500,
          ),
          SafFile(
            uri: '/private/var/mobile/Files/Sub/other.mkv',
            name: 'other.mkv',
            relativePath: 'Sub/other.mkv',
            parentPath: 'Sub',
            sizeBytes: 456,
            mtimeMs: 600,
          ),
        ],
      );
      final importer = IosFolderImporter(
        repository: repository,
        source: source,
      );

      final count = await importer.importFolder();

      expect(count, 2);
      expect(source.videoExtensions, contains('mp4'));
      final row = await repository.sourceByKind('ios_folder');
      expect(row?.name, 'Files');
      expect(row?.status, 'ready');
      expect(row?.clipCount, 2);
      final config = jsonDecode(row!.configJson) as Map<String, dynamic>;
      expect(config['bookmark'], 'Ym9va21hcms=');
      expect(config.containsKey('password'), isFalse);
      final clips = await repository.clipsForSource(row.id);
      expect(clips.map((clip) => clip.key), [
        'ios:${row.id}/Sub/other.mkv',
        'ios:${row.id}/clip.mp4',
      ]);
      expect(
        clips.map((clip) => clip.locator),
        contains('/private/var/mobile/Files/clip.mp4'),
      );

      await importer.resumeBookmarks(
        await repository.sourcesByKind('ios_folder'),
      );
      expect(source.openedBookmarks, ['Ym9va21hcms=']);
    },
  );

  test('returns null when the folder picker is cancelled', () async {
    final source = _FakeIosSource(folder: null, files: const []);
    final importer = IosFolderImporter(repository: repository, source: source);

    expect(await importer.importFolder(), isNull);
    expect(await repository.sourceCount(), 0);
  });

  test('skips non-video names from the folder listing', () async {
    final source = _FakeIosSource(
      folder: const IosFolder(name: 'Files', bookmark: 'b'),
      files: const [
        SafFile(
          uri: '/Files/notes.txt',
          name: 'notes.txt',
          relativePath: 'notes.txt',
          parentPath: '',
          sizeBytes: 1,
          mtimeMs: 1,
        ),
        SafFile(
          uri: '/Files/movie.mp4',
          name: 'movie.mp4',
          relativePath: 'movie.mp4',
          parentPath: '',
          sizeBytes: 2,
          mtimeMs: 2,
        ),
      ],
    );
    final importer = IosFolderImporter(repository: repository, source: source);

    expect(await importer.importFolder(), 1);
  });
}
