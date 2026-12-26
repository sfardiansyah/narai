import 'dart:math';

import 'build_session.dart';
import 'grading.dart';
import 'repositories.dart';
import 'review.dart';
import 'scheduler.dart';

class SubmitAnswer {
  const SubmitAnswer({required this.reviews, required this.scheduler});

  final ReviewRepository reviews;
  final Scheduler scheduler;

  Future<Review> call({
    required SessionCard sessionCard,
    required String chosen,
    required int responseMs,
    required DateTime now,
    bool guessed = false,
    int? sessionId,
    int roundNo = 0,
    int leechThreshold = 8,
    int dayBoundaryHour = 4,
  }) async {
    final correct = chosen == sessionCard.answer;
    final cappedMs = min(responseMs, timerCapMs);
    final history = await reviews.historyFor(sessionCard.card);
    final grade = gradeReview(
      correct: correct,
      guessed: guessed,
      responseMs: cappedMs,
      answerFace: sessionCard.card.answerFace,
      cardState: sessionCard.card.state,
      history: history,
    );
    final review = Review(
      cardId: sessionCard.card.id,
      grade: grade,
      responseMs: cappedMs,
      chosen: chosen,
      correct: correct,
      guessed: guessed,
      reviewedAt: now,
      sessionId: sessionId,
      roundNo: roundNo,
    );
    final scheduled = scheduler.schedule(
      now: now,
      grade: grade,
      card: sessionCard.card,
      dayBoundaryHour: dayBoundaryHour,
    );
    // A wrong Card stays due today until its later-Round revisit happens, even
    // across sessions. That revisit sets the next-day due date and clears the
    // pending flag; its retries still update FSRS memory state.
    final (due, revisitPending) = switch (sessionCard.retry) {
      SessionRetry.laterRound => (now.add(const Duration(days: 1)), false),
      SessionRetry.sameRound => (
        sessionCard.card.due ?? now,
        sessionCard.card.revisitPending,
      ),
      SessionRetry.none when !correct => (sessionCard.card.due ?? now, true),
      SessionRetry.none => (scheduled.due, false),
    };
    final schedule = due == scheduled.due
        ? scheduled
        : ScheduledCard(
            due: due,
            stability: scheduled.stability,
            difficulty: scheduled.difficulty,
            state: scheduled.state,
          );

    await reviews.record(
      review,
      schedule,
      leechThreshold: leechThreshold,
      revisitPending: revisitPending,
    );
    return review;
  }
}
