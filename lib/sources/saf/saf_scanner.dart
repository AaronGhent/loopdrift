import 'package:flutter/services.dart';

class SafTree {
  const SafTree({required this.uri, required this.name});

  final String uri;
  final String name;

  factory SafTree.fromMap(Map<Object?, Object?> map) {
    return SafTree(
      uri: map['uri'] as String? ?? '',
      name: map['name'] as String? ?? 'Shared folder',
    );
  }
}

class SafFile {
  const SafFile({
    required this.uri,
    required this.name,
    required this.relativePath,
    required this.parentPath,
    required this.sizeBytes,
    required this.mtimeMs,
    this.mimeType,
  });

  final String uri;
  final String name;
  final String relativePath;
  final String parentPath;
  final int sizeBytes;
  final int mtimeMs;
  final String? mimeType;

  factory SafFile.fromMap(Map<Object?, Object?> map) {
    return SafFile(
      uri: map['uri'] as String? ?? '',
      name: map['name'] as String? ?? '',
      relativePath: map['relativePath'] as String? ?? '',
      parentPath: map['parentPath'] as String? ?? '',
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      mtimeMs: (map['mtimeMs'] as num?)?.toInt() ?? 0,
      mimeType: map['mimeType'] as String?,
    );
  }
}

abstract interface class SafTreeSource {
  Future<SafTree?> pickTree();

  Future<List<SafFile>> listTree(
    SafTree tree, {
    required List<String> videoExtensions,
    required List<String> systemDirectories,
  });
}

class SafScanner implements SafTreeSource {
  const SafScanner();

  static const MethodChannel _channel = MethodChannel(
    'nz.aghent.loopdrift/saf',
  );

  @override
  Future<SafTree?> pickTree() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('pickTree');
    if (map == null) return null;
    final tree = SafTree.fromMap(map);
    return tree.uri.isEmpty ? null : tree;
  }

  @override
  Future<List<SafFile>> listTree(
    SafTree tree, {
    required List<String> videoExtensions,
    required List<String> systemDirectories,
  }) async {
    final rows =
        await _channel.invokeListMethod<Map<Object?, Object?>>('listTree', {
          'treeUri': tree.uri,
          'videoExtensions': videoExtensions,
          'systemDirectories': systemDirectories,
        }) ??
        const [];
    return rows.map(SafFile.fromMap).toList(growable: false);
  }
}
