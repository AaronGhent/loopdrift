import 'dart:async';
import 'dart:convert';
import 'dart:io';

class StreamProbe {
  const StreamProbe._();

  static Future<bool> detectLive(
    Uri uri, {
    Map<String, String> headers = const {},
    HttpClient? client,
  }) async {
    final owned = client == null;
    final http = client ?? HttpClient();
    try {
      final response = await _get(http, uri, headers);
      if (response == null) return false;
      final body = response.body;
      final contentType = response.contentType.toLowerCase();
      final path = uri.path.toLowerCase();
      if (body.contains('#EXTM3U')) {
        if (body.contains('#EXT-X-ENDLIST')) return false;
        if (body.contains('#EXT-X-STREAM-INF')) {
          final variant = _firstVariant(uri, body);
          if (variant == null) return true;
          final nested = await _get(http, variant, headers);
          if (nested == null) return true;
          return !nested.body.contains('#EXT-X-ENDLIST');
        }
        return true;
      }
      if (path.endsWith('.mpd') ||
          contentType.contains('dash+xml') ||
          body.contains('<MPD')) {
        return body.contains('type="dynamic"') ||
            body.contains("type='dynamic'");
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      if (owned) http.close(force: true);
    }
  }

  static Uri? _firstVariant(Uri base, String playlist) {
    final lines = const LineSplitter().convert(playlist);
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index].trim();
      if (!line.startsWith('#EXT-X-STREAM-INF')) continue;
      for (var next = index + 1; next < lines.length; next++) {
        final candidate = lines[next].trim();
        if (candidate.isEmpty || candidate.startsWith('#')) continue;
        return base.resolve(candidate);
      }
    }
    return null;
  }

  static Future<_ProbeResponse?> _get(
    HttpClient http,
    Uri uri,
    Map<String, String> headers,
  ) async {
    final request = await http.getUrl(uri).timeout(const Duration(seconds: 5));
    for (final entry in headers.entries) {
      request.headers.set(entry.key, entry.value);
    }
    final response = await request.close().timeout(const Duration(seconds: 5));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.drain<void>();
      return null;
    }
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 5));
    final contentType = response.headers.contentType?.mimeType ?? '';
    return _ProbeResponse(body: body, contentType: contentType);
  }
}

class _ProbeResponse {
  const _ProbeResponse({required this.body, required this.contentType});

  final String body;
  final String contentType;
}
