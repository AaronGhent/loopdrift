import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/library_repository.dart';
import 'cube_lut.dart';
import 'cube_lut_blender.dart';
import 'lut_catalog.dart';

class LutOption {
  const LutOption({
    required this.id,
    required this.name,
    required this.hash,
    required this.bundled,
    this.assetPath,
    this.filePath,
  });

  final String id;
  final String name;
  final String hash;
  final bool bundled;
  final String? assetPath;
  final String? filePath;

  bool get isImported => !bundled;
}

class LutSelection {
  const LutSelection(this.option, this.intensity);

  final LutOption? option;
  final double intensity;
}

class LutService {
  LutService({
    required this.repository,
    Directory? storageDir,
    Future<String?> Function()? cubePicker,
  }) : _storageOverride = storageDir,
       _cubePicker = cubePicker ?? _pickCubeFile;

  static const String selectionKey = 'lut_selected';
  static const String intensityKey = 'lut_intensity';
  static const double defaultIntensity = 0.6;

  final LibraryRepository repository;
  final Directory? _storageOverride;
  final Future<String?> Function() _cubePicker;
  final Map<String, File> _blendedFiles = {};

  Future<Directory> _storage() async {
    final override = _storageOverride;
    if (override != null) {
      await override.create(recursive: true);
      return override;
    }
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return directory;
  }

  Future<List<LutOption>> available() async {
    final options = <LutOption>[
      for (final lut in LutCatalog.bundled)
        LutOption(
          id: lut.id,
          name: lut.name,
          hash: lut.id,
          bundled: true,
          assetPath: lut.assetPath,
        ),
    ];
    final rows = await repository.luts();
    for (final row in rows) {
      if (row.bundled) continue;
      options.add(
        LutOption(
          id: 'imported:${row.hash}',
          name: row.name,
          hash: row.hash,
          bundled: false,
          filePath: row.path,
        ),
      );
    }
    return options;
  }

  Future<LutSelection> loadSelection() async {
    final options = await available();
    final selectedId = await repository.setting(selectionKey) ?? '';
    LutOption? option;
    for (final candidate in options) {
      if (candidate.id == selectedId) {
        option = candidate;
        break;
      }
    }
    final rawIntensity = await repository.setting(intensityKey);
    final parsedIntensity = rawIntensity == null
        ? defaultIntensity
        : double.tryParse(rawIntensity) ?? defaultIntensity;
    return LutSelection(option, parsedIntensity.clamp(0.0, 1.0));
  }

  Future<void> saveSelection(LutSelection selection) async {
    await repository.setSetting(selectionKey, selection.option?.id ?? '');
    await repository.setSetting(
      intensityKey,
      selection.intensity.clamp(0.0, 1.0).toStringAsFixed(3),
    );
  }

  Future<String> sourceText(LutOption option) async {
    final assetPath = option.assetPath;
    if (assetPath != null) {
      return rootBundle.loadString(assetPath);
    }
    final filePath = option.filePath;
    if (filePath == null) {
      throw const FormatException('LUT has no source.');
    }
    final file = File(filePath);
    final length = await file.length();
    if (length > CubeLut.maxBytes) {
      throw const FormatException('LUT file is larger than the size cap.');
    }
    return file.readAsString();
  }

  Future<File> blendedFile(LutOption option, double intensity) async {
    final clamped = intensity.clamp(0.0, 1.0);
    final key = '${option.hash}:${clamped.toStringAsFixed(3)}';
    final cached = _blendedFiles[key];
    if (cached != null && await cached.exists()) return cached;

    final directory = await _storage();
    final lutDirectory = Directory(p.join(directory.path, 'luts'));
    await lutDirectory.create(recursive: true);
    final file = File(
      p.join(
        lutDirectory.path,
        'lut_${option.hash}_${clamped.toStringAsFixed(3)}.cube',
      ),
    );
    if (await file.exists() && await file.length() > 0) {
      _blendedFiles[key] = file;
      return file;
    }

    final source = CubeLut.parse(await sourceText(option));
    final blended = await Isolate.run(
      () => CubeLutBlender.blend(source, clamped),
    );
    await file.writeAsString(blended.toCubeText());
    _blendedFiles[key] = file;
    return file;
  }

  Future<LutOption?> importCube() async {
    final picker = _cubePicker;
    final path = await picker();
    if (path == null) return null;
    final file = File(path);
    final length = await file.length();
    if (length > CubeLut.maxBytes) {
      throw const FormatException('LUT file is larger than the size cap.');
    }
    final text = utf8.decode(await file.readAsBytes());
    CubeLut.parse(text);
    final hash = _fnv1a(text);
    final existing = await repository.lutByHash(hash);
    if (existing != null) {
      return LutOption(
        id: 'imported:${existing.hash}',
        name: existing.name,
        hash: existing.hash,
        bundled: false,
        filePath: existing.path,
      );
    }
    final directory = await _storage();
    final lutDirectory = Directory(p.join(directory.path, 'imported_luts'));
    await lutDirectory.create(recursive: true);
    final saved = File(p.join(lutDirectory.path, '$hash.cube'));
    await saved.writeAsString(text);
    final name = p.basenameWithoutExtension(file.path);
    await repository.addLut(
      name: name.isEmpty ? 'Imported LUT' : name,
      path: saved.path,
      hash: hash,
      bundled: false,
    );
    return LutOption(
      id: 'imported:$hash',
      name: name.isEmpty ? 'Imported LUT' : name,
      hash: hash,
      bundled: false,
      filePath: saved.path,
    );
  }

  static Future<String?> _pickCubeFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Cube LUT', extensions: ['cube']),
      ],
    );
    return file?.path;
  }

  static String _fnv1a(String text) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(text)) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
