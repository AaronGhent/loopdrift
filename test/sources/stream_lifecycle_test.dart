import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/stream/stream_lifecycle.dart';

void main() {
  group('LiveStreamDetector', () {
    test('treats RTSP as live', () {
      expect(
        LiveStreamDetector.isLive(const StreamMetadata(kind: StreamKind.rtsp)),
        isTrue,
      );
    });

    test('treats HLS without an end list as live', () {
      expect(
        LiveStreamDetector.isLive(const StreamMetadata(kind: StreamKind.hls)),
        isTrue,
      );
      expect(
        LiveStreamDetector.isLive(
          const StreamMetadata(kind: StreamKind.hls, hasEndList: true),
        ),
        isFalse,
      );
    });

    test('treats a duration as VOD', () {
      expect(
        LiveStreamDetector.isLive(
          const StreamMetadata(kind: StreamKind.http, durationMs: 60000),
        ),
        isFalse,
      );
      expect(
        LiveStreamDetector.isLive(const StreamMetadata(kind: StreamKind.dash)),
        isTrue,
      );
    });
  });

  group('StreamWatchdog', () {
    test('fails after the timeout without progress', () {
      final watchdog = StreamWatchdog(timeout: const Duration(seconds: 30))
        ..start();

      expect(watchdog.tick(const Duration(seconds: 29)), WatchdogAction.wait);
      expect(watchdog.tick(const Duration(seconds: 1)), WatchdogAction.fail);
    });

    test('does nothing before start', () {
      final watchdog = StreamWatchdog();

      expect(watchdog.tick(const Duration(minutes: 5)), WatchdogAction.wait);
    });
  });

  group('ReconnectBackoff', () {
    test('walks the documented delays and clamps at the last value', () {
      final backoff = ReconnectBackoff();

      expect(backoff.next(), const Duration(seconds: 1));
      expect(backoff.next(), const Duration(seconds: 2));
      expect(backoff.next(), const Duration(seconds: 4));
      expect(backoff.next(), const Duration(seconds: 8));
      expect(backoff.next(), const Duration(seconds: 15));
      expect(backoff.exhausted, isTrue);
      expect(backoff.next(), const Duration(seconds: 15));
    });

    test('reset starts the sequence again', () {
      final backoff = ReconnectBackoff()..next();

      backoff.reset();
      expect(backoff.exhausted, isFalse);
      expect(backoff.next(), const Duration(seconds: 1));
    });
  });
}
