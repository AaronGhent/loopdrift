import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/transition/dual_deck_controller.dart';

void main() {
  group('PreloadDecider', () {
    test('always preloads unless the decoder is constrained', () {
      expect(
        PreloadDecider.shouldPreload(
          policy: PreloadPolicy.always,
          remaining: const Duration(minutes: 5),
        ),
        isTrue,
      );
      expect(
        PreloadDecider.shouldPreload(
          policy: PreloadPolicy.always,
          remaining: const Duration(minutes: 5),
          decoderConstrained: true,
        ),
        isFalse,
      );
    });

    test('near-end waits for the threshold', () {
      expect(
        PreloadDecider.shouldPreload(
          policy: PreloadPolicy.nearEnd,
          remaining: const Duration(seconds: 20),
        ),
        isFalse,
      );
      expect(
        PreloadDecider.shouldPreload(
          policy: PreloadPolicy.nearEnd,
          remaining: const Duration(seconds: 15),
        ),
        isTrue,
      );
    });

    test('off never preloads', () {
      expect(
        PreloadDecider.shouldPreload(
          policy: PreloadPolicy.off,
          remaining: Duration.zero,
        ),
        isFalse,
      );
    });
  });

  group('TransitionPolicy', () {
    test('SDR to SDR crossfades', () {
      expect(
        TransitionPolicy.modeFor(
          currentIsHdr: false,
          nextIsHdr: false,
          forceSdr: false,
        ),
        TransitionMode.crossfade,
      );
    });

    test('HDR cuts unless Force SDR is on', () {
      expect(
        TransitionPolicy.modeFor(
          currentIsHdr: true,
          nextIsHdr: false,
          forceSdr: false,
        ),
        TransitionMode.cut,
      );
      expect(
        TransitionPolicy.modeFor(
          currentIsHdr: false,
          nextIsHdr: true,
          forceSdr: false,
        ),
        TransitionMode.cut,
      );
      expect(
        TransitionPolicy.modeFor(
          currentIsHdr: true,
          nextIsHdr: true,
          forceSdr: true,
        ),
        TransitionMode.crossfade,
      );
    });
  });

  group('DualDeckController', () {
    test('advances only after the standby deck is ready', () {
      final controller = DualDeckController()..start(clipId: 'a');

      controller.preload(clipId: 'b');
      expect(controller.canAdvance, isFalse);
      expect(() => controller.advance(), throwsStateError);

      controller.markReady('b');
      expect(controller.canAdvance, isTrue);

      controller.advance();
      expect(controller.active.clipId, 'b');
      expect(controller.active.status, DeckStatus.playing);
      expect(controller.standby.clipId, isNull);
    });

    test('a failed preload does not become advanceable', () {
      final controller = DualDeckController()..start(clipId: 'a');

      controller.preload(clipId: 'b');
      controller.markFailed('b');

      expect(controller.canAdvance, isFalse);
      expect(controller.standby.status, DeckStatus.failed);
    });

    test('modeFor returns the policy result', () {
      final controller = DualDeckController();

      expect(
        controller.modeFor(
          currentIsHdr: true,
          nextIsHdr: false,
          forceSdr: false,
        ),
        TransitionMode.cut,
      );
      expect(
        controller.modeFor(
          currentIsHdr: false,
          nextIsHdr: false,
          forceSdr: false,
        ),
        TransitionMode.crossfade,
      );
    });
  });
}
