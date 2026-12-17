import 'package:flutter/services.dart';

import '../../sources/stream/stream_url.dart';
import '../session/playback_session.dart';

class Media3HdrBackend implements PlaybackBackend {
  Media3HdrBackend(this.channel);

  final MethodChannel channel;

  @override
  Future<void> load(
    PlaybackClip clip, {
    required int startPositionMs,
    required String loopFile,
  }) async {
    await channel.invokeMethod('prepare', {
      'uri': clip.locator,
      'startPositionMs': startPositionMs,
      'headers': clip.httpHeaders,
      'mimeType': StreamLocator.mimeTypeFor(clip.locator),
    });
    await setLoopFile(loopFile);
  }

  @override
  Future<void> play() => channel.invokeMethod('play');

  @override
  Future<void> stop() => channel.invokeMethod('stop');

  @override
  Future<void> seek(int positionMs) {
    return channel.invokeMethod('seek', {'positionMs': positionMs});
  }

  @override
  Future<void> setLoopFile(String loopFile) {
    int repeatCount;
    if (loopFile == 'inf') {
      repeatCount = -1;
    } else if (loopFile == 'no') {
      repeatCount = 1;
    } else {
      repeatCount = (int.tryParse(loopFile) ?? 0) + 1;
    }
    return channel.invokeMethod('setRepeat', {'repeatCount': repeatCount});
  }
}
