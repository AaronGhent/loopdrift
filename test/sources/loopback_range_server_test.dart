import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/range_server/loopback_range_server.dart';
import 'package:path/path.dart' as p;

class _Response {
  const _Response(this.statusCode, this.headers, this.body);

  final int statusCode;
  final HttpHeaders headers;
  final List<int> body;
}

Future<_Response> _request(
  Uri uri, {
  String method = 'GET',
  Map<String, String> headers = const {},
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, uri);
    headers.forEach(request.headers.set);
    final response = await request.close();
    final body = <int>[];
    await for (final chunk in response) {
      body.addAll(chunk);
    }
    return _Response(response.statusCode, response.headers, body);
  } finally {
    client.close(force: true);
  }
}

void main() {
  late Directory directory;
  late File file;
  late LoopbackRangeServer server;
  late Uri uri;
  late List<int> bytes;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('loopdrift_range_');
    bytes = List<int>.generate(100, (index) => index);
    file = File(p.join(directory.path, 'video.bin'))..writeAsBytesSync(bytes);
    server = LoopbackRangeServer();
    await server.start();
    uri = server.urlFor(server.register(file));
  });

  tearDown(() async {
    await server.close();
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  test('serves the full file', () async {
    final response = await _request(uri);

    expect(response.statusCode, HttpStatus.ok);
    expect(response.body, bytes);
    expect(response.headers.value(HttpHeaders.acceptRangesHeader), 'bytes');
  });

  test('serves an inclusive byte range', () async {
    final response = await _request(
      uri,
      headers: {HttpHeaders.rangeHeader: 'bytes=10-19'},
    );

    expect(response.statusCode, HttpStatus.partialContent);
    expect(response.body, bytes.sublist(10, 20));
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 10-19/100',
    );
    expect(response.headers.contentLength, 10);
  });

  test('serves a suffix range', () async {
    final response = await _request(
      uri,
      headers: {HttpHeaders.rangeHeader: 'bytes=-10'},
    );

    expect(response.statusCode, HttpStatus.partialContent);
    expect(response.body, bytes.sublist(90));
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 90-99/100',
    );
  });

  test('serves an open-ended range', () async {
    final response = await _request(
      uri,
      headers: {HttpHeaders.rangeHeader: 'bytes=95-'},
    );

    expect(response.statusCode, HttpStatus.partialContent);
    expect(response.body, bytes.sublist(95));
  });

  test('clamps an overlong range end', () async {
    final response = await _request(
      uri,
      headers: {HttpHeaders.rangeHeader: 'bytes=90-500'},
    );

    expect(response.statusCode, HttpStatus.partialContent);
    expect(response.body, bytes.sublist(90));
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 90-99/100',
    );
  });

  test('rejects a range that starts past the file', () async {
    final response = await _request(
      uri,
      headers: {HttpHeaders.rangeHeader: 'bytes=100-'},
    );

    expect(response.statusCode, HttpStatus.requestedRangeNotSatisfiable);
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes */100',
    );
  });

  test('answers HEAD without a body', () async {
    final response = await _request(uri, method: 'HEAD');

    expect(response.statusCode, HttpStatus.ok);
    expect(response.body, isEmpty);
    expect(response.headers.contentLength, 100);
  });

  test('rejects an unknown token and the root path', () async {
    final unknown = await _request(server.urlFor('not-a-real-token'));
    final root = await _request(Uri.parse('http://127.0.0.1:${server.port}/'));

    expect(unknown.statusCode, HttpStatus.notFound);
    expect(root.statusCode, HttpStatus.notFound);
  });

  test('rejects a non-GET method', () async {
    final response = await _request(uri, method: 'POST');

    expect(response.statusCode, HttpStatus.methodNotAllowed);
    expect(response.headers.value(HttpHeaders.allowHeader), 'GET, HEAD');
  });

  test('serves concurrent reads', () async {
    final responses = await Future.wait([
      _request(uri, headers: {HttpHeaders.rangeHeader: 'bytes=0-9'}),
      _request(uri, headers: {HttpHeaders.rangeHeader: 'bytes=10-19'}),
    ]);

    expect(responses[0].body, bytes.sublist(0, 10));
    expect(responses[1].body, bytes.sublist(10, 20));
  });
}
