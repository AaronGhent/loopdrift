import 'package:flutter/services.dart';

import '../saf/saf_scanner.dart';

class IosFolder {
  const IosFolder({required this.name, required this.bookmark});

  final String name;
  final String bookmark;

  factory IosFolder.fromMap(Map<Object?, Object?> map) {
    return IosFolder(
      name: map['name'] as String? ?? 'Shared folder',
      bookmark: map['bookmark'] as String? ?? '',
    );
  }
}

abstract interface class IosFolderSource {
  Future<IosFolder?> pickFolder();

  Future<void> openBookmark(String bookmark);

  Future<List<SafFile>> listFolder(
    IosFolder folder, {
    required List<String> videoExtensions,
  });
}

class IosFolderScanner implements IosFolderSource {
  const IosFolderScanner();

  static const MethodChannel _channel = MethodChannel(
    'nz.aghent.loopdrift/ios_folder',
  );

  @override
  Future<IosFolder?> pickFolder() async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('pickFolder');
    if (map == null) return null;
    final folder = IosFolder.fromMap(map);
    return folder.bookmark.isEmpty ? null : folder;
  }

  @override
  Future<void> openBookmark(String bookmark) async {
    await _channel.invokeMethod<void>('openBookmark', {'bookmark': bookmark});
  }

  @override
  Future<List<SafFile>> listFolder(
    IosFolder folder, {
    required List<String> videoExtensions,
  }) async {
    final rows =
        await _channel.invokeListMethod<Map<Object?, Object?>>('listFolder', {
          'bookmark': folder.bookmark,
          'videoExtensions': videoExtensions,
        }) ??
        const [];
    return rows.map(SafFile.fromMap).toList(growable: false);
  }
}
