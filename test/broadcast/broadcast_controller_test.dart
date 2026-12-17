import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/broadcast/broadcast_controller.dart';

void main() {
  test('walks the reconnect delays and then errors', () {
    final controller = BroadcastController()..start();

    expect(controller.state, BroadcastState.starting);
    expect(controller.failed('first'), BroadcastState.reconnecting);
    expect(controller.nextRetryDelay, const Duration(seconds: 1));
    expect(controller.attempt, 1);

    expect(controller.failed('second'), BroadcastState.reconnecting);
    expect(controller.nextRetryDelay, const Duration(seconds: 2));
    expect(controller.failed('third'), BroadcastState.reconnecting);
    expect(controller.nextRetryDelay, const Duration(seconds: 4));
    expect(controller.failed('fourth'), BroadcastState.reconnecting);
    expect(controller.nextRetryDelay, const Duration(seconds: 8));
    expect(controller.failed('fifth'), BroadcastState.reconnecting);
    expect(controller.nextRetryDelay, const Duration(seconds: 15));

    expect(controller.failed('sixth'), BroadcastState.error);
    expect(controller.nextRetryDelay, isNull);
    expect(controller.canRetry, isFalse);
  });

  test('a live state resets the backoff', () {
    final controller = BroadcastController()..start();
    controller.failed('first');
    controller.live();

    expect(controller.state, BroadcastState.live);
    expect(controller.attempt, 0);

    controller.failed('again');
    expect(controller.nextRetryDelay, const Duration(seconds: 1));
  });

  test('stop and retry move the state machine', () {
    final controller = BroadcastController()..start();
    controller.failed('first');

    controller.retry();
    expect(controller.state, BroadcastState.starting);

    controller.stop();
    expect(controller.state, BroadcastState.stopped);
    expect(controller.nextRetryDelay, isNull);
  });

  test('clamps encoder settings', () {
    final settings = const BroadcastEncoderSettings(
      width: 100,
      height: 5000,
      fps: 120,
      bitrateKbps: 100,
      keyframeIntervalSeconds: 20,
    ).clamped();

    expect(settings.width, 320);
    expect(settings.height, 2160);
    expect(settings.fps, 60);
    expect(settings.bitrateKbps, 500);
    expect(settings.keyframeIntervalSeconds, 10);
  });

  test('keeps valid encoder settings unchanged', () {
    const settings = BroadcastEncoderSettings();
    expect(settings.clamped().fps, 60);
    expect(settings.clamped().bitrateKbps, 6000);
  });
}
