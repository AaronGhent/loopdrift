import 'dart:io';

import 'package:dart_smb2/dart_smb2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loopdrift/core/security/secret_store.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/sources/range_server/loopback_range_server.dart';
import 'package:loopdrift/sources/smb/smb_importer.dart';
import 'package:loopdrift/sources/smb/smb_runtime.dart';
import 'package:loopdrift/sources/smb/smb_source.dart';
import 'package:loopdrift/sources/smb/smb_transport.dart';

class _MemorySecrets extends SecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('connects to Samba over dart_smb2 and serves ranges', (
    tester,
  ) async {
    const host = '127.0.0.1:1445';
    const share = 'media';
    const user = 'loopdrift';
    const password = 'loopdriftpw';
    var sealUsed = true;
    SmbTransport? transport;
    try {
      transport = await DartSmb2Transport.connect(
        host: host,
        share: share,
        user: user,
        password: password,
        seal: true,
        signing: true,
      );
    } on Smb2Exception {
      sealUsed = false;
      transport = await DartSmb2Transport.connect(
        host: host,
        share: share,
        user: user,
        password: password,
        seal: false,
        signing: true,
      );
    }
    // ignore: avoid_print
    print('SMB seal used: $sealUsed');
    addTearDown(() => transport?.disconnect());
    final entries = await transport.listDirectory('');
    expect(
      entries.map((entry) => entry.name),
      containsAll(['vod.mp4', 'movie_1080p.mkv']),
    );

    final local = File(
      '/tmp/user/1000/kilo/smb_share/vod.mp4',
    ).readAsBytesSync();
    final range = await transport.readRange('vod.mp4', offset: 100, length: 50);
    expect(range, local.sublist(100, 150));
    final mkvLocal = File(
      '/tmp/user/1000/kilo/smb_share/movie_1080p.mkv',
    ).readAsBytesSync();
    final tail = await transport.readRange(
      'movie_1080p.mkv',
      offset: mkvLocal.length - 128,
      length: 128,
    );
    expect(tail, mkvLocal.sublist(mkvLocal.length - 128));

    final database = LoopdriftDatabase.memory();
    addTearDown(database.close);
    final repository = LibraryRepository(database);
    final secrets = _MemorySecrets();
    final importer = SmbImporter(
      repository: repository,
      secrets: secrets,
      transportFactory:
          ({
            required host,
            required share,
            user,
            password,
            required seal,
            required signing,
          }) => DartSmb2Transport.connect(
            host: host,
            share: share,
            user: user,
            password: password,
            seal: sealUsed,
            signing: signing,
          ),
    );
    final count = await importer.import(
      host: host,
      share: share,
      user: user,
      password: password,
      seal: sealUsed,
      signing: true,
    );
    expect(count, 2);
    final source = await repository.sourceByKind('smb');
    expect(source?.status, 'ready');
    final clips = await repository.clipsForSource(source!.id);
    final clip = clips.firstWhere((entry) => entry.relPath == 'vod.mp4');
    expect(clips.map((entry) => entry.relPath), contains('movie_1080p.mkv'));
    expect(clip.locator, SmbSourceConfig.locatorFor(source.id, 'vod.mp4'));

    final server = LoopbackRangeServer();
    addTearDown(server.close);
    final runtime = SmbRuntime(
      repository: repository,
      secrets: secrets,
      rangeServer: server,
      transportFactory:
          ({
            required host,
            required share,
            user,
            password,
            required seal,
            required signing,
          }) => DartSmb2Transport.connect(
            host: host,
            share: share,
            user: user,
            password: password,
            seal: sealUsed,
            signing: signing,
          ),
    );
    addTearDown(runtime.close);
    final url = await runtime.resolve(clip.locator);
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request = await client.getUrl(url);
    request.headers.set(HttpHeaders.rangeHeader, 'bytes=100-199');
    final response = await request.close();
    expect(response.statusCode, HttpStatus.partialContent);
    final body = await response.fold<List<int>>(
      [],
      (out, chunk) => out..addAll(chunk),
    );
    expect(body, local.sublist(100, 200));
  });
}
