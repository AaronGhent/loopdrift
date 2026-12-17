import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../playback/session/playback_session.dart';
import '../../sources/stream/stream_url.dart';
import '../player/player_screen.dart';
import '../transition/native_single_player_screen.dart';

class StreamScreen extends StatefulWidget {
  const StreamScreen({super.key});

  @override
  State<StreamScreen> createState() => _StreamScreenState();
}

class _StreamScreenState extends State<StreamScreen> {
  final TextEditingController _url = TextEditingController();
  final TextEditingController _referer = TextEditingController();
  final TextEditingController _userAgent = TextEditingController();
  RtspTransport _transport = RtspTransport.auto;
  bool _live = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _referer.dispose();
    _userAgent.dispose();
    super.dispose();
  }

  void _play() {
    final result = StreamUrl.validate(_url.text);
    if (!result.isValid) {
      setState(() => _error = _message(result.error));
      return;
    }
    final uri = result.uri!;
    final options = StreamPlaybackOptions(
      uri: uri,
      referer: _referer.text.trim().isEmpty ? null : _referer.text.trim(),
      userAgent: _userAgent.text.trim().isEmpty ? null : _userAgent.text.trim(),
      rtspTransport: _transport,
    );
    final isLive = _live || uri.scheme.toLowerCase() == 'rtsp';
    final clip = PlaybackClip(
      key: uri.toString(),
      locator: uri.toString(),
      name: _nameFor(uri),
      relativePath: uri.toString(),
      isLive: isLive,
      savePosition: false,
      mpvOptions: options.toMpvOptions(),
      httpHeaders: options.toHttpHeaders(),
    );
    setState(() => _error = null);
    final useNative = Platform.isAndroid && uri.scheme.toLowerCase() != 'rtsp';
    final screen = useNative
        ? NativeSinglePlayerScreen(clip: clip)
        : PlayerScreen(clips: [clip]);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  String _nameFor(Uri uri) {
    final segments = uri.pathSegments.where((segment) => segment.isNotEmpty);
    final last = segments.isEmpty ? null : segments.last;
    if (last == null) return uri.host;
    return '${uri.host}/$last';
  }

  String _message(StreamValidationError? error) {
    return switch (error) {
      StreamValidationError.empty => 'Enter a URL.',
      StreamValidationError.malformed => 'Enter a valid URL with a host.',
      StreamValidationError.unsupportedScheme => 'Use HTTP, HTTPS, or RTSP.',
      StreamValidationError.credentials => 'Remove credentials from the URL.',
      null => 'Invalid URL.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Streams')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _url,
            decoration: const InputDecoration(
              labelText: 'Stream URL',
              hintText: 'https://example.com/live.m3u8',
            ),
            keyboardType: TextInputType.url,
            onSubmitted: (_) => _play(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _referer,
            decoration: const InputDecoration(labelText: 'Referer (optional)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _userAgent,
            decoration: const InputDecoration(
              labelText: 'User-Agent (optional)',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Live stream'),
            subtitle: const Text('Hides seek, resume, and repeat'),
            value: _live,
            onChanged: (value) => setState(() => _live = value),
          ),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'RTSP transport'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<RtspTransport>(
                value: _transport,
                isExpanded: true,
                items: [
                  for (final transport in RtspTransport.values)
                    DropdownMenuItem(
                      value: transport,
                      child: Text(transport.name),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _transport = value ?? RtspTransport.auto);
                },
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _play,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Play stream'),
          ),
        ],
      ),
    );
  }
}
