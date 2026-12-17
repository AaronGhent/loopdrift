import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../broadcast/broadcast_controller.dart';
import '../../broadcast/broadcast_service.dart';
import '../../broadcast/destination.dart';
import '../../data/database_provider.dart';
import '../../luts/lut_service.dart';

class BroadcastScreen extends ConsumerStatefulWidget {
  const BroadcastScreen({super.key});

  @override
  ConsumerState<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends ConsumerState<BroadcastScreen> {
  final _clip = TextEditingController();
  final _url = TextEditingController(
    text: BroadcastDestinationPreset.defaultUrl(BroadcastPreset.mediamtx),
  );
  final _key = TextEditingController(text: 'loopdrift');
  BroadcastPreset _preset = BroadcastPreset.mediamtx;
  BroadcastService? _service;
  StreamSubscription<BroadcastStatus>? _subscription;
  BroadcastStatus _status = const BroadcastStatus(
    state: BroadcastState.idle,
    fps: 0,
    droppedFrames: 0,
    bitrateKbps: 0,
    reconnectCount: 0,
  );
  List<LutOption> _luts = const [];
  LutOption? _lut;
  double _intensity = LutService.defaultIntensity;
  String? _message;
  bool _busy = false;
  bool _programCapture = false;
  bool get _desktop =>
      Platform.isLinux || Platform.isMacOS || Platform.isWindows;

  String get _encoderNote {
    if (Platform.isAndroid) {
      return 'Hardware encode (MediaCodec) with FFmpegKit. SDR only.';
    }
    if (Platform.isIOS) {
      return 'Hardware encode (VideoToolbox) with FFmpegKit. SDR only.';
    }
    return 'Software encode (FFmpeg libx264). Hardware encode is not available on this backend.';
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadLuts());
  }

  Future<void> _loadLuts() async {
    final service = LutService(repository: ref.read(libraryRepositoryProvider));
    final options = await service.available();
    final selection = await service.loadSelection();
    if (!mounted) return;
    setState(() {
      _luts = options;
      _intensity = selection.intensity;
      for (final option in options) {
        if (option.id == selection.option?.id) {
          _lut = option;
          break;
        }
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    unawaited(_service?.dispose());
    _clip.dispose();
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  void _selectPreset(BroadcastPreset? preset) {
    if (preset == null) return;
    setState(() {
      _preset = preset;
      if (preset != BroadcastPreset.custom) {
        _url.text = BroadcastDestinationPreset.defaultUrl(preset);
      }
    });
  }

  Future<void> _pickClip() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Video',
          extensions: ['mp4', 'mkv', 'mov', 'm4v', 'webm', 'ts'],
        ),
      ],
    );
    if (file == null || !mounted) return;
    setState(() => _clip.text = file.path);
  }

  Future<void> _useLibraryClip() async {
    final repository = ref.read(libraryRepositoryProvider);
    final sources = await repository.sources();
    for (final source in sources) {
      final clips = await repository.clipsForSource(source.id);
      for (final clip in clips) {
        final local =
            clip.locator.startsWith('/') ||
            clip.locator.startsWith('file://') ||
            (Platform.isWindows && clip.locator.contains(':\\'));
        if (!local) continue;
        if (!mounted) return;
        setState(() {
          _clip.text = clip.locator.startsWith('file://')
              ? Uri.parse(clip.locator).toFilePath()
              : clip.locator;
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() => _message = 'No local library clip found.');
  }

  Future<void> _start() async {
    if (_busy) return;
    final destination = BroadcastDestinationPreset.resolve(
      preset: _preset,
      url: _url.text,
      key: _preset == BroadcastPreset.custom ? '' : _key.text,
    );
    final validation = BroadcastDestination.validate(destination);
    if (validation != null) {
      setState(() => _message = validation);
      return;
    }
    if (!_programCapture && _clip.text.trim().isEmpty) {
      setState(() => _message = 'Choose a clip to broadcast.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      String? lutPath;
      final option = _programCapture ? null : _lut;
      if (option != null) {
        final service = LutService(
          repository: ref.read(libraryRepositoryProvider),
        );
        final file = await service.blendedFile(option, _intensity);
        lutPath = file.path;
      }
      final service = BroadcastService();
      _service = service;
      await _subscription?.cancel();
      _subscription = service.stream.listen((status) {
        if (mounted) setState(() => _status = status);
      });
      if (_programCapture) {
        await service.startProgram(
          destinationUrl: destination,
          display: Platform.environment['DISPLAY'] ?? ':0.0',
          streamKey: _preset == BroadcastPreset.custom ? null : _key.text,
        );
      } else {
        await service.start(
          inputPath: _clip.text.trim(),
          destinationUrl: destination,
          lutPath: lutPath,
          streamKey: _preset == BroadcastPreset.custom ? null : _key.text,
        );
      }
      if (mounted) {
        setState(() {
          _message = 'Broadcast starting.';
          if (_preset != BroadcastPreset.custom) _key.clear();
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Broadcast failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    await _service?.stop();
    if (mounted) setState(() => _message = 'Broadcast stopped.');
  }

  @override
  Widget build(BuildContext context) {
    final active =
        _status.state == BroadcastState.starting ||
        _status.state == BroadcastState.live ||
        _status.state == BroadcastState.reconnecting;
    final destinationPreview = BroadcastDestinationPreset.redact(
      preset: _preset,
      url: _url.text,
      key: _preset == BroadcastPreset.custom ? '' : _key.text,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Broadcast')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(_encoderNote),
          const SizedBox(height: 4),
          const Text('Target: 1920x1080, 60 fps, 6000 kbps, 2 s keyframe.'),
          if (_desktop)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _programCapture,
              onChanged: _busy
                  ? null
                  : (value) => setState(() {
                      _programCapture = value ?? false;
                    }),
              title: const Text('Program capture (desktop display)'),
              subtitle: const Text(
                'Experimental, desktop only. In the Linux test the video '
                'layer was not captured.',
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _clip,
                  decoration: const InputDecoration(labelText: 'Clip path'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _busy ? null : _pickClip,
                child: const Text('Choose'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _busy ? null : _useLibraryClip,
                child: const Text('Library clip'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<BroadcastPreset>(
            initialValue: _preset,
            decoration: const InputDecoration(labelText: 'Destination'),
            items: [
              for (final preset in BroadcastPreset.values)
                DropdownMenuItem(
                  value: preset,
                  child: Text(switch (preset) {
                    BroadcastPreset.mediamtx => 'MediaMTX',
                    BroadcastPreset.twitch => 'Twitch',
                    BroadcastPreset.youtube => 'YouTube',
                    BroadcastPreset.custom => 'Custom URL',
                  }),
                ),
            ],
            onChanged: _busy ? null : _selectPreset,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _url,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'URL',
              hintText: 'rtmp://, rtmps://, or srt://',
            ),
          ),
          if (_preset != BroadcastPreset.custom) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _key,
              obscureText: true,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Stream key',
                helperText: 'Not saved. Enter it before each start.',
              ),
            ),
          ],
          if (destinationPreview.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Destination: $destinationPreview'),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<LutOption?>(
            initialValue: _lut,
            decoration: const InputDecoration(labelText: 'LUT'),
            items: [
              const DropdownMenuItem<LutOption?>(
                value: null,
                child: Text('None'),
              ),
              for (final lut in _luts)
                DropdownMenuItem<LutOption?>(value: lut, child: Text(lut.name)),
            ],
            onChanged: _busy ? null : (value) => setState(() => _lut = value),
          ),
          if (_lut != null) ...[
            const SizedBox(height: 8),
            Text('LUT intensity ${(_intensity * 100).round()}%'),
            Slider(
              value: _intensity,
              min: 0,
              max: 1,
              divisions: 20,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _intensity = value),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton(
                onPressed: _busy || active ? null : _start,
                child: const Text('Start broadcast'),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: active ? _stop : null,
                child: const Text('Stop'),
              ),
            ],
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_message!),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('State: ${_status.state.name}'),
                  Text(
                    'Bitrate ${_status.bitrateKbps.toStringAsFixed(0)} kbps, '
                    'fps ${_status.fps.toStringAsFixed(1)}, '
                    'dropped ${_status.droppedFrames}, '
                    'reconnects ${_status.reconnectCount}',
                  ),
                  if (_status.nextRetryDelay != null)
                    Text('Next retry in ${_status.nextRetryDelay!.inSeconds}s'),
                  if (_status.lastError != null)
                    Text('Last error: ${_status.lastError}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
