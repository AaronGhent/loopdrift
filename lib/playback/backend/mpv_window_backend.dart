import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../sources/probe/mpv_probe.dart';
import '../session/playback_session.dart';

class MpvWindowOptions {
  const MpvWindowOptions._();

  static List<String> args({
    required String locator,
    required int startPositionMs,
    required String ipcPath,
    required bool isWindows,
    String? watchLaterDirectory,
  }) {
    final startSeconds = (startPositionMs / 1000).toStringAsFixed(3);
    return [
      '--no-config',
      '--force-window=yes',
      '--keep-open=no',
      '--idle=no',
      '--vo=gpu-next',
      if (isWindows) '--gpu-api=d3d11',
      '--target-colorspace-hint=yes',
      '--hwdec=auto-safe',
      '--no-terminal',
      '--start=$startSeconds',
      if (watchLaterDirectory != null && watchLaterDirectory.isNotEmpty) ...[
        '--save-position-on-quit',
        '--watch-later-directory=$watchLaterDirectory',
        '--watch-later-options=start',
      ],
      if (ipcPath.isNotEmpty) '--input-ipc-server=$ipcPath',
      locator,
    ];
  }
}

class MpvWindowResult {
  const MpvWindowResult({
    required this.positionMs,
    required this.durationMs,
    required this.exitCode,
  });

  final int positionMs;
  final int durationMs;
  final int exitCode;
}

abstract interface class DesktopHdrWindowBackend {
  Future<MpvWindowResult> openWindow({
    required PlaybackClip clip,
    required int startPositionMs,
    PlaybackPositionStore? store,
  });
}

typedef MpvProcessStarter =
    Future<Process> Function(String binary, List<String> args);
typedef MpvSocketConnector = Future<Socket?> Function(String ipcPath);

class MpvWindowBackend implements DesktopHdrWindowBackend {
  MpvWindowBackend({
    this.binary = 'mpv',
    bool? isWindows,
    this.processStarter = _startProcess,
    this.socketConnector = _connectUnixSocket,
    this.pollInterval = const Duration(milliseconds: 500),
  }) : isWindows = isWindows ?? Platform.isWindows;

  final String binary;
  final bool isWindows;
  final MpvProcessStarter processStarter;
  final MpvSocketConnector socketConnector;
  final Duration pollInterval;
  final Map<String, _MpvIpcSession> _activeSessions = {};
  final Map<String, Process> _activeProcesses = {};

  @override
  Future<MpvWindowResult> openWindow({
    required PlaybackClip clip,
    required int startPositionMs,
    PlaybackPositionStore? store,
  }) async {
    final token = DateTime.now().microsecondsSinceEpoch;
    final ipcPath = isWindows
        ? '\\\\.\\pipe\\loopdrift_mpv_$pid$token'
        : p.join(Directory.systemTemp.path, 'loopdrift_mpv_${pid}_$token.sock');
    if (!isWindows) {
      final stale = File(ipcPath);
      if (stale.existsSync()) stale.deleteSync();
    }
    final watchLaterDir = isWindows
        ? Directory.systemTemp.createTempSync('loopdrift_mpv_wl_')
        : null;
    final args = MpvWindowOptions.args(
      locator: clip.locator,
      startPositionMs: startPositionMs,
      ipcPath: ipcPath,
      isWindows: isWindows,
      watchLaterDirectory: watchLaterDir?.path,
    );
    final process = await processStarter(binary, args);
    _activeProcesses[ipcPath] = process;
    final session = _MpvIpcSession(
      ipcPath: ipcPath,
      initialPositionMs: startPositionMs,
      pollInterval: pollInterval,
      connector: socketConnector,
      isWindows: isWindows,
    );
    _activeSessions[ipcPath] = session;
    try {
      await session.connectAndPoll();
      final exitCode = await process.exitCode;
      session.stopPolling();
      var positionMs = session.positionMs;
      var durationMs = session.durationMs;
      if (watchLaterDir != null) {
        final saved = _readWatchLater(watchLaterDir);
        if (saved != null && saved > 0) positionMs = saved;
        if (durationMs <= 0) {
          durationMs = await MpvProbe(
            binary: binary,
          ).probeDurationMs(clip.locator);
        }
      }
      if (store != null && clip.savePosition && !clip.isLive) {
        await store.savePosition(
          clipKey: clip.key,
          positionMs: positionMs,
          durationMs: durationMs,
        );
      }
      return MpvWindowResult(
        positionMs: positionMs,
        durationMs: durationMs,
        exitCode: exitCode,
      );
    } finally {
      session.dispose();
      _activeSessions.remove(ipcPath);
      _activeProcesses.remove(ipcPath);
      if (watchLaterDir != null && watchLaterDir.existsSync()) {
        try {
          watchLaterDir.deleteSync(recursive: true);
        } on FileSystemException {
          // Best effort cleanup.
        }
      }
      if (!isWindows) {
        final socketFile = File(ipcPath);
        if (socketFile.existsSync()) {
          try {
            socketFile.deleteSync();
          } on FileSystemException {
            // Best effort cleanup.
          }
        }
      }
    }
  }

  Future<void> closeWindow() async {
    for (final entry in _activeSessions.entries) {
      if (isWindows) {
        final process = _activeProcesses[entry.key];
        if (process != null) {
          try {
            await Process.run('taskkill', ['/PID', '${process.pid}']);
          } on ProcessException {
            process.kill();
          }
        }
      } else {
        await entry.value.quit();
      }
    }
  }

  int? _readWatchLater(Directory directory) {
    if (!directory.existsSync()) return null;
    for (final entity in directory.listSync()) {
      if (entity is! File) continue;
      try {
        for (final line in entity.readAsLinesSync()) {
          final trimmed = line.trim();
          if (!trimmed.startsWith('start=')) continue;
          final seconds = double.tryParse(trimmed.substring(6).trim());
          if (seconds != null && seconds >= 0) {
            return (seconds * 1000).round();
          }
        }
      } on FileSystemException {
        continue;
      }
    }
    return null;
  }

  static Future<Process> _startProcess(String binary, List<String> args) async {
    final process = await Process.start(binary, args);
    unawaited(process.stdout.drain<void>());
    unawaited(process.stderr.drain<void>());
    return process;
  }

  static Future<Socket?> _connectUnixSocket(String ipcPath) async {
    try {
      final address = InternetAddress(ipcPath, type: InternetAddressType.unix);
      return await Socket.connect(
        address,
        0,
      ).timeout(const Duration(milliseconds: 500));
    } on SocketException {
      return null;
    } on TimeoutException {
      return null;
    }
  }
}

class _MpvIpcSession {
  _MpvIpcSession({
    required this.ipcPath,
    required this.initialPositionMs,
    required this.pollInterval,
    required this.connector,
    required this.isWindows,
  }) : positionMs = initialPositionMs;

  final String ipcPath;
  final int initialPositionMs;
  final Duration pollInterval;
  final MpvSocketConnector connector;
  final bool isWindows;

  Socket? _socket;
  Timer? _timer;
  final Map<int, String> _pending = {};
  int _requestId = 0;
  int positionMs;
  int durationMs = 0;
  bool _disposed = false;

  Future<void> connectAndPoll() async {
    final deadline = DateTime.now().add(const Duration(seconds: 3));
    while (!_disposed && DateTime.now().isBefore(deadline)) {
      if (isWindows) return;
      // ignore: close_sinks
      final socket = await connector(ipcPath);
      if (socket != null) {
        // ignore: close_sinks
        _socket = socket;
        unawaited(socket.done.catchError((_) {}));
        socket
            .cast<List<int>>()
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(_onLine, onError: (_) {});
        _query();
        _timer = Timer.periodic(pollInterval, (_) => _query());
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  void _query() {
    final sink = _socket;
    if (sink == null || _disposed) return;
    try {
      final positionId = ++_requestId;
      _pending[positionId] = 'position';
      sink.writeln(
        jsonEncode({
          'command': ['get_property', 'time-pos'],
          'request_id': positionId,
        }),
      );
      final durationId = ++_requestId;
      _pending[durationId] = 'duration';
      sink.writeln(
        jsonEncode({
          'command': ['get_property', 'duration'],
          'request_id': durationId,
        }),
      );
    } catch (_) {
      stopPolling();
    }
  }

  void _onLine(String line) {
    if (_disposed) return;
    try {
      final decoded = jsonDecode(line);
      if (decoded is! Map) return;
      final requestId = decoded['request_id'];
      if (requestId is! int) return;
      final kind = _pending.remove(requestId);
      if (kind == null) return;
      final data = decoded['data'];
      if (data is! num) return;
      if (kind == 'position') {
        positionMs = (data * 1000).round().clamp(0, 1 << 31).toInt();
      } else if (kind == 'duration') {
        if (data > 0) {
          durationMs = (data * 1000).round();
        }
      }
    } on FormatException {
      // Ignore malformed IPC lines.
    }
  }

  Future<void> quit() async {
    final sink = _socket;
    if (sink == null) return;
    try {
      sink.writeln(
        jsonEncode({
          'command': ['quit'],
        }),
      );
      await sink.flush();
    } catch (_) {
      // Best effort quit.
    }
  }

  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    stopPolling();
    _pending.clear();
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      unawaited(socket.close().catchError((_) {}));
    }
  }
}

class DesktopHdrRouter {
  DesktopHdrRouter({
    required this.backend,
    this.forceSdr = false,
    bool? isDesktop,
  }) : isDesktop =
           isDesktop ??
           (Platform.isLinux || Platform.isMacOS || Platform.isWindows);

  final DesktopHdrWindowBackend backend;
  final bool forceSdr;
  final bool isDesktop;
  bool _sessionWindowActive = false;

  bool get sessionWindowActive => _sessionWindowActive;

  Future<MpvWindowResult?> play({
    required PlaybackClip clip,
    required int startPositionMs,
    PlaybackPositionStore? store,
  }) async {
    if (!isDesktop || forceSdr || !clip.isHdr) return null;
    _sessionWindowActive = true;
    try {
      return await backend.openWindow(
        clip: clip,
        startPositionMs: startPositionMs,
        store: store,
      );
    } finally {
      _sessionWindowActive = false;
    }
  }
}
