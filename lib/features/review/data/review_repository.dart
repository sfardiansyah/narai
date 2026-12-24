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
  Future<void> record(
    Review review,
    ScheduledCard schedule, {
    int leechThreshold = 8,
    bool revisitPending = false,
  }) {
    return db.transaction(() async {
      await db
          .into(db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              cardId: review.cardId,
              sessionId: Value(review.sessionId),
              roundNo: Value(review.roundNo),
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
      final lapsed = review.grade == Grade.again;
      final lapses = lapsed ? card.lapses + 1 : card.lapses;
      final suspended = card.suspended || (lapsed && lapses >= leechThreshold);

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
              lapses: lapses,
              suspended: suspended,
              revisitPending: suspended ? false : revisitPending,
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

  @override
  Future<int> countSince(DateTime since) async {
    final count = db.reviewLogs.id.count();
    final row =
        await (db.selectOnly(db.reviewLogs)
              ..addColumns([count])
              ..where(db.reviewLogs.reviewedAt.isBiggerOrEqualValue(since)))
            .getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<int> countNewEntriesSince(DateTime since) async {
    final firstReview = db.reviewLogs.reviewedAt.min();
    final rows =
        await (db.selectOnly(db.reviewLogs).join([
                innerJoin(
                  db.cards,
                  db.cards.id.equalsExp(db.reviewLogs.cardId),
                ),
              ])
              ..addColumns([db.cards.entryId, firstReview])
              ..groupBy([
                db.cards.entryId,
              ], having: firstReview.isBiggerOrEqualValue(since)))
            .get();
    return rows.length;
  }

  @override
  Future<int> startSession(int roundSize, DateTime now) => db
      .into(db.reviewSessions)
      .insert(
        ReviewSessionsCompanion.insert(roundSize: roundSize, startedAt: now),
      );

  @override
  Future<void> endSession(int id, DateTime now) =>
      (db.update(db.reviewSessions)..where((session) => session.id.equals(id)))
          .write(ReviewSessionsCompanion(endedAt: Value(now)));

  @override
  Future<void> undo(Card previous) {
    return db.transaction(() async {
      final log =
          await (db.select(db.reviewLogs)
                ..where((log) => log.cardId.equals(previous.id))
                ..orderBy([(log) => OrderingTerm.desc(log.id)])
                ..limit(1))
              .getSingleOrNull();
      if (log == null) return;

      await (db.delete(
        db.reviewLogs,
      )..where((row) => row.id.equals(log.id))).go();

      await (db.update(
        db.cards,
      )..where((card) => card.id.equals(previous.id))).write(
        CardsCompanion(
          due: Value(previous.due ?? DateTime.now()),
          stability: Value(previous.stability),
          difficulty: Value(previous.difficulty),
          state: Value(previous.state.stored),
          lastReview: Value(previous.lastReviewedAt),
          reps: Value(previous.reps),
          lapses: Value(previous.lapses),
          buriedUntil: Value(previous.buriedUntil),
          suspended: Value(previous.suspended),
          revisitPending: Value(previous.revisitPending),
        ),
      );
    });
  }

  @override
  Future<void> unsuspendForEntry(int entryId) =>
      (db.update(db.cards)..where(
            (card) =>
                card.entryId.equals(entryId) & card.suspended.equals(true),
          ))
          .write(
            const CardsCompanion(suspended: Value(false), lapses: Value(0)),
          );
}
