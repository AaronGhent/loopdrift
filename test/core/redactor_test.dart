import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/core/logging/redactor.dart';

void main() {
  test('redacts key value secrets', () {
    expect(
      Redactor.redact('password=hunter2 token: abc123 stream_key=xyz'),
      'password=*** token: *** stream_key=***',
    );
  });

  test('redacts URL credentials', () {
    expect(
      Redactor.redact('rtmps://user:secret@example.com/app'),
      'rtmps://user:***@example.com/app',
    );
    expect(
      Redactor.redact('https://user:secret@example.com/video.mp4'),
      'https://user:***@example.com/video.mp4',
    );
  });

  test('redacts SRT stream identifiers', () {
    expect(
      Redactor.redact('srt://host:9000?streamid=publish:secret&mode=caller'),
      'srt://host:9000?streamid=***&mode=caller',
    );
  });

  test('leaves normal text alone', () {
    expect(
      Redactor.redact('Playing /media/video.mp4 at 1080p60'),
      'Playing /media/video.mp4 at 1080p60',
    );
  });
}
