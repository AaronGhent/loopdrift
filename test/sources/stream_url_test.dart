import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/stream/stream_url.dart';

void main() {
  test('accepts http, https, and rtsp URLs', () {
    expect(StreamUrl.validate('https://example.com/live.m3u8').isValid, isTrue);
    expect(StreamUrl.validate('http://example.com/video.mp4').isValid, isTrue);
    expect(StreamUrl.validate('rtsp://example.com/stream').isValid, isTrue);
  });

  test('rejects empty and malformed input', () {
    expect(StreamUrl.validate('   ').error, StreamValidationError.empty);
    expect(
      StreamUrl.validate('not a url').error,
      StreamValidationError.malformed,
    );
    expect(
      StreamUrl.validate('https://').error,
      StreamValidationError.malformed,
    );
  });

  test('rejects unsupported schemes', () {
    expect(
      StreamUrl.validate('ftp://example.com/video.mp4').error,
      StreamValidationError.unsupportedScheme,
    );
  });

  test('rejects credentials in the URL', () {
    expect(
      StreamUrl.validate('https://user:secret@example.com/video.mp4').error,
      StreamValidationError.credentials,
    );
  });

  test('mpv options disable ytdl and pass headers', () {
    final result = StreamUrl.validate('https://example.com/live.m3u8');
    final options = StreamPlaybackOptions(
      uri: result.uri!,
      referer: 'https://example.com/',
      userAgent: 'Loopdrift',
    ).toMpvOptions();

    expect(options['ytdl'], 'no');
    expect(
      options['http-header-fields'],
      'Referer: https://example.com/,User-Agent: Loopdrift',
    );
    expect(options.containsKey('rtsp-transport'), isFalse);
  });

  test('mpv options set the RTSP transport', () {
    final result = StreamUrl.validate('rtsp://example.com/stream');
    final options = StreamPlaybackOptions(
      uri: result.uri!,
      rtspTransport: RtspTransport.tcp,
    ).toMpvOptions();

    expect(options['rtsp-transport'], 'tcp');
  });
}
