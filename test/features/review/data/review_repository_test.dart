import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/grade.dart';
import 'package:narai/features/review/domain/review.dart';
import 'package:narai/features/review/domain/scheduler.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/features/note/data/entry_repository.dart';
import 'package:narai/features/review/data/review_repository.dart';

import '../../../support/seed.dart';

import 'package:narai/features/deck/domain/gloss_language.dart';

void main() {
  late AppDatabase db;
  late DriftReviewRepository reviews;
  late CardRow cardRow;
  final now = DateTime.utc(2026, 12, 8, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    reviews = DriftReviewRepository(db);
    final deck = await seedDeck(db);
    const entry = Entry(
      id: 0,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    );
    final saved = await DriftEntryRepository(db)
        .add(deck.id, entry, materialiseCards(entry), now);
    final cards = await (db.select(
      db.cards,
    )..where((card) => card.entryId.equals(saved.id))).get();
    cardRow = cards.first;
  });

  tearDown(() => db.close());

  Future<CardRow> storedCard() => (db.select(
    db.cards,
  )..where((card) => card.id.equals(cardRow.id))).getSingle();

  Card domainCard([CardRow? row]) {
    final source = row ?? cardRow;
    return Card(
      id: source.id,
      entryId: source.entryId,
      promptFace: Face.values.byName(source.promptFace),
      answerFace: Face.values.byName(source.answerFace),
      due: source.due,
      stability: source.stability,
      difficulty: source.difficulty,
      state: CardState.fromStored(source.state),
      lastReviewedAt: source.lastReview,
      reps: source.reps,
      lapses: source.lapses,
      buriedUntil: source.buriedUntil,
      suspended: source.suspended,
      revisitPending: source.revisitPending,
    );
  }

  Review review(
    Grade grade, {
    required bool correct,
    bool guessed = false,
    int responseMs = 500,
  }) => Review(
    cardId: cardRow.id,
    grade: grade,
    responseMs: responseMs,
    chosen: 'kucing',
    correct: correct,
    guessed: guessed,
    reviewedAt: now,
  );

  ScheduledCard schedule({
    double stability = 4,
    double difficulty = 5,
    CardState state = CardState.review,
  }) => ScheduledCard(
    due: now.add(const Duration(days: 4)),
    stability: stability,
    difficulty: difficulty,
    state: state,
  );

  test('a Review stores its rating, guess flag and FSRS state', () async {
    await reviews.record(
      review(Grade.again, correct: true, guessed: true),
      schedule(stability: 2, difficulty: 6),
    );

    final card = await storedCard();
    expect(card.reps, 1);
    expect(card.lapses, 1);
    expect(card.stability, 2);
    expect(card.difficulty, 6);
    expect(card.state, CardState.review.stored);
    expect(card.lastReview!.isAtSameMomentAs(now), isTrue);
    expect(card.due.isAtSameMomentAs(now.add(const Duration(days: 4))), isTrue);

    final log = (await db.select(db.reviewLogs).get()).single;
    expect(log.cardId, cardRow.id);
    expect(log.grade, Grade.again.name);
    expect(log.correct, isTrue);
    expect(log.guessed, isTrue);
  });

  test('a correct easy answer does not lapse', () async {
    await reviews.record(review(Grade.easy, correct: true), schedule());

    final card = await storedCard();
    expect(card.reps, 1);
    expect(card.lapses, 0);
  });

  test(
    'recording an answer leaves the Entry\'s other Cards unchanged',
    () async {
      final siblings = await (db.select(
        db.cards,
      )..where((card) => card.id.isNotValue(cardRow.id))).get();
      expect(siblings, isNotEmpty);

      await reviews.record(review(Grade.good, correct: true), schedule());

      final stored = await storedCard();
      expect(stored.buriedUntil, isNull);
      expect(
        stored.due.isAtSameMomentAs(now.add(const Duration(days: 4))),
        isTrue,
      );
      for (final sibling in siblings) {
        final after = await (db.select(
          db.cards,
        )..where((card) => card.id.equals(sibling.id))).getSingle();
        expect(after.due.isAtSameMomentAs(sibling.due), isTrue);
        expect(after.buriedUntil, isNull);
        expect(after.reps, sibling.reps);
      }
    },
  );

  test(
    'a leech is suspended at the threshold and unsuspends on edit',
    () async {
      await reviews.record(
        review(Grade.again, correct: false),
        schedule(),
        leechThreshold: 2,
        revisitPending: true,
      );
      final first = await storedCard();
      expect(first.suspended, isFalse);
      expect(first.revisitPending, isTrue);

      await reviews.record(
        review(Grade.again, correct: false),
        schedule(),
        leechThreshold: 2,
        revisitPending: true,
      );
      final second = await storedCard();
      expect(second.suspended, isTrue);
      expect(second.revisitPending, isFalse);

      await reviews.unsuspendForEntry(cardRow.entryId);
      final edited = await storedCard();
      expect(edited.suspended, isFalse);
      expect(edited.lapses, 0);
    },
  );

  test('a correct answer never suspends a Card with many lapses', () async {
    await (db.update(db.cards)..where((card) => card.id.equals(cardRow.id)))
        .write(const CardsCompanion(lapses: Value(8)));

    await reviews.record(review(Grade.good, correct: true), schedule());

    expect((await storedCard()).suspended, isFalse);
  });

  test('an edit keeps the lapses of Cards that were not suspended', () async {
    await reviews.record(review(Grade.again, correct: false), schedule());

    await reviews.unsuspendForEntry(cardRow.entryId);

    expect((await storedCard()).lapses, 1);
  });

  test(
    'undo removes the Review and restores the previous Card state',
    () async {
      final previous = await storedCard();

      await reviews.record(review(Grade.easy, correct: true), schedule());
      expect((await storedCard()).reps, 1);

      await reviews.undo(domainCard(previous));

      final restored = await storedCard();
      expect(restored.reps, previous.reps);
      expect(restored.stability, previous.stability);
      expect(restored.lastReview, previous.lastReview);
      expect(await db.select(db.reviewLogs).get(), isEmpty);
    },
  );

  test('revisit pending is persisted and restored by undo', () async {
    final previous = await storedCard();

    await reviews.record(
      review(Grade.again, correct: false),
      schedule(),
      revisitPending: true,
    );
    expect((await storedCard()).revisitPending, isTrue);

    await reviews.undo(domainCard(previous));
    expect((await storedCard()).revisitPending, previous.revisitPending);
  });

  test('a Review Log carries its Session and Round', () async {
    final sessionId = await reviews.startSession(7, now);

    await reviews.record(
      Review(
        cardId: cardRow.id,
        grade: Grade.good,
        responseMs: 900,
        chosen: 'kucing',
        correct: true,
        reviewedAt: now,
        sessionId: sessionId,
        roundNo: 2,
      ),
      schedule(),
    );
    await reviews.endSession(sessionId, now);

    final log = (await db.select(db.reviewLogs).get()).single;
    expect(log.sessionId, sessionId);
    expect(log.roundNo, 2);

    final session = (await db.select(db.reviewSessions).get()).single;
    expect(session.roundSize, 7);
    expect(session.endedAt!.isAtSameMomentAs(now), isTrue);
  });

  test('new Entry counts only use first Reviews inside the window', () async {
    await reviews.record(review(Grade.good, correct: true), schedule());

    expect(await reviews.countSince(now.subtract(const Duration(hours: 1))), 1);
    expect(
      await reviews.countNewEntriesSince(
        now.subtract(const Duration(hours: 1)),
      ),
      1,
    );
    expect(
      await reviews.countNewEntriesSince(now.add(const Duration(hours: 1))),
      0,
    );
  });

  test(
    'history returns the last 50 valid correct answers for a direction',
    () async {
      Future<void> log(
        int cardId,
        int responseMs, {
        bool correct = true,
        required DateTime at,
      }) => db
          .into(db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              cardId: cardId,
              grade: Grade.good.name,
              correct: correct,
              chosenOption: 'kucing',
              responseMs: responseMs,
              reviewedAt: at,
            ),
          );

      for (var i = 0; i < 60; i++) {
        await log(cardRow.id, 1000 + i, at: now.add(Duration(minutes: i)));
      }

      await log(
        cardRow.id,
        5000,
        correct: false,
        at: now.add(const Duration(hours: 2)),
      );
      await log(cardRow.id, 60000, at: now.add(const Duration(hours: 3)));

      final others = await (db.select(
        db.cards,
      )..where((card) => card.id.isNotValue(cardRow.id))).get();
      await log(others.first.id, 4000, at: now.add(const Duration(hours: 4)));

      final history = await reviews.historyFor(domainCard());

      expect(history.responseTimes, hasLength(50));
      expect(history.responseTimes.first, 1059);
      expect(history.responseTimes.last, 1010);
    },
  );
}
