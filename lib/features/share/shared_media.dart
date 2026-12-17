import 'package:flutter/services.dart';

import '../../playback/session/playback_session.dart';

class SharedMedia {
  const SharedMedia({
    required this.uri,
    required this.name,
    this.mimeType,
    this.sizeBytes = 0,
    this.durationMs = 0,
  });

  final String uri;
  final String name;
  final String? mimeType;
  final int sizeBytes;
  final int durationMs;

  PlaybackClip toPlaybackClip() {
    return PlaybackClip(
      key: 'share:$uri',
      locator: uri,
      name: name,
      relativePath: name,
      savePosition: false,
    );
  }

  factory SharedMedia.fromMap(Map<Object?, Object?> map) {
    final uri = map['uri'] as String? ?? '';
    final rawName = map['name'] as String? ?? '';
    return SharedMedia(
      uri: uri,
      name: rawName.isEmpty ? 'Shared video' : rawName,
      mimeType: map['mimeType'] as String?,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class SharedMediaInbox {
  SharedMediaInbox({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('nz.aghent.loopdrift/share');

  final MethodChannel _channel;
  void Function(SharedMedia media)? _onMedia;
  bool _listening = false;

  void listen(void Function(SharedMedia media) onMedia) {
    _onMedia = onMedia;
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'sharedMedia') return;
      final args = call.arguments;
      if (args is! Map<Object?, Object?>) return;
      final media = SharedMedia.fromMap(args);
      if (media.uri.isEmpty) return;
      _onMedia?.call(media);
    });
  }

  Future<SharedMedia?> takePending() async {
    try {
      final map = await _channel.invokeMapMethod<Object?, Object?>(
        'takePending',
      );
      if (map == null) return null;
      final media = SharedMedia.fromMap(map);
      return media.uri.isEmpty ? null : media;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  void dispose() {
    _listening = false;
    _onMedia = null;
    _channel.setMethodCallHandler(null);
  }
}
