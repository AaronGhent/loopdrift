import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/stream/stream_probe.dart';

class _Route {
  _Route(this.body, this.contentType);

  final String body;
  final String contentType;
}

void main() {
  late HttpServer server;
  final routes = <String, _Route>{};
  final seenHeaders = <String, String>{};

  setUp(() async {
    routes.clear();
    seenHeaders.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final route = routes[request.uri.path];
      if (route == null) {
        request.response.statusCode = HttpStatus.notFound;
      } else {
        request.headers.forEach((name, values) {
          seenHeaders[name] = values.join(',');
        });
        request.response.headers.contentType = ContentType.parse(
          route.contentType,
        );
        request.response.write(route.body);
      }
      await request.response.close();
    });
  });

  tearDown(() => server.close(force: true));

  String url(String path) => 'http://127.0.0.1:${server.port}$path';

  test('detects live HLS from a master playlist without ENDLIST', () async {
    routes['/live/index.m3u8'] = _Route(
      '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=100\nmain.m3u8\n',
      'application/vnd.apple.mpegurl',
    );
    routes['/live/main.m3u8'] = _Route(
      '#EXTM3U\n#EXT-X-TARGETDURATION:2\n#EXTINF:2,\nseg0.ts\n',
      'application/vnd.apple.mpegurl',
    );

    expect(
      await StreamProbe.detectLive(Uri.parse(url('/live/index.m3u8'))),
      isTrue,
    );
  });

  test('treats an HLS VOD playlist as not live', () async {
    routes['/vod.m3u8'] = _Route(
      '#EXTM3U\n#EXTINF:2,\nseg0.ts\n#EXT-X-ENDLIST\n',
      'application/vnd.apple.mpegurl',
    );

    expect(await StreamProbe.detectLive(Uri.parse(url('/vod.m3u8'))), isFalse);
  });

  test('reads DASH static and dynamic manifests', () async {
    routes['/vod.mpd'] = _Route(
      '<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static"/>',
      'application/dash+xml',
    );
    routes['/live.mpd'] = _Route(
      '<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="dynamic"/>',
      'application/dash+xml',
    );

    expect(await StreamProbe.detectLive(Uri.parse(url('/vod.mpd'))), isFalse);
    expect(await StreamProbe.detectLive(Uri.parse(url('/live.mpd'))), isTrue);
  });

  test('sends request headers when probing', () async {
    routes['/live.m3u8'] = _Route(
      '#EXTM3U\n#EXTINF:2,\nseg0.ts\n',
      'application/vnd.apple.mpegurl',
    );

    await StreamProbe.detectLive(
      Uri.parse(url('/live.m3u8')),
      headers: {'Referer': 'https://example.test', 'User-Agent': 'Loopdrift'},
    );
    expect(seenHeaders['referer'], 'https://example.test');
    expect(seenHeaders['user-agent'], 'Loopdrift');
  });

  test('returns false for an unreachable host', () async {
    expect(
      await StreamProbe.detectLive(Uri.parse('http://127.0.0.1:1/live.m3u8')),
      isFalse,
    );
  });
}
