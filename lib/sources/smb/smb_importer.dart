import 'dart:convert';

import '../../core/security/secret_store.dart';
import '../../data/library_repository.dart';
import '../scan/scan_filter.dart';
import 'smb_source.dart';
import 'smb_transport.dart';

class SmbImporter {
  SmbImporter({
    required this.repository,
    this.secrets = const SecretStore(),
    this.transportFactory = DartSmb2Transport.connect,
    this.batchSize = 250,
  });

  final LibraryRepository repository;
  final SecretStore secrets;
  final SmbTransportFactory transportFactory;
  final int batchSize;

  Future<int> testConnection({
    required String host,
    required String share,
    String user = '',
    String password = '',
    bool seal = true,
    bool signing = true,
  }) async {
    final transport = await transportFactory(
      host: host,
      share: share,
      user: user.isEmpty ? null : user,
      password: password,
      seal: seal,
      signing: signing,
    );
    try {
      final entries = await transport.listDirectory('');
      return entries.length;
    } finally {
      await transport.disconnect();
    }
  }

  Future<int> import({
    required String host,
    required String share,
    required String user,
    required String password,
    bool seal = true,
    bool signing = true,
    int? sourceId,
  }) async {
    final config = SmbSourceConfig(
      host: host,
      share: share,
      user: user,
      seal: seal,
      signing: signing,
    );
    final SmbTransport transport;
    try {
      transport = await transportFactory(
        host: host,
        share: share,
        user: user.isEmpty ? null : user,
        password: password,
        seal: seal,
        signing: signing,
      );
    } on Exception {
      if (sourceId != null) {
        await repository.setSourceStatus(sourceId, 'offline');
      }
      rethrow;
    }
    var id = sourceId;
    try {
      if (id == null) {
        id = await repository.addSource(
          kind: 'smb',
          name: config.displayName,
          configJson: jsonEncode(config.toJson()),
        );
      } else {
        await repository.updateSourceConfig(id, jsonEncode(config.toJson()));
      }
      await secrets.write(config.secretKey(id), password);
      final count = await _scan(id: id, config: config, transport: transport);
      await repository.setSourceStatus(id, 'ready');
      return count;
    } on Exception {
      if (id != null) {
        await repository.setSourceStatus(id, 'offline');
      }
      rethrow;
    } finally {
      await transport.disconnect();
    }
  }

  Future<int> rescan(int sourceId) async {
    final row = await repository.sourceById(sourceId);
    if (row == null) {
      throw StateError('SMB source not found.');
    }
    final config = SmbSourceConfig.fromJson(row.configJson);
    final password = await secrets.read(config.secretKey(sourceId)) ?? '';
    return import(
      host: config.host,
      share: config.share,
      user: config.user,
      password: password,
      seal: config.seal,
      signing: config.signing,
      sourceId: sourceId,
    );
  }

  Future<int> _scan({
    required int id,
    required SmbSourceConfig config,
    required SmbTransport transport,
  }) async {
    final token = DateTime.now().millisecondsSinceEpoch;
    final batch = <ClipDraft>[];
    var count = 0;
    final existing = await repository.sourceById(id);
    final hadClips = (existing?.clipCount ?? 0) > 0;

    Future<void> flush() async {
      await repository.upsertClips(
        sourceId: id,
        clips: List.of(batch),
        scanToken: token,
      );
      batch.clear();
    }

    final pending = <({String directory, String parent})>[
      (directory: '', parent: ''),
    ];
    while (pending.isNotEmpty) {
      final current = pending.removeLast();
      final entries = await transport.listDirectory(current.directory);
      for (final entry in entries) {
        final relative = current.directory.isEmpty
            ? entry.name
            : '${current.directory}/${entry.name}';
        if (entry.isDirectory) {
          if (ScanFilter.isSystemDirectory(entry.name)) continue;
          pending.add((directory: relative, parent: current.directory));
          continue;
        }
        if (!ScanFilter.isVideoFile(entry.name)) continue;
        count++;
        batch.add(
          ClipDraft(
            key: 'smb:$id/$relative',
            relPath: relative,
            parentPath: current.directory,
            name: entry.name,
            locator: SmbSourceConfig.locatorFor(id, relative),
            sizeBytes: entry.size,
            mtimeMs: entry.mtimeMs,
          ),
        );
        if (batch.length >= batchSize) await flush();
      }
    }
    if (batch.isNotEmpty) await flush();
    if (!(count == 0 && hadClips)) {
      await repository.deleteStaleClips(sourceId: id, scanToken: token);
    }
    await repository.finishScan(sourceId: id, scanToken: token);
    return count;
  }
}
