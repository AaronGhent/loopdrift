import 'package:media_kit/media_kit.dart';

import '../session/playback_session.dart';

class MediaKitPlaybackBackend implements PlaybackBackend {
  MediaKitPlaybackBackend(this.player);

  final Player player;

  @override
  Future<void> load(
    PlaybackClip clip, {
    required int startPositionMs,
    required String loopFile,
  }) async {
    for (final entry in clip.mpvOptions.entries) {
      await _setProperty(entry.key, entry.value);
    }
    await _setLoopFile(loopFile);
    await player.open(Media(clip.locator), play: false);
    if (startPositionMs > 0) {
      await player.seek(Duration(milliseconds: startPositionMs));
    }
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> stop() => player.stop();

  @override
  Future<void> seek(int positionMs) {
    return player.seek(Duration(milliseconds: positionMs));
  }

  @override
  Future<void> setLoopFile(String loopFile) => _setLoopFile(loopFile);

  Future<void> _setLoopFile(String loopFile) {
    return _setProperty('loop-file', loopFile);
  }

  Future<void> _setProperty(String key, String value) async {
    final platform = player.platform;
    if (platform is NativePlayer) {
      await platform.setProperty(key, value);
    }
  }
}
