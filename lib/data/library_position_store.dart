import '../playback/queue/queue_builder.dart';
import '../playback/session/playback_session.dart';
import 'library_repository.dart';

class LibraryPositionStore implements PlaybackPositionStore {
  LibraryPositionStore(this.repository);

  final LibraryRepository repository;

  @override
  Future<SavedPosition?> positionFor(String clipKey) async {
    final position = await repository.positionFor(clipKey);
    if (position == null) return null;
    return SavedPosition(
      positionMs: position.positionMs,
      durationMs: position.durationMs,
    );
  }

  @override
  Future<void> savePosition({
    required String clipKey,
    required int positionMs,
    required int durationMs,
  }) async {
    try {
      await repository.savePosition(
        clipKey: clipKey,
        positionMs: positionMs,
        durationMs: durationMs,
      );
    } on Exception {
      // Test and stream clips may not exist in the clips table.
    }
  }

  @override
  Future<void> saveQueueSnapshot({
    required List<String> clipKeys,
    required int currentIndex,
    required QueueMode mode,
    required int repeatCount,
  }) {
    return repository.saveQueueSnapshot(
      clipKeys: clipKeys,
      currentIndex: currentIndex,
      mode: mode,
      repeatCount: repeatCount,
    );
  }
}
