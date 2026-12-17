import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/core/security/secret_store.dart';
import 'package:loopdrift/data/database.dart';
import 'package:loopdrift/data/library_repository.dart';
import 'package:loopdrift/sources/range_server/loopback_range_server.dart';
import 'package:loopdrift/sources/smb/smb_importer.dart';
import 'package:loopdrift/sources/smb/smb_runtime.dart';
import 'package:loopdrift/sources/smb/smb_source.dart';
import 'package:loopdrift/sources/smb/smb_transport.dart';

class _FakeSecrets extends SecretStore {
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

class _FakeSmbTransport implements SmbTransport {
  _FakeSmbTransport(this.entries, {this.bytes = const []});

  final Map<String, List<SmbEntry>> entries;
  final List<int> bytes;
  int readCalls = 0;

  @override
  Future<void> disconnect() async {}

  @override
  Future<int> fileSize(String path) async => bytes.length;

  @override
  Future<List<SmbEntry>> listDirectory(String path) async {
    return entries[path] ?? const [];
  }

  @override
  Future<Uint8List> readRange(
    String path, {
    required int offset,
    required int length,
  }) async {
    readCalls++;
    final end = (offset + length).clamp(0, bytes.length);
    if (offset >= bytes.length) return Uint8List(0);
    return Uint8List.fromList(bytes.sublist(offset, end));
  }
}

void main() {
  late LoopdriftDatabase database;
  late LibraryRepository repository;
  late _FakeSecrets secrets;

  setUp(() {
    database = LoopdriftDatabase.memory();
    repository = LibraryRepository(database);
    secrets = _FakeSecrets();
  });

  tearDown(() => database.close());

  test('parses SMB source config and locators', () {
    const config = SmbSourceConfig(
      host: '192.168.1.10',
      share: 'Media',
      user: 'alice',
    );
    final parsed = SmbSourceConfig.fromJson(jsonEncode(config.toJson()));
    expect(parsed.host, '192.168.1.10');
    expect(parsed.share, 'Media');
    expect(parsed.user, 'alice');
    expect(parsed.seal, isTrue);
    expect(parsed.signing, isTrue);
    expect(parsed.displayName, 'SMB 192.168.1.10/Media');

    final locator = SmbSourceConfig.locatorFor(7, 'Movies/clip one.mp4');
    final parsedLocator = SmbSourceConfig.parseLocator(locator);
    expect(parsedLocator?.sourceId, 7);
    expect(parsedLocator?.relativePath, 'Movies/clip one.mp4');
    expect(SmbSourceConfig.parseLocator('smb://bad'), isNull);
  });

  test(
    'imports directories, filters files, and keeps password out of config',
    () async {
      final transport = _FakeSmbTransport({
        '': const [
          SmbEntry(name: 'Movies', isDirectory: true, size: 0, mtimeMs: 1),
          SmbEntry(name: '.hidden', isDirectory: true, size: 0, mtimeMs: 1),
          SmbEntry(name: 'notes.txt', isDirectory: false, size: 5, mtimeMs: 1),
        ],
        'Movies': const [
          SmbEntry(
            name: 'clip.mp4',
            isDirectory: false,
            size: 100,
            mtimeMs: 10,
          ),
          SmbEntry(name: '._clip.mp4', isDirectory: false, size: 1, mtimeMs: 1),
          SmbEntry(name: 'Sub', isDirectory: true, size: 0, mtimeMs: 1),
        ],
        'Movies/Sub': const [
          SmbEntry(
            name: 'other.mkv',
            isDirectory: false,
            size: 200,
            mtimeMs: 20,
          ),
        ],
      });
      Map<String, Object?>? connectArgs;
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
            }) async {
              connectArgs = {
                'host': host,
                'share': share,
                'user': user,
                'password': password,
                'seal': seal,
                'signing': signing,
              };
              return transport;
            },
        batchSize: 1,
      );

      final count = await importer.import(
        host: '192.168.1.10',
        share: 'Media',
        user: 'alice',
        password: 'secret',
      );

      expect(count, 2);
      expect(connectArgs?['password'], 'secret');
      expect(connectArgs?['seal'], isTrue);
      final row = await repository.sourceByKind('smb');
      expect(row, isNotNull);
      expect(row!.status, 'ready');
      expect(row.clipCount, 2);
      expect(row.configJson, isNot(contains('secret')));
      expect(
        secrets.values[const SmbSourceConfig(
          host: '',
          share: '',
        ).secretKey(row.id)],
        'secret',
      );
      final clips = await repository.clipsForSource(row.id);
      expect(clips.map((clip) => clip.relPath), [
        'Movies/Sub/other.mkv',
        'Movies/clip.mp4',
      ]);
      expect(
        clips.map((clip) => clip.locator),
        contains('smb://source/${row.id}/Movies/Sub/other.mkv'),
      );
    },
  );

  test('marks the source offline when rescans fail', () async {
    final row = await repository.addSource(
      kind: 'smb',
      name: 'SMB host/share',
      configJson: jsonEncode(
        const SmbSourceConfig(host: 'host', share: 'share').toJson(),
      ),
    );
    await secrets.write(
      const SmbSourceConfig(host: '', share: '').secretKey(row),
      'pw',
    );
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
          }) async {
            throw const SmbImportFailure();
          },
    );

    await expectLater(importer.rescan(row), throwsA(isA<SmbImportFailure>()));
    expect((await repository.sourceById(row))?.status, 'offline');
  });

  test('resolves SMB clips through the loopback range server', () async {
    final bytes = List<int>.generate(1000, (index) => index % 256);
    final transport = _FakeSmbTransport(const {}, bytes: bytes);
    final first = await repository.addSource(
      kind: 'smb',
      name: 'SMB host/share',
      configJson: jsonEncode(
        const SmbSourceConfig(host: 'host', share: 'share').toJson(),
      ),
    );
    await secrets.write(
      const SmbSourceConfig(host: '', share: '').secretKey(first),
      'pw',
    );
    await repository.setSourceStatus(first, 'offline');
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
          }) async => transport,
    );
    addTearDown(runtime.close);

    final url = await runtime.resolve(
      SmbSourceConfig.locatorFor(first, 'Movies/clip.mp4'),
    );
    expect(url.host, '127.0.0.1');
    expect((await repository.sourceById(first))?.status, 'ready');
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final request = await client.getUrl(url);
    request.headers.set(HttpHeaders.rangeHeader, 'bytes=100-199');
    final response = await request.close();
    expect(response.statusCode, HttpStatus.partialContent);
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 100-199/1000',
    );
    final body = await response.fold<List<int>>(
      [],
      (out, chunk) => out..addAll(chunk),
    );
    expect(body, bytes.sublist(100, 200));
    expect(transport.readCalls, greaterThan(0));
  });
}

class SmbImportFailure implements Exception {
  const SmbImportFailure();
}
