enum ResumeDecision { resume, startOver }

class ResumePolicy {
  const ResumePolicy._();

  static const int startGuardMs = 5000;
  static const int endGuardMs = 10000;

  static ResumeDecision decide({
    required int positionMs,
    required int durationMs,
    required bool isLive,
    required bool firstPlay,
    int? savedSizeBytes,
    int? currentSizeBytes,
    int? savedMtimeMs,
    int? currentMtimeMs,
  }) {
    if (!firstPlay || isLive) return ResumeDecision.startOver;
    if (positionMs < startGuardMs) return ResumeDecision.startOver;
    if (durationMs > 0 && positionMs >= durationMs - endGuardMs) {
      return ResumeDecision.startOver;
    }
    if (savedSizeBytes != null &&
        currentSizeBytes != null &&
        savedSizeBytes != currentSizeBytes) {
      return ResumeDecision.startOver;
    }
    if (savedMtimeMs != null &&
        currentMtimeMs != null &&
        savedMtimeMs != currentMtimeMs) {
      return ResumeDecision.startOver;
    }
    return ResumeDecision.resume;
  }
}
