import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

abstract interface class RangeSource {
  Future<int> length();

  Future<List<int>> read(int start, int end);
}

class FileRangeSource implements RangeSource {
  FileRangeSource(this.file);

  final File file;

  @override
  Future<int> length() => file.length();

  @override
  Future<List<int>> read(int start, int end) async {
    final handle = await file.open();
    try {
      await handle.setPosition(start);
      return await handle.read(end - start);
    } finally {
      await handle.close();
    }
  }
}

class _ByteRange {
  const _ByteRange(this.start, this.end);

  final int start;
  final int end;
}

class LoopbackRangeServer {
  LoopbackRangeServer({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  final Map<String, RangeSource> _sources = {};
  HttpServer? _server;

  bool get isRunning => _server != null;
  int get port => _server?.port ?? 0;

  Uri urlFor(String token) {
    return Uri(scheme: 'http', host: '127.0.0.1', port: port, path: '/$token');
  }

  Future<void> start() async {
    if (_server != null) return;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handle);
  }

  String register(File file) => registerSource(FileRangeSource(file));

  String registerSource(RangeSource source) {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final token = base64Url.encode(bytes).replaceAll('=', '');
    _sources[token] = source;
    return token;
  }

  void unregister(String token) {
    _sources.remove(token);
  }

  Future<void> close() async {
    _sources.clear();
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      if (request.method != 'GET' && request.method != 'HEAD') {
        response.statusCode = HttpStatus.methodNotAllowed;
        response.headers.set(HttpHeaders.allowHeader, 'GET, HEAD');
        await response.close();
        return;
      }

      final token = request.uri.pathSegments.length == 1
          ? request.uri.pathSegments.single
          : '';
      final source = _sources[token];
      if (source == null) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }

      final length = await source.length();
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
      final header = request.headers.value(HttpHeaders.rangeHeader);

      if (header == null) {
        response.statusCode = HttpStatus.ok;
        response.contentLength = length;
        if (request.method == 'HEAD') {
          await response.close();
          return;
        }
        await _writeSource(response, source, 0, length);
        await response.close();
        return;
      }

      final range = _parseRange(header, length);
      if (range == null) {
        response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        response.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$length');
        await response.close();
        return;
      }

      response.statusCode = HttpStatus.partialContent;
      response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes ${range.start}-${range.end}/$length',
      );
      response.contentLength = range.end - range.start + 1;
      if (request.method == 'HEAD') {
        await response.close();
        return;
      }
      await _writeSource(response, source, range.start, range.end + 1);
      await response.close();
    } catch (_) {
      try {
        await response.close();
      } catch (_) {
        // The response may already be closed.
      }
    }
  }

  Future<void> _writeSource(
    HttpResponse response,
    RangeSource source,
    int start,
    int end,
  ) async {
    const chunkSize = 256 * 1024;
    var offset = start;
    while (offset < end) {
      final chunkEnd = offset + chunkSize > end ? end : offset + chunkSize;
      final chunk = await source.read(offset, chunkEnd);
      if (chunk.isEmpty) break;
      response.add(chunk);
      await response.flush();
      offset += chunk.length;
    }
  }

  _ByteRange? _parseRange(String header, int length) {
    if (!header.startsWith('bytes=')) return null;
    final spec = header.substring(6).trim();
    if (spec.isEmpty || spec.contains(',')) return null;

    final dash = spec.indexOf('-');
    if (dash < 0) return null;

    final startText = spec.substring(0, dash).trim();
    final endText = spec.substring(dash + 1).trim();

    if (startText.isEmpty) {
      final suffix = int.tryParse(endText);
      if (suffix == null || suffix <= 0) return null;
      final start = suffix >= length ? 0 : length - suffix;
      return _ByteRange(start, length - 1);
    }

    final start = int.tryParse(startText);
    if (start == null || start < 0 || start >= length) return null;

    if (endText.isEmpty) return _ByteRange(start, length - 1);

    final requestedEnd = int.tryParse(endText);
    if (requestedEnd == null || requestedEnd < start) return null;
    return _ByteRange(start, min(requestedEnd, length - 1));
  }
}
