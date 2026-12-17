import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/luts/cube_lut.dart';
import 'package:loopdrift/luts/lut_service.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LoopdriftDatabase database;
  late LibraryRepository repository;
  late Directory storage;

  setUp(() async {
    database = LoopdriftDatabase.memory();
    repository = LibraryRepository(database);
    storage = Directory.systemTemp.createTempSync('loopdrift_lut_test_');
  });

  tearDown(() async {
    await database.close();
    if (storage.existsSync()) storage.deleteSync(recursive: true);
  });

  test('lists bundled LUTs and defaults to none', () async {
    final service = LutService(repository: repository, storageDir: storage);
    final options = await service.available();
    expect(options.length, 6);
    expect(options.every((option) => option.bundled), isTrue);
    expect(options.map((option) => option.id), contains('teal_and_orange'));

    final selection = await service.loadSelection();
    expect(selection.option, isNull);
    expect(selection.intensity, LutService.defaultIntensity);
  });

  test('persists selection and intensity', () async {
    final service = LutService(repository: repository, storageDir: storage);
    final options = await service.available();
    final teal = options.firstWhere((option) => option.id == 'teal_and_orange');
    await service.saveSelection(LutSelection(teal, 0.6));

    final loaded = await service.loadSelection();
    expect(loaded.option?.id, 'teal_and_orange');
    expect(loaded.intensity, 0.6);
  });

  test('writes a deterministic blended cube file', () async {
    final service = LutService(repository: repository, storageDir: storage);
    final options = await service.available();
    final teal = options.firstWhere((option) => option.id == 'teal_and_orange');

    final first = await service.blendedFile(teal, 0.6);
    final second = await service.blendedFile(teal, 0.6);

    expect(first.path, second.path);
    expect(first.existsSync(), isTrue);
    expect(first.path, contains('lut_teal_and_orange_0.600.cube'));
    final text = first.readAsStringSync();
    expect(text, contains('LUT_3D_SIZE'));
    final parsed = CubeLut.parse(text);
    expect(parsed.size, greaterThanOrEqualTo(2));
  });

  test('imports a cube file and deduplicates by hash', () async {
    final source = File(p.join(storage.path, 'custom.cube'));
    final cube = CubeLut.fromValues(
      size: 2,
      title: 'Custom',
      values: [
        for (var index = 0; index < 8; index++) ...[
          index / 8,
          1 - index / 8,
          0.5,
        ],
      ],
    );
    source.writeAsStringSync(cube.toCubeText());
    var pickerCalls = 0;
    final service = LutService(
      repository: repository,
      storageDir: storage,
      cubePicker: () async {
        pickerCalls++;
        return source.path;
      },
    );

    final imported = await service.importCube();
    expect(imported?.name, 'custom');
    expect(imported?.bundled, isFalse);
    expect(await repository.lutCount(), 1);

    final again = await service.importCube();
    expect(again?.id, imported?.id);
    expect(await repository.lutCount(), 1);
    expect(pickerCalls, 2);

    final options = await service.available();
    expect(options.any((option) => option.id == imported?.id), isTrue);
    final file = await service.blendedFile(imported!, 1);
    expect(file.existsSync(), isTrue);
  });

  test('rejects an invalid cube file without storing it', () async {
    final source = File(p.join(storage.path, 'bad.cube'));
    source.writeAsStringSync('LUT_3D_SIZE 2\n1 2\n');
    final service = LutService(
      repository: repository,
      storageDir: storage,
      cubePicker: () async => source.path,
    );

    await expectLater(service.importCube(), throwsFormatException);
    expect(await repository.lutCount(), 0);
  });
}
