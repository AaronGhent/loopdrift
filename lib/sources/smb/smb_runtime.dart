import 'dart:typed_data';

import '../../core/security/secret_store.dart';
import '../../data/library_repository.dart';
import '../range_server/loopback_range_server.dart';
import 'smb_source.dart';
import 'smb_transport.dart';

class SmbRuntime {
  SmbRuntime({
    required this.repository,
    this.secrets = const SecretStore(),
    this.transportFactory = DartSmb2Transport.connect,
    LoopbackRangeServer? rangeServer,
  }) : rangeServer = rangeServer ?? LoopbackRangeServer();

  final LibraryRepository repository;
  final SecretStore secrets;
  final SmbTransportFactory transportFactory;
  final LoopbackRangeServer rangeServer;
  final Map<int, SmbTransport> _transports = {};

  Future<Uri> resolve(String locator) async {
    final parsed = SmbSourceConfig.parseLocator(locator);
    if (parsed == null) {
      throw const FormatException('Invalid SMB locator.');
    }
    final row = await repository.sourceById(parsed.sourceId);
    if (row == null) {
      throw StateError('SMB source is missing.');
    }
    final config = SmbSourceConfig.fromJson(row.configJson);
    var transport = _transports[row.id];
    if (transport == null) {
      final password = await secrets.read(config.secretKey(row.id)) ?? '';
      try {
        transport = await transportFactory(
          host: config.host,
          share: config.share,
          user: config.user.isEmpty ? null : config.user,
          password: password,
          seal: config.seal,
          signing: config.signing,
        );
      } on Exception {
        await repository.setSourceStatus(row.id, 'offline');
        rethrow;
      }
      _transports[row.id] = transport;
    }
    if (!rangeServer.isRunning) {
      await rangeServer.start();
    }
    final token = rangeServer.registerSource(
      _SmbClipRangeSource(transport, parsed.relativePath),
    );
    if (row.status != 'ready') {
      await repository.setSourceStatus(row.id, 'ready');
    }
    return rangeServer.urlFor(token);
  }

  Future<void> close() async {
    for (final transport in _transports.values) {
      try {
        await transport.disconnect();
      } catch (_) {
        // Best effort disconnect.
      }
    }
    _transports.clear();
    await rangeServer.close();
  }
}

class _SmbClipRangeSource implements RangeSource {
  _SmbClipRangeSource(this.transport, this.path);

  final SmbTransport transport;
  final String path;

  @override
  Future<int> length() => transport.fileSize(path);

  @override
  Future<List<int>> read(int start, int end) async {
    final Uint8List bytes = await transport.readRange(
      path,
      offset: start,
      length: end - start,
    );
    return bytes;
  }
}
