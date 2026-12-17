enum BroadcastProtocol { rtmp, rtmps, srt }

class BroadcastDestination {
  const BroadcastDestination._();

  static const Set<String> secretQueryKeys = {
    'key',
    'stream',
    'streamid',
    'passphrase',
    'password',
    'token',
  };

  static BroadcastProtocol? protocolFor(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;
    return switch (uri.scheme.toLowerCase()) {
      'rtmp' => BroadcastProtocol.rtmp,
      'rtmps' => BroadcastProtocol.rtmps,
      'srt' => BroadcastProtocol.srt,
      _ => null,
    };
  }

  static String? validate(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) {
      return 'Enter a valid destination URL.';
    }
    if (protocolFor(url) == null) {
      return 'Use RTMP, RTMPS, or SRT.';
    }
    return null;
  }

  static String redact(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return url;

    final query = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      query[key] = secretQueryKeys.contains(key.toLowerCase()) ? '***' : value;
    });

    return uri
        .replace(
          userInfo: uri.userInfo.isEmpty ? '' : '***',
          queryParameters: query.isEmpty ? null : query,
        )
        .toString();
  }
}

enum BroadcastPreset { mediamtx, twitch, youtube, custom }

class BroadcastDestinationPreset {
  const BroadcastDestinationPreset._();

  static String defaultUrl(BroadcastPreset preset) {
    return switch (preset) {
      BroadcastPreset.mediamtx => 'rtmp://127.0.0.1:1935/live',
      BroadcastPreset.twitch => 'rtmps://live.twitch.tv:443/app',
      BroadcastPreset.youtube => 'rtmps://a.rtmp.youtube.com:443/live2',
      BroadcastPreset.custom => '',
    };
  }

  static String resolve({
    required BroadcastPreset preset,
    required String url,
    required String key,
  }) {
    final base = url.trim();
    if (preset == BroadcastPreset.custom) return base;
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) return base;
    final separator = base.endsWith('/') ? '' : '/';
    return '$base$separator$trimmedKey';
  }

  static String redact({
    required BroadcastPreset preset,
    required String url,
    required String key,
  }) {
    final resolved = resolve(preset: preset, url: url, key: key);
    var masked = BroadcastDestination.redact(resolved);
    final trimmedKey = key.trim();
    if (preset != BroadcastPreset.custom && trimmedKey.isNotEmpty) {
      masked = masked.replaceAll(trimmedKey, '***');
    }
    return masked;
  }
}
