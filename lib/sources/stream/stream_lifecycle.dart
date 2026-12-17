enum StreamKind { hls, dash, http, rtsp }

class StreamMetadata {
  const StreamMetadata({
    required this.kind,
    this.hasEndList = false,
    this.durationMs = 0,
  });

  final StreamKind kind;
  final bool hasEndList;
  final int durationMs;
}

class LiveStreamDetector {
  const LiveStreamDetector._();

  static bool isLive(StreamMetadata metadata) {
    if (metadata.kind == StreamKind.rtsp) return true;
    if (metadata.kind == StreamKind.hls) return !metadata.hasEndList;
    return metadata.durationMs <= 0;
  }
}

enum WatchdogAction { wait, fail }

class StreamWatchdog {
  StreamWatchdog({this.timeout = const Duration(seconds: 30)});

  final Duration timeout;
  Duration _elapsed = Duration.zero;
  bool _started = false;

  void start() {
    _elapsed = Duration.zero;
    _started = true;
  }

  void reset() {
    _elapsed = Duration.zero;
    _started = false;
  }

  WatchdogAction tick(Duration delta) {
    if (!_started) return WatchdogAction.wait;
    _elapsed += delta;
    return _elapsed >= timeout ? WatchdogAction.fail : WatchdogAction.wait;
  }
}

class ReconnectBackoff {
  static const List<Duration> delays = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 15),
  ];

  int _attempt = 0;

  bool get exhausted => _attempt >= delays.length;

  Duration next() {
    final index = _attempt < delays.length ? _attempt : delays.length - 1;
    _attempt++;
    return delays[index];
  }

  void reset() => _attempt = 0;
}
