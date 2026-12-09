import '../../note/domain/card.dart';
import '../../note/domain/face.dart';
import 'grade.dart';

/// The timer stops collecting timing evidence at this point; a capped answer is
/// treated as an interruption and left out of the median.
const timerCapMs = 60000;

/// How many correct answers make a usable per-direction median.
const medianMinSamples = 30;

/// How many recent correct answers the rolling median covers.
const medianWindow = 50;

/// Response-time boundaries, in milliseconds, for a correct answer while a
/// direction has no median yet.
class GradingThresholds {
  const GradingThresholds({
    required this.easyMs,
    required this.goodMs,
    required this.hardMs,
  });

  const GradingThresholds.reading()
    : easyMs = 3000,
      goodMs = 7000,
      hardMs = 20000;

  const GradingThresholds.meaning()
    : easyMs = 4000,
      goodMs = 9000,
      hardMs = 25000;

  final int easyMs;
  final int goodMs;
  final int hardMs;

  static GradingThresholds forAnswerFace(Face face) => face == Face.gloss
      ? const GradingThresholds.meaning()
      : const GradingThresholds.reading();
}

/// The recent correct answer times for one Card direction. The repository
/// supplies at most [medianWindow] samples, newest first.
class GradingHistory {
  const GradingHistory(this.responseTimes);

  final List<int> responseTimes;

  bool get hasMedian => responseTimes.length >= medianMinSamples;

  int? get medianMs {
    if (responseTimes.isEmpty) return null;
    final sorted = [...responseTimes]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) ~/ 2;
  }
}

/// The choice is the grading act. A wrong answer is always "again"; a correct
/// one is graded by how long it took, first against the fixed defaults and,
/// once a direction has [medianMinSamples] correct answers, against its own
/// rolling median.
Grade gradeReview({
  required bool correct,
  required int responseMs,
  required Face answerFace,
  required CardState cardState,
  GradingHistory history = const GradingHistory([]),
  bool guessed = false,
  GradingThresholds? thresholds,
}) {
  if (!correct || guessed) return Grade.again;
  if (responseMs >= timerCapMs) return Grade.hard;

  final median = history.hasMedian ? history.medianMs : null;
  if (median != null) {
    if (responseMs > 3 * median && responseMs > 20000) return Grade.again;
    if (responseMs > 1.5 * median) return Grade.hard;
    if (responseMs < 0.6 * median) {
      return cardState == CardState.review ? Grade.easy : Grade.good;
    }
    return Grade.good;
  }

  thresholds ??= GradingThresholds.forAnswerFace(answerFace);
  if (responseMs <= thresholds.easyMs) {
    return cardState == CardState.review ? Grade.easy : Grade.good;
  }
  if (responseMs <= thresholds.goodMs) return Grade.good;
  if (responseMs <= thresholds.hardMs) return Grade.hard;
  return Grade.again;
}
