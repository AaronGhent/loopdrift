import '../sources/stream/stream_lifecycle.dart';

enum BroadcastState { idle, starting, live, reconnecting, stopped, error }

class BroadcastEncoderSettings {
  const BroadcastEncoderSettings({
    this.width = 1920,
    this.height = 1080,
    this.fps = 60,
    this.bitrateKbps = 6000,
    this.keyframeIntervalSeconds = 2,
  });

  final int width;
  final int height;
  final int fps;
  final int bitrateKbps;
  final int keyframeIntervalSeconds;

  BroadcastEncoderSettings clamped() {
    return BroadcastEncoderSettings(
      width: width.clamp(320, 3840),
      height: height.clamp(180, 2160),
      fps: fps.clamp(1, 60),
      bitrateKbps: bitrateKbps.clamp(500, 20000),
      keyframeIntervalSeconds: keyframeIntervalSeconds.clamp(1, 10),
    );
  }
}

class BroadcastController {
  BroadcastController({ReconnectBackoff? backoff})
    : _backoff = backoff ?? ReconnectBackoff();

  final ReconnectBackoff _backoff;

  BroadcastState _state = BroadcastState.idle;
  Duration? _nextRetryDelay;
  int _attempt = 0;
  String? _lastError;

  BroadcastState get state => _state;
  Duration? get nextRetryDelay => _nextRetryDelay;
  int get attempt => _attempt;
  String? get lastError => _lastError;
  bool get canRetry => _state == BroadcastState.reconnecting;

  void start() {
    _state = BroadcastState.starting;
    _lastError = null;
    _nextRetryDelay = null;
  }

  void live() {
    _state = BroadcastState.live;
    _lastError = null;
    _nextRetryDelay = null;
    _attempt = 0;
    _backoff.reset();
  }

  BroadcastState failed(String message) {
    _lastError = message;
    if (_backoff.exhausted) {
      _state = BroadcastState.error;
      _nextRetryDelay = null;
      return _state;
    }
    _nextRetryDelay = _backoff.next();
    _attempt++;
    _state = BroadcastState.reconnecting;
    return _state;
  }

  void retry() {
    _state = BroadcastState.starting;
    _nextRetryDelay = null;
  }

  void stop() {
    _state = BroadcastState.stopped;
    _nextRetryDelay = null;
  }

  void error(String message) {
    _lastError = message;
    _state = BroadcastState.error;
    _nextRetryDelay = null;
  }
}
