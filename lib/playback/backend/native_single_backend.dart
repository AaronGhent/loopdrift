import 'package:flutter/services.dart';

import '../../sources/stream/stream_url.dart';
import '../session/playback_session.dart';

class NativeSingleBackend implements PlaybackBackend {
  NativeSingleBackend(this.channel);

  final MethodChannel channel;

  @override
  Future<void> load(
    PlaybackClip clip, {
    required int startPositionMs,
    required String loopFile,
  }) async {
    await channel.invokeMethod('prepare', {
      'index': 0,
      'uri': clip.locator,
      'preferSoftware': false,
      'visible': true,
      'preloadOnly': false,
      'startPositionMs': startPositionMs,
      'headers': clip.httpHeaders,
      'mimeType': StreamLocator.mimeTypeFor(clip.locator),
    });
    await setLoopFile(loopFile);
  }

  @override
  Future<void> play() => channel.invokeMethod('play', {'index': 0});

  @override
  Future<void> stop() => channel.invokeMethod('pause', {'index': 0});

  @override
  Future<void> seek(int positionMs) {
    return channel.invokeMethod('seek', {'index': 0, 'positionMs': positionMs});
  }

  @override
  Future<void> setLoopFile(String loopFile) {
    return channel.invokeMethod('setRepeat', {'repeat': loopFile != 'no'});
  }
}
