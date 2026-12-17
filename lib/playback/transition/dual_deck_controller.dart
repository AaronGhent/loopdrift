enum PreloadPolicy { always, nearEnd, off }

class PreloadDecider {
  const PreloadDecider._();

  static const Duration defaultNearEndThreshold = Duration(seconds: 15);

  static bool shouldPreload({
    required PreloadPolicy policy,
    required Duration remaining,
    Duration nearEndThreshold = defaultNearEndThreshold,
    bool decoderConstrained = false,
  }) {
    if (decoderConstrained) return false;
    return switch (policy) {
      PreloadPolicy.always => true,
      PreloadPolicy.nearEnd => remaining <= nearEndThreshold,
      PreloadPolicy.off => false,
    };
  }
}

enum TransitionMode { cut, crossfade }

class TransitionPolicy {
  const TransitionPolicy._();

  static TransitionMode modeFor({
    required bool currentIsHdr,
    required bool nextIsHdr,
    required bool forceSdr,
  }) {
    if (forceSdr) return TransitionMode.crossfade;
    if (currentIsHdr || nextIsHdr) return TransitionMode.cut;
    return TransitionMode.crossfade;
  }
}

enum DeckStatus { idle, loading, ready, playing, failed }

class Deck {
  DeckStatus status = DeckStatus.idle;
  String? clipId;

  bool get isReady =>
      status == DeckStatus.ready || status == DeckStatus.playing;
}

class DualDeckController {
  DualDeckController({
    this.preloadPolicy = PreloadPolicy.always,
    this.crossfadeDuration = const Duration(milliseconds: 500),
  });

  final PreloadPolicy preloadPolicy;
  final Duration crossfadeDuration;

  Deck active = Deck();
  Deck standby = Deck();

  TransitionMode get lastMode => _lastMode;
  TransitionMode _lastMode = TransitionMode.cut;

  void start({required String clipId}) {
    active
      ..clipId = clipId
      ..status = DeckStatus.playing;
    standby = Deck();
  }

  void preload({required String clipId}) {
    standby
      ..clipId = clipId
      ..status = DeckStatus.loading;
  }

  void markReady(String clipId) {
    if (standby.clipId == clipId) standby.status = DeckStatus.ready;
  }

  void markFailed(String clipId) {
    if (standby.clipId == clipId) standby.status = DeckStatus.failed;
  }

  bool get canAdvance => standby.isReady;

  TransitionMode modeFor({
    required bool currentIsHdr,
    required bool nextIsHdr,
    required bool forceSdr,
  }) {
    _lastMode = TransitionPolicy.modeFor(
      currentIsHdr: currentIsHdr,
      nextIsHdr: nextIsHdr,
      forceSdr: forceSdr,
    );
    return _lastMode;
  }

  void advance() {
    if (!canAdvance) {
      throw StateError('The standby deck is not ready.');
    }
    active = standby;
    active.status = DeckStatus.playing;
    standby = Deck();
  }
}
