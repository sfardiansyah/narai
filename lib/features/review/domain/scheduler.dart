import 'package:fsrs/fsrs.dart' as fsrs;

import '../../note/domain/card.dart';
import 'grade.dart';
import 'study_day.dart';

/// The new FSRS state of a Card after one Review.
class ScheduledCard {
  const ScheduledCard({
    required this.due,
    required this.stability,
    required this.difficulty,
    required this.state,
  });

  final DateTime due;
  final double stability;
  final double difficulty;
  final CardState state;
}

/// Schedules the next presentation of a Card. Time since the last Review counts
/// in study days, which start at `dayBoundaryHour`.
abstract interface class Scheduler {
  ScheduledCard schedule({
    required DateTime now,
    required Grade grade,
    required Card card,
    int dayBoundaryHour = 4,
  });
}

/// FSRS with its default weights. A one-minute relearning step keeps a lapsed
/// Card inside the current session; a first wrong answer is kept short here for
/// the same reason, while every correct answer graduates through FSRS.
class FsrsScheduler implements Scheduler {
  FsrsScheduler({fsrs.Scheduler? engine})
    : _engine =
          engine ??
          fsrs.Scheduler(
            learningSteps: const [],
            relearningSteps: const [Duration(minutes: 1)],
            enableFuzzing: false,
          );

  final fsrs.Scheduler _engine;

  @override
  ScheduledCard schedule({
    required DateTime now,
    required Grade grade,
    required Card card,
    int dayBoundaryHour = 4,
  }) {
    // A Card without a memory state is new, even if its row still says
    // otherwise; FSRS cannot update a stability it does not have.
    final known = card.stability != null && card.difficulty != null;
    final state = known ? card.state : CardState.fresh;
    final lastReviewedAt = card.lastReviewedAt;

    final result = _engine.reviewCard(
      fsrs.Card(
        cardId: card.id,
        state: _fsrsState(state),
        step: state == CardState.review ? null : 0,
        stability: known ? card.stability : null,
        difficulty: known ? card.difficulty : null,
        due: now.toUtc(),
        // FSRS counts full 24-hour periods, so give it whole study days.
        lastReview: lastReviewedAt == null
            ? null
            : now.toUtc().subtract(
                Duration(
                  days: studyDaysBetween(lastReviewedAt, now, dayBoundaryHour),
                ),
              ),
      ),
      _rating(grade),
      reviewDateTime: now.toUtc(),
    );

    final shortAgain =
        grade == Grade.again &&
        (state == CardState.fresh || state == CardState.learning);

    return ScheduledCard(
      due: shortAgain
          ? now.add(const Duration(minutes: 1))
          : _sameZone(result.card.due, now),
      stability: result.card.stability!,
      difficulty: result.card.difficulty!,
      state: shortAgain ? CardState.learning : _cardState(result.card.state),
    );
  }

  static fsrs.State _fsrsState(CardState state) => switch (state) {
    CardState.fresh || CardState.learning => fsrs.State.learning,
    CardState.review => fsrs.State.review,
    CardState.relearning => fsrs.State.relearning,
  };

  static CardState _cardState(fsrs.State state) => switch (state) {
    fsrs.State.learning => CardState.learning,
    fsrs.State.review => CardState.review,
    fsrs.State.relearning => CardState.relearning,
  };

  static fsrs.Rating _rating(Grade grade) => switch (grade) {
    Grade.again => fsrs.Rating.again,
    Grade.hard => fsrs.Rating.hard,
    Grade.good => fsrs.Rating.good,
    Grade.easy => fsrs.Rating.easy,
  };

  static DateTime _sameZone(DateTime value, DateTime reference) =>
      DateTime.fromMillisecondsSinceEpoch(
        value.millisecondsSinceEpoch,
        isUtc: reference.isUtc,
      );
}
