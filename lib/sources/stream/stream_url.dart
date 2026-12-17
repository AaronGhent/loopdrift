enum StreamValidationError { empty, malformed, unsupportedScheme, credentials }

enum RtspTransport { auto, tcp, udp }

class StreamValidationResult {
  const StreamValidationResult.valid(this.uri) : error = null;
  const StreamValidationResult.invalid(this.error) : uri = null;

  final Uri? uri;
  final StreamValidationError? error;

  bool get isValid => uri != null;
}

class StreamUrl {
  const StreamUrl._();

  static const Set<String> supportedSchemes = {'http', 'https', 'rtsp'};

  static StreamValidationResult validate(String input) {
    final value = input.trim();
    if (value.isEmpty) {
      return const StreamValidationResult.invalid(StreamValidationError.empty);
    }

    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme.isEmpty || uri.host.isEmpty) {
      return const StreamValidationResult.invalid(
        StreamValidationError.malformed,
      );
    }

    if (!supportedSchemes.contains(uri.scheme.toLowerCase())) {
      return const StreamValidationResult.invalid(
        StreamValidationError.unsupportedScheme,
      );
    }

    if (uri.userInfo.isNotEmpty) {
      return const StreamValidationResult.invalid(
        StreamValidationError.credentials,
      );
    }

    return StreamValidationResult.valid(uri);
  }
}

class StreamLocator {
  const StreamLocator._();

  static bool isStream(String locator) {
    final scheme = Uri.tryParse(locator)?.scheme.toLowerCase();
    return scheme == 'http' || scheme == 'https' || scheme == 'rtsp';
  }

  static String? mimeTypeFor(String locator) {
    final path = Uri.tryParse(locator)?.path.toLowerCase() ?? '';
    if (path.endsWith('.mpd')) return 'application/dash+xml';
    if (path.endsWith('.m3u8')) return 'application/x-mpegURL';
    return null;
  }
}

class StreamPlaybackOptions {
  const StreamPlaybackOptions({
    required this.uri,
    this.referer,
    this.userAgent,
    this.rtspTransport = RtspTransport.auto,
  });

  final Uri uri;
  final String? referer;
  final String? userAgent;
  final RtspTransport rtspTransport;

  Map<String, String> toHttpHeaders() {
    return {
      if (referer != null && referer!.isNotEmpty) 'Referer': referer!,
      if (userAgent != null && userAgent!.isNotEmpty) 'User-Agent': userAgent!,
    };
  }

  Map<String, String> toMpvOptions() {
    final headers = <String>[
      if (referer != null && referer!.isNotEmpty) 'Referer: $referer',
      if (userAgent != null && userAgent!.isNotEmpty) 'User-Agent: $userAgent',
    ];

    return {
      'ytdl': 'no',
      if (headers.isNotEmpty) 'http-header-fields': headers.join(','),
      if (uri.scheme.toLowerCase() == 'rtsp')
        'rtsp-transport': rtspTransport.name,
    };
  }
}
