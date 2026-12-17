import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/playback/resume/resume_policy.dart';

void main() {
  ResumeDecision decide({
    int positionMs = 60000,
    int durationMs = 600000,
    bool isLive = false,
    bool firstPlay = true,
    int? savedSizeBytes,
    int? currentSizeBytes,
    int? savedMtimeMs,
    int? currentMtimeMs,
  }) {
    return ResumePolicy.decide(
      positionMs: positionMs,
      durationMs: durationMs,
      isLive: isLive,
      firstPlay: firstPlay,
      savedSizeBytes: savedSizeBytes,
      currentSizeBytes: currentSizeBytes,
      savedMtimeMs: savedMtimeMs,
      currentMtimeMs: currentMtimeMs,
    );
  }

  test('resumes a normal saved position on the first play', () {
    expect(decide(), ResumeDecision.resume);
  });

  test('starts over for live streams', () {
    expect(decide(isLive: true), ResumeDecision.startOver);
  });

  test('starts over for repeat loops after the first play', () {
    expect(decide(firstPlay: false), ResumeDecision.startOver);
  });

  test('starts over near the beginning', () {
    expect(decide(positionMs: 4999), ResumeDecision.startOver);
    expect(decide(positionMs: 5000), ResumeDecision.resume);
  });

  test('starts over near the end', () {
    expect(
      decide(positionMs: 590000, durationMs: 600000),
      ResumeDecision.startOver,
    );
    expect(
      decide(positionMs: 589999, durationMs: 600000),
      ResumeDecision.resume,
    );
  });

  test('ignores the end guard when duration is unknown', () {
    expect(decide(positionMs: 999999, durationMs: 0), ResumeDecision.resume);
  });

  test('starts over when size changed', () {
    expect(
      decide(savedSizeBytes: 10, currentSizeBytes: 11),
      ResumeDecision.startOver,
    );
  });

  test('starts over when modification time changed', () {
    expect(
      decide(savedMtimeMs: 10, currentMtimeMs: 11),
      ResumeDecision.startOver,
    );
  });
}
