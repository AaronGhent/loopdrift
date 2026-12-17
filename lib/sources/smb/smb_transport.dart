import 'dart:typed_data';

import 'package:dart_smb2/dart_smb2.dart';

class SmbEntry {
  const SmbEntry({
    required this.name,
    required this.isDirectory,
    required this.size,
    required this.mtimeMs,
  });

  final String name;
  final bool isDirectory;
  final int size;
  final int mtimeMs;
}

abstract interface class SmbTransport {
  Future<List<SmbEntry>> listDirectory(String path);

  Future<int> fileSize(String path);

  Future<Uint8List> readRange(
    String path, {
    required int offset,
    required int length,
  });

  Future<void> disconnect();
}

typedef SmbTransportFactory =
    Future<SmbTransport> Function({
      required String host,
      required String share,
      String? user,
      String? password,
      required bool seal,
      required bool signing,
    });

class DartSmb2Transport implements SmbTransport {
  DartSmb2Transport(this._pool);

  final Smb2Pool _pool;

  static Future<SmbTransport> connect({
    required String host,
    required String share,
    String? user,
    String? password,
    required bool seal,
    required bool signing,
  }) async {
    final pool = await Smb2Pool.connect(
      host: host,
      share: share,
      user: user,
      password: password,
      seal: seal,
      signing: signing,
      version: Smb2Version.v302,
    );
    return DartSmb2Transport(pool);
  }

  @override
  Future<List<SmbEntry>> listDirectory(String path) async {
    final entries = await _pool.listDirectory(path);
    return [
      for (final entry in entries)
        if (entry.name != '.' && entry.name != '..')
          SmbEntry(
            name: entry.name,
            isDirectory: entry.isDirectory,
            size: entry.size,
            mtimeMs: entry.stat.modified.millisecondsSinceEpoch,
          ),
    ];
  }

  @override
  Future<int> fileSize(String path) => _pool.fileSize(path);

  @override
  Future<Uint8List> readRange(
    String path, {
    required int offset,
    required int length,
  }) {
    return _pool.readFileRange(path, offset: offset, length: length);
  }

  @override
  Future<void> disconnect() => _pool.disconnect();
}
