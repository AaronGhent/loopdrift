import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:ffmpeg_kit_flutter_new_full/statistics.dart';

import '../core/logging/redactor.dart';
import 'broadcast_command_builder.dart';
import 'broadcast_controller.dart';
import 'destination.dart';
import 'program_capture.dart';

class BroadcastStatus {
  const BroadcastStatus({
    required this.state,
    required this.fps,
    required this.droppedFrames,
    required this.bitrateKbps,
    required this.reconnectCount,
    this.lastError,
    this.nextRetryDelay,
  });

  final BroadcastState state;
  final double fps;
  final int droppedFrames;
  final double bitrateKbps;
  final int reconnectCount;
  final String? lastError;
  final Duration? nextRetryDelay;
}

typedef BroadcastProcessStarter =
    Future<Process> Function(String executable, List<String> args);
typedef BroadcastWait = Future<void> Function(Duration delay);

class BroadcastService {
  BroadcastService({
    this.executable = 'ffmpeg',
    BroadcastProcessStarter? starter,
    BroadcastWait? wait,
    this.onStatus,
  }) : _starter = starter ?? _startProcess,
       _wait = wait ?? _defaultWait;

  final String executable;
  final BroadcastProcessStarter _starter;
  final BroadcastWait _wait;
  final void Function(BroadcastStatus status)? onStatus;
  final BroadcastController _controller = BroadcastController();
  final StreamController<BroadcastStatus> _status =
      StreamController<BroadcastStatus>.broadcast();

  BroadcastStatus _current = const BroadcastStatus(
    state: BroadcastState.idle,
    fps: 0,
    droppedFrames: 0,
    bitrateKbps: 0,
    reconnectCount: 0,
  );
  Process? _process;
  FFmpegSession? _kitSession;
  bool _useFfmpegKit = false;
  StreamSubscription<String>? _stdout;
  StreamSubscription<String>? _stderr;
  Future<void>? _exitFuture;
  String? _input;
  String? _destination;
  String? _lutPath;
  String? _streamKey;
  bool _programMode = false;
  String _display = ':0.0';
  int _offsetX = 0;
  int _offsetY = 0;
  BroadcastEncoderSettings _settings = const BroadcastEncoderSettings();
  bool _userStopped = false;
  bool _starting = false;
  int _runId = 0;
  final List<String> _stderrLines = [];
  double _fps = 0;
  int _droppedFrames = 0;
  double _bitrateKbps = 0;

  Stream<BroadcastStatus> get stream => _status.stream;
  BroadcastStatus get current => _current;
  bool get isActive =>
      _current.state == BroadcastState.starting ||
      _current.state == BroadcastState.live ||
      _current.state == BroadcastState.reconnecting;

  Future<void> start({
    required String inputPath,
    required String destinationUrl,
    BroadcastEncoderSettings settings = const BroadcastEncoderSettings(),
    String? lutPath,
    String? streamKey,
  }) async {
    if (isActive) return;
    final validation = BroadcastDestination.validate(destinationUrl);
    if (validation != null) {
      _emitError(validation);
      throw ArgumentError(validation);
    }
    if (!await File(inputPath).exists()) {
      final message = 'Clip not found: $inputPath';
      _emitError(message);
      throw ArgumentError(message);
    }
    _input = inputPath;
    _destination = destinationUrl;
    _lutPath = lutPath;
    _streamKey = streamKey;
    _settings = settings;
    _programMode = false;
    _useFfmpegKit = Platform.isAndroid || Platform.isIOS;
    _userStopped = false;
    _stderrLines.clear();
    _fps = 0;
    _droppedFrames = 0;
    _bitrateKbps = 0;
    _runId++;
    _controller.start();
    _emit();
    unawaited(_run(_runId));
  }

  Future<void> startProgram({
    required String destinationUrl,
    required String display,
    BroadcastEncoderSettings settings = const BroadcastEncoderSettings(),
    int offsetX = 0,
    int offsetY = 0,
    String? streamKey,
  }) async {
    if (isActive) return;
    final validation = BroadcastDestination.validate(destinationUrl);
    if (validation != null) {
      _emitError(validation);
      throw ArgumentError(validation);
    }
    _input = null;
    _destination = destinationUrl;
    _lutPath = null;
    _settings = settings;
    _useFfmpegKit = Platform.isAndroid || Platform.isIOS;
    _streamKey = streamKey;
    _programMode = true;
    _display = display;
    _offsetX = offsetX;
    _offsetY = offsetY;
    _userStopped = false;
    _stderrLines.clear();
    _fps = 0;
    _droppedFrames = 0;
    _bitrateKbps = 0;
    _runId++;
    _controller.start();
    _emit();
    unawaited(_run(_runId));
  }

  Future<void> stop() async {
    _userStopped = true;
    _runId++;
    final kit = _kitSession;
    _kitSession = null;
    if (kit != null) {
      try {
        await FFmpegKit.cancel(kit.getSessionId());
      } catch (_) {
        // Best effort cancel.
      }
    }
    final process = _process;
    _process = null;
    await _stdout?.cancel();
    await _stderr?.cancel();
    _stdout = null;
    _stderr = null;
    if (process != null) {
      process.kill(ProcessSignal.sigint);
      try {
        await process.exitCode.timeout(const Duration(seconds: 2));
      } on TimeoutException {
        process.kill(ProcessSignal.sigkill);
      }
    }
    _controller.stop();
    _emit();
  }

  Future<void> dispose() async {
    await stop();
    await _status.close();
  }

  Future<void> _run(int runId) async {
    if (runId != _runId || _userStopped) return;
    final input = _input;
    final destination = _destination;
    if (destination == null) return;
    if (!_programMode && input == null) return;
    if (_useFfmpegKit) {
      await _runWithKit(runId);
      return;
    }
    _starting = true;
    final args = _programMode
        ? ProgramCaptureCommandBuilder.ffmpegArgs(
            destinationUrl: destination,
            display: _display,
            settings: _settings,
            offsetX: _offsetX,
            offsetY: _offsetY,
          )
        : BroadcastCommandBuilder.ffmpegArgs(
            input: input!,
            destinationUrl: destination,
            settings: _settings,
            lutPath: _lutPath,
          );
    Process process;
    try {
      process = await _starter(
        executable.isEmpty ? args.first : executable,
        args.sublist(1),
      );
    } catch (error) {
      _starting = false;
      final message = error is ProcessException ? error.message : '$error';
      _handleFailure(runId, 'Cannot start ffmpeg: $message');
      return;
    }
    if (runId != _runId || _userStopped) {
      process.kill(ProcessSignal.sigkill);
      _starting = false;
      return;
    }
    _process = process;
    _stdout = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) => _onProgressLine(runId, line));
    _stderr = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          if (line.trim().isEmpty) return;
          _stderrLines.add(_redactMessage(line.trim()));
          if (_stderrLines.length > 8) _stderrLines.removeAt(0);
        });
    final exitFuture = process.exitCode;
    _exitFuture = exitFuture.then((code) => _onExit(runId, code));
    await _exitFuture;
  }

  Future<void> _runWithKit(int runId) async {
    if (runId != _runId || _userStopped) return;
    final input = _input;
    final destination = _destination;
    if (destination == null) return;
    if (!_programMode && input == null) return;
    final encoder = Platform.isAndroid
        ? 'h264_mediacodec'
        : 'h264_videotoolbox';
    final args = _programMode
        ? ProgramCaptureCommandBuilder.ffmpegArgs(
            destinationUrl: destination,
            display: _display,
            settings: _settings,
            offsetX: _offsetX,
            offsetY: _offsetY,
            videoEncoder: encoder,
          )
        : BroadcastCommandBuilder.ffmpegArgs(
            input: input!,
            destinationUrl: destination,
            settings: _settings,
            lutPath: _lutPath,
            videoEncoder: encoder,
          );
    _starting = true;
    final completer = Completer<int>();
    FFmpegSession session;
    try {
      session = await FFmpegKit.executeWithArgumentsAsync(
        args.sublist(1),
        (session) async {
          final returnCode = await session.getReturnCode();
          final code = ReturnCode.isSuccess(returnCode)
              ? 0
              : (ReturnCode.isCancel(returnCode) ? 130 : 1);
          if (!completer.isCompleted) completer.complete(code);
        },
        (log) {
          final message = log.getMessage();
          if (message.trim().isEmpty) return;
          _stderrLines.add(_redactMessage(message.trim()));
          if (_stderrLines.length > 8) _stderrLines.removeAt(0);
        },
        (statistics) => _onKitStatistics(runId, statistics),
      );
    } catch (error) {
      _starting = false;
      _handleFailure(runId, 'Cannot start encoder: $error');
      return;
    }
    if (runId != _runId || _userStopped) {
      await FFmpegKit.cancel(session.getSessionId());
      _starting = false;
      return;
    }
    _kitSession = session;
    final code = await completer.future;
    if (runId != _runId) return;
    _kitSession = null;
    _onExit(runId, code);
  }

  void _onKitStatistics(int runId, Statistics statistics) {
    if (runId != _runId) return;
    _fps = statistics.getVideoFps();
    _bitrateKbps = statistics.getBitrate();
    if (statistics.getVideoFrameNumber() > 0 && _starting) {
      _starting = false;
      _controller.live();
    }
    _emit();
  }

  void _onProgressLine(int runId, String line) {
    if (runId != _runId) return;
    final separator = line.indexOf('=');
    if (separator <= 0) return;
    final key = line.substring(0, separator).trim();
    final value = line.substring(separator + 1).trim();
    switch (key) {
      case 'fps':
        final parsed = double.tryParse(value);
        if (parsed != null) _fps = parsed;
        if (!_starting && _controller.state == BroadcastState.live) {
          _emit();
        }
      case 'drop_frames':
        final parsed = int.tryParse(value);
        if (parsed != null) _droppedFrames = parsed;
        if (_controller.state == BroadcastState.live) _emit();
      case 'bitrate':
        final match = RegExp(r'([0-9.]+)').firstMatch(value);
        final parsed = double.tryParse(match?.group(1) ?? '');
        if (parsed != null) _bitrateKbps = parsed;
        if (_controller.state == BroadcastState.live) _emit();
      case 'out_time_ms':
        if (_controller.state == BroadcastState.live) _emit();
      case 'frame':
        final frames = int.tryParse(value) ?? 0;
        if (frames > 0 && _starting) {
          _starting = false;
          _controller.live();
          _emit();
        } else if (!_starting) {
          _emit();
        }
    }
  }

  void _onExit(int runId, int code) async {
    if (runId != _runId) return;
    _starting = false;
    _stdout = null;
    _stderr = null;
    _process = null;
    _kitSession = null;
    if (_userStopped) {
      _controller.stop();
      _emit();
      return;
    }
    if (code == 0) {
      _controller.stop();
      _emit();
      return;
    }
    final detail = _stderrLines.isEmpty
        ? 'ffmpeg exited with code $code'
        : _stderrLines.last;
    _handleFailure(runId, detail);
  }

  void _handleFailure(int runId, String message) {
    if (runId != _runId) return;
    final redacted = _redactMessage(message);
    final state = _controller.failed(redacted);
    _emit();
    if (state == BroadcastState.reconnecting) {
      final delay = _controller.nextRetryDelay;
      if (delay != null) {
        unawaited(_retryAfter(runId, delay));
      }
    }
  }

  String _redactMessage(String message) {
    var redacted = message;
    final destination = _destination;
    if (destination != null && destination.isNotEmpty) {
      redacted = redacted.replaceAll(
        destination,
        _maskDestination(destination),
      );
    }
    final streamKey = _streamKey;
    if (streamKey != null && streamKey.isNotEmpty) {
      redacted = redacted.replaceAll(streamKey, '***');
    }
    return Redactor.redact(redacted);
  }

  String _maskDestination(String destination) {
    final uri = Uri.tryParse(destination.trim());
    if (uri == null) return '***';
    final query = <String, String>{
      for (final key in uri.queryParameters.keys) key: '***',
    };
    final segments = uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .map((_) => '***')
        .join('/');
    return uri
        .replace(
          userInfo: uri.userInfo.isEmpty ? '' : '***',
          path: segments.isEmpty ? '' : '/$segments',
          queryParameters: query.isEmpty ? null : query,
        )
        .toString();
  }

  Future<void> _retryAfter(int runId, Duration delay) async {
    await _wait(delay);
    if (runId != _runId || _userStopped) return;
    _controller.retry();
    _starting = true;
    _emit();
    await _run(runId);
  }

  void _emitError(String message) {
    _controller.error(message);
    _emit();
  }

  void _emit() {
    final next = BroadcastStatus(
      state: _controller.state,
      fps: _fps,
      droppedFrames: _droppedFrames,
      bitrateKbps: _bitrateKbps,
      reconnectCount: _controller.attempt,
      lastError: _controller.lastError,
      nextRetryDelay: _controller.nextRetryDelay,
    );
    _current = next;
    if (!_status.isClosed) _status.add(next);
    onStatus?.call(next);
  }

  static Future<Process> _startProcess(String executable, List<String> args) {
    return Process.start(executable, args);
  }

  static Future<void> _defaultWait(Duration delay) =>
      Future<void>.delayed(delay);
}
