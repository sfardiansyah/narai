import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/grade.dart';
import 'package:narai/features/review/domain/scheduler.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 10);
  final scheduler = FsrsScheduler();

  Card card({
    CardState state = CardState.fresh,
    double? stability,
    double? difficulty,
    DateTime? lastReviewedAt,
  }) => Card(
    id: 1,
    entryId: 1,
    promptFace: Face.kanji,
    answerFace: Face.gloss,
    state: state,
    stability: stability,
    difficulty: difficulty,
    lastReviewedAt: lastReviewedAt,
  );

  test('a new Card gets FSRS initial stability and difficulty', () {
    final next = scheduler.schedule(now: now, grade: Grade.good, card: card());

    expect(next.state, CardState.review);
    expect(next.stability, closeTo(3.2602, 0.0001));
    expect(next.difficulty, greaterThanOrEqualTo(1));
    expect(next.difficulty, lessThanOrEqualTo(10));
    expect(next.due.difference(now).inDays, 3);
  });

  test('every initial Grade gets its own FSRS interval', () {
    final again = scheduler.schedule(
      now: now,
      grade: Grade.again,
      card: card(),
    );
    final hard = scheduler.schedule(now: now, grade: Grade.hard, card: card());
    final easy = scheduler.schedule(now: now, grade: Grade.easy, card: card());

    expect(again.state, CardState.learning);
    expect(again.due, now.add(const Duration(minutes: 1)));
    expect(hard.due.difference(now).inDays, 1);
    expect(easy.due.difference(now).inDays, 16);
  });

  test('reviewing a graduated Card advances its stability and due date', () {
    final reviewed = card(
      state: CardState.review,
      stability: 10,
      difficulty: 5,
      lastReviewedAt: now.subtract(const Duration(days: 10)),
    );

    final next = scheduler.schedule(
      now: now,
      grade: Grade.good,
      card: reviewed,
    );

    expect(next.state, CardState.review);
    expect(next.stability, greaterThan(10));
    expect(next.due.isAfter(now.add(const Duration(days: 10))), isTrue);
  });

  test('again on a review Card drops it into relearning for one minute', () {
    final reviewed = card(
      state: CardState.review,
      stability: 10,
      difficulty: 5,
      lastReviewedAt: now.subtract(const Duration(days: 10)),
    );

    final next = scheduler.schedule(
      now: now,
      grade: Grade.again,
      card: reviewed,
    );

    expect(next.state, CardState.relearning);
    expect(next.stability, lessThan(10));
    expect(next.due, now.add(const Duration(minutes: 1)));
  });

  test('a learning Card graduates after a correct answer', () {
    final learning = card(
      state: CardState.learning,
      stability: 0.5,
      difficulty: 6,
      lastReviewedAt: now.subtract(const Duration(minutes: 1)),
    );

    final next = scheduler.schedule(
      now: now,
      grade: Grade.good,
      card: learning,
    );

    expect(next.state, CardState.review);
    expect(next.due.difference(now).inDays, greaterThanOrEqualTo(1));
  });

  test('elapsed time counts study days, not full 24-hour periods', () {
    double stability(DateTime last, DateTime at) => scheduler
        .schedule(
          now: at,
          grade: Grade.good,
          card: card(
            state: CardState.review,
            stability: 1,
            difficulty: 5,
            lastReviewedAt: last,
          ),
          dayBoundaryHour: 4,
        )
        .stability;

    final evening = DateTime(2026, 6, 1, 21);
    final nextDay = stability(evening, DateTime(2026, 6, 2, 21));
    expect(stability(evening, DateTime(2026, 6, 2, 20)), nextDay);
    expect(stability(evening, DateTime(2026, 6, 2, 4)), nextDay);
    // Still the same study day, so a same-day repeat.
    expect(stability(evening, DateTime(2026, 6, 2, 3, 59)), lessThan(nextDay));
  });

  test('the due date keeps the caller time zone', () {
    final localNow = DateTime(2026, 12, 9, 10);
    final next = scheduler.schedule(
      now: localNow,
      grade: Grade.good,
      card: card(),
    );

    expect(next.due.isUtc, isFalse);
  });
}
