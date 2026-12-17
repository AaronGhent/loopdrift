class RepeatController {
  const RepeatController._();

  static const int infinite = -1;
  static const List<int> presets = [1, 2, 3, infinite];

  static String mpvLoopFile(int repeatCount) {
    if (repeatCount == infinite) return 'inf';
    if (repeatCount < 1) {
      throw ArgumentError.value(
        repeatCount,
        'repeatCount',
        'must be 1, 2, 3, or infinite',
      );
    }
    return repeatCount == 1 ? 'no' : '${repeatCount - 1}';
  }

  static int? remainingPlays({
    required int repeatCount,
    required int completedPlays,
  }) {
    if (repeatCount == infinite) return null;
    if (repeatCount < 1) {
      throw ArgumentError.value(
        repeatCount,
        'repeatCount',
        'must be 1, 2, 3, or infinite',
      );
    }
    final remaining = repeatCount - completedPlays;
    return remaining < 0 ? 0 : remaining;
  }
}
