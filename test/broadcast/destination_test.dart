import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/broadcast/destination.dart';

void main() {
  test('recognises RTMP, RTMPS, and SRT destinations', () {
    expect(
      BroadcastDestination.protocolFor('rtmp://example.com/app'),
      BroadcastProtocol.rtmp,
    );
    expect(
      BroadcastDestination.protocolFor('rtmps://example.com/app'),
      BroadcastProtocol.rtmps,
    );
    expect(
      BroadcastDestination.protocolFor('srt://example.com:9000'),
      BroadcastProtocol.srt,
    );
  });

  test('rejects unsupported schemes and malformed URLs', () {
    expect(BroadcastDestination.validate('https://example.com/app'), isNotNull);
    expect(BroadcastDestination.validate('not a url'), isNotNull);
  });

  test('redacts user info and secret query values', () {
    final redacted = BroadcastDestination.redact(
      'rtmps://user:secret@example.com/app?key=abc&streamid=def&mode=live',
    );

    expect(redacted, isNot(contains('secret')));
    expect(redacted, isNot(contains('abc')));
    expect(redacted, isNot(contains('def')));
    expect(redacted, contains('mode=live'));
  });

  test('redacts common SRT stream identifiers', () {
    final redacted = BroadcastDestination.redact(
      'srt://example.com:9000?streamid=publish:secret&passphrase=hunter2',
    );

    expect(redacted, isNot(contains('publish:secret')));
    expect(redacted, isNot(contains('hunter2')));
  });
}
