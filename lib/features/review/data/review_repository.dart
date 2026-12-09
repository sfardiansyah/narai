import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../note/domain/card.dart';
import '../domain/grade.dart';
import '../domain/grading.dart';
import '../domain/repositories.dart';
import '../domain/review.dart';
import '../domain/scheduler.dart';

class DriftReviewRepository implements ReviewRepository {
  const DriftReviewRepository(this.db);

  final AppDatabase db;

  @override
  Future<void> record(Review review, ScheduledCard schedule) {
    return db.transaction(() async {
      await db
          .into(db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              cardId: review.cardId,
              grade: review.grade.name,
              correct: review.correct,
              chosenOption: review.chosen,
              responseMs: review.responseMs,
              guessed: Value(review.guessed),
              reviewedAt: review.reviewedAt,
            ),
          );

      final card = await (db.select(
        db.cards,
      )..where((card) => card.id.equals(review.cardId))).getSingle();

      await db
          .update(db.cards)
          .replace(
            card.copyWith(
              due: schedule.due,
              stability: Value(schedule.stability),
              difficulty: Value(schedule.difficulty),
              state: schedule.state.stored,
              lastReview: Value(review.reviewedAt),
              reps: card.reps + 1,
              // Lapses follow the Grade: a very slow correct answer is "again".
              lapses: review.grade == Grade.again
                  ? card.lapses + 1
                  : card.lapses,
            ),
          );
    });
  }

  @override
  Future<GradingHistory> historyFor(Card card) async {
    final rows =
        await (db.select(db.reviewLogs).join([
                innerJoin(
                  db.cards,
                  db.cards.id.equalsExp(db.reviewLogs.cardId),
                ),
              ])
              ..where(
                db.cards.promptFace.equals(card.promptFace.name) &
                    db.cards.answerFace.equals(card.answerFace.name) &
                    db.reviewLogs.correct.equals(true) &
                    db.reviewLogs.responseMs.isSmallerThanValue(timerCapMs),
              )
              ..orderBy([OrderingTerm.desc(db.reviewLogs.reviewedAt)])
              ..limit(medianWindow))
            .get();

    return GradingHistory([
      for (final row in rows) row.readTable(db.reviewLogs).responseMs,
    ]);
  }

  @override
  Future<int> count() async {
    final count = db.reviewLogs.id.count();
    final row = await (db.selectOnly(
      db.reviewLogs,
    )..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }
}
