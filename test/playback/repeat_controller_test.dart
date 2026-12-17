import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/repeat/repeat_controller.dart';

void main() {
  test('maps repeat counts to mpv loop-file values', () {
    const expected = {
      1: 'no',
      2: '1',
      3: '2',
      RepeatController.infinite: 'inf',
    };

    for (final entry in expected.entries) {
      expect(RepeatController.mpvLoopFile(entry.key), entry.value);
    }
  });

  test('rejects zero and other unsupported counts', () {
    expect(() => RepeatController.mpvLoopFile(0), throwsArgumentError);
    expect(() => RepeatController.mpvLoopFile(4), isNot(throwsA(anything)));
  });

  test('remaining plays stops at zero', () {
    expect(
      RepeatController.remainingPlays(repeatCount: 3, completedPlays: 0),
      3,
    );
    expect(
      RepeatController.remainingPlays(repeatCount: 3, completedPlays: 2),
      1,
    );
    expect(
      RepeatController.remainingPlays(repeatCount: 3, completedPlays: 3),
      0,
    );
    expect(
      RepeatController.remainingPlays(repeatCount: 3, completedPlays: 9),
      0,
    );
    expect(
      RepeatController.remainingPlays(
        repeatCount: RepeatController.infinite,
        completedPlays: 99,
      ),
      isNull,
    );
  });
}
