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
    DateTime? buryUntil,
    int leechThreshold = 8,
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
    final schedule = scheduler.schedule(
      now: now,
      grade: grade,
      card: sessionCard.card,
    );

    await reviews.record(
      review,
      schedule,
      buryUntil: buryUntil,
      leechThreshold: leechThreshold,
    );
    return review;
  }
}
