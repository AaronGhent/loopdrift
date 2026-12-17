import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/broadcast/broadcast_command_builder.dart';
import 'package:loopdrift/broadcast/broadcast_controller.dart';
import 'package:loopdrift/broadcast/broadcast_service.dart';
import 'package:loopdrift/broadcast/destination.dart';
import 'package:loopdrift/broadcast/program_capture.dart';

class _FakeProcess extends Fake implements Process {
  final _stdout = StreamController<List<int>>();
  final _stderr = StreamController<List<int>>();
  final _exit = Completer<int>();
  final List<ProcessSignal> signals = [];

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  @override
  Stream<List<int>> get stderr => _stderr.stream;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    signals.add(signal);
    if (!_exit.isCompleted) _exit.complete(-15);
    return true;
  }

  void output(String text) => _stdout.add(utf8.encode(text));

  void error(String text) => _stderr.add(utf8.encode(text));

  void exit(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
  }
}

Future<void> _waitFor(bool Function() condition) async {
  for (var index = 0; index < 200; index++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  throw StateError('condition was not met');
}

void main() {
  final inputFile = File(
    '${Directory.systemTemp.path}/loopdrift_broadcast_input.mp4',
  );

  setUpAll(() {
    inputFile.writeAsBytesSync([0, 1, 2, 3]);
  });

  tearDownAll(() {
    if (inputFile.existsSync()) inputFile.deleteSync();
  });

  test('builds a scale, LUT, and progress pipeline', () {
    final args = BroadcastCommandBuilder.ffmpegArgs(
      input: '/media/clip.mp4',
      destinationUrl: 'srt://example.com:9000?streamid=publish:live',
      lutPath: '/tmp/teal:orange.cube',
    );
    expect(args, containsAllInOrder(['-progress', 'pipe:1']));
    expect(args, containsAllInOrder(['-vf', contains('scale=1920:1080')]));
    final filter = args[args.indexOf('-vf') + 1];
    expect(filter, contains(r'lut3d=file=/tmp/teal\\:orange.cube'));
    expect(filter, contains('format=yuv420p'));
    expect(args, containsAllInOrder(['-f', 'mpegts']));
  });

  test('composes presets and keeps keys out of redacted previews', () {
    final url = BroadcastDestinationPreset.resolve(
      preset: BroadcastPreset.mediamtx,
      url: 'rtmp://127.0.0.1:1935/live',
      key: 'loopdrift',
    );
    expect(url, 'rtmp://127.0.0.1:1935/live/loopdrift');
    expect(
      BroadcastDestinationPreset.defaultUrl(BroadcastPreset.twitch),
      startsWith('rtmps://'),
    );
    expect(
      BroadcastDestinationPreset.defaultUrl(BroadcastPreset.youtube),
      startsWith('rtmps://'),
    );
    expect(
      BroadcastDestinationPreset.resolve(
        preset: BroadcastPreset.custom,
        url: 'srt://host:9000?streamid=publish:secret',
        key: 'ignored',
      ),
      'srt://host:9000?streamid=publish:secret',
    );
    expect(
      BroadcastDestination.redact('srt://host:9000?streamid=publish:secret'),
      isNot(contains('secret')),
    );
  });

  test('reports progress, live state, and stops on demand', () async {
    final fake = _FakeProcess();
    final service = BroadcastService(
      starter: (executable, args) async => fake,
      wait: (_) async {},
    );
    addTearDown(service.dispose);

    await service.start(
      inputPath: inputFile.path,
      destinationUrl: 'rtmp://example.com/app/key',
    );
    await _waitFor(() => service.current.state == BroadcastState.starting);
    fake.output(
      'frame=2\nfps=59.9\ndrop_frames=1\nbitrate=6000.5kbits/s\n'
      'out_time_ms=500000\n',
    );
    await _waitFor(() => service.current.state == BroadcastState.live);
    await _waitFor(() => service.current.droppedFrames == 1);
    expect(service.current.fps, 59.9);
    expect(service.current.droppedFrames, 1);
    expect(service.current.bitrateKbps, 6000.5);

    await service.stop();
    expect(service.current.state, BroadcastState.stopped);
    expect(fake.signals, isNotEmpty);
  });

  test('retries with backoff and errors after five retries', () async {
    final delays = <Duration>[];
    var starts = 0;
    late BroadcastService service;
    service = BroadcastService(
      wait: (delay) async {
        delays.add(delay);
      },
      starter: (executable, args) async {
        starts++;
        final fake = _FakeProcess();
        scheduleMicrotask(() {
          fake.error('Connection refused for rtmp://example.com/app/secretkey');
          fake.exit(1);
        });
        return fake;
      },
    );
    addTearDown(service.dispose);

    await service.start(
      inputPath: inputFile.path,
      destinationUrl: 'rtmp://example.com/app/secretkey',
      streamKey: 'secretkey',
    );
    await _waitFor(() => service.current.state == BroadcastState.error);

    expect(starts, 6);
    expect(delays, [
      const Duration(seconds: 1),
      const Duration(seconds: 2),
      const Duration(seconds: 4),
      const Duration(seconds: 8),
      const Duration(seconds: 15),
    ]);
    expect(service.current.reconnectCount, 5);
    expect(service.current.lastError, isNot(contains('secretkey')));
  });

  test('builds platform program capture inputs', () {
    final linux = ProgramCaptureCommandBuilder.ffmpegArgs(
      destinationUrl: 'rtmp://127.0.0.1:1935/live/program',
      display: ':0.0',
      settings: const BroadcastEncoderSettings(
        width: 1280,
        height: 720,
        fps: 30,
        bitrateKbps: 2000,
      ),
      offsetX: 20,
      offsetY: 40,
      platform: 'linux',
    );
    expect(linux, containsAllInOrder(['-f', 'x11grab']));
    expect(linux, contains(':0.0+20,40'));
    expect(linux, contains('1280x720'));
    expect(linux, containsAllInOrder(['-f', 'flv']));

    final windows = ProgramCaptureCommandBuilder.ffmpegArgs(
      destinationUrl: 'rtmp://example.com/app/key',
      display: ':0.0',
      platform: 'windows',
    );
    expect(windows, containsAllInOrder(['-f', 'gdigrab', '-i', 'desktop']));

    final macos = ProgramCaptureCommandBuilder.ffmpegArgs(
      destinationUrl: 'srt://example.com:9000?streamid=publish:program',
      display: ':0.0',
      platform: 'macos',
    );
    expect(macos, containsAllInOrder(['-f', 'avfoundation']));
    expect(macos, containsAllInOrder(['-f', 'mpegts']));
  });

  test('program capture reports live progress and stops', () async {
    final fake = _FakeProcess();
    final service = BroadcastService(
      starter: (executable, args) async => fake,
      wait: (_) async {},
    );
    addTearDown(service.dispose);

    await service.startProgram(
      destinationUrl: 'rtmp://example.com/app/key',
      display: ':0.0',
    );
    await _waitFor(() => service.current.state == BroadcastState.starting);
    fake.output('frame=3\nfps=60\ndrop_frames=0\nbitrate=5000kbits/s\n');
    await _waitFor(() => service.current.state == BroadcastState.live);
    expect(service.current.fps, 60);
    expect(service.current.bitrateKbps, 5000);
    await service.stop();
    expect(service.current.state, BroadcastState.stopped);
  });

  test('rejects an invalid destination before starting ffmpeg', () async {
    var starts = 0;
    final service = BroadcastService(
      starter: (executable, args) async {
        starts++;
        return _FakeProcess();
      },
      wait: (_) async {},
    );
    addTearDown(service.dispose);

    await expectLater(
      service.start(
        inputPath: inputFile.path,
        destinationUrl: 'https://example.com/app',
      ),
      throwsArgumentError,
    );
    expect(starts, 0);
    expect(service.current.state, BroadcastState.error);
  });
}
