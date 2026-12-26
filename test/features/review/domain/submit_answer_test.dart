import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/review/domain/build_session.dart';
import 'package:narai/features/review/domain/submit_answer.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/grade.dart';
import 'package:narai/features/review/domain/grading.dart';
import 'package:narai/features/review/domain/repositories.dart';
import 'package:narai/features/review/domain/review.dart';
import 'package:narai/features/review/domain/scheduler.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';

void main() {
  final entry = const Entry(
    id: 1,
    kanji: '猫',
    reading: 'ねこ',
    gloss: 'kucing',
    glossLanguage: GlossLanguage.id,
  );
  const card = Card(
    id: 10,
    entryId: 1,
    promptFace: Face.kanji,
    answerFace: Face.gloss,
    state: CardState.review,
  );
  const decoySet = DecoySet(
    id: 5,
    entryId: 1,
    answerFace: Face.gloss,
    decoys: ['anjing', 'burung', 'ikan'],
  );

  late SessionCard sessionCard;
  late FakeReviewRepository reviews;
  late FakeScheduler scheduler;
  late SubmitAnswer submitAnswer;
  final now = DateTime.utc(2026, 12, 7, 10);
  final today = now.subtract(const Duration(hours: 1));

  SessionCard reviewCard({
    SessionRetry retry = SessionRetry.none,
    bool revisitPending = false,
  }) => SessionCard(
    card: Card(
      id: card.id,
      entryId: card.entryId,
      promptFace: card.promptFace,
      answerFace: card.answerFace,
      due: today,
      state: CardState.review,
      stability: 4,
      difficulty: 5,
      revisitPending: revisitPending,
    ),
    entry: entry,
    decoySet: decoySet,
    retry: retry,
    random: Random(1),
  );

  void expectFsrsStatePreserved() {
    expect(reviews.recordedSchedule!.stability, scheduler.next.stability);
    expect(reviews.recordedSchedule!.difficulty, scheduler.next.difficulty);
    expect(reviews.recordedSchedule!.state, scheduler.next.state);
  }

  setUp(() {
    sessionCard = SessionCard(
      card: card,
      entry: entry,
      decoySet: decoySet,
      random: Random(1),
    );
    reviews = FakeReviewRepository();
    scheduler = FakeScheduler();
    submitAnswer = SubmitAnswer(reviews: reviews, scheduler: scheduler);
  });

  test(
    'a correct choice grades by response time and schedules with FSRS',
    () async {
      final review = await submitAnswer(
        sessionCard: sessionCard,
        chosen: 'kucing',
        responseMs: 1200,
        now: now,
      );

      expect(review.correct, isTrue);
      expect(review.grade, Grade.easy);
      expect(review.responseMs, 1200);
      expect(review.guessed, isFalse);
      expect(scheduler.scheduledWith?.id, card.id);
      expect(reviews.recorded, review);
      expect(reviews.recordedSchedule, scheduler.next);
    },
  );

  test('a wrong choice is recorded as again and stays due today', () async {
    final review = await submitAnswer(
      sessionCard: reviewCard(),
      chosen: 'anjing',
      responseMs: 200,
      now: now,
    );

    expect(review.correct, isFalse);
    expect(review.grade, Grade.again);
    expect(reviews.recordedSchedule!.due, today);
    expectFsrsStatePreserved();
    expect(reviews.recordedRevisitPending, isTrue);
  });

  test('a correct same-Round retry stays due today with FSRS state', () async {
    final review = await submitAnswer(
      sessionCard: reviewCard(
        retry: SessionRetry.sameRound,
        revisitPending: true,
      ),
      chosen: 'kucing',
      responseMs: 1200,
      now: now,
    );

    expect(review.grade, Grade.easy);
    expect(reviews.recordedSchedule!.due, today);
    expectFsrsStatePreserved();
    expect(reviews.recordedRevisitPending, isTrue);
  });

  test(
    'a correct later-Round retry is due the next day with FSRS state',
    () async {
      final review = await submitAnswer(
        sessionCard: reviewCard(
          retry: SessionRetry.laterRound,
          revisitPending: true,
        ),
        chosen: 'kucing',
        responseMs: 1200,
        now: now,
      );

      expect(review.grade, Grade.easy);
      expect(reviews.recordedSchedule!.due, now.add(const Duration(days: 1)));
      expectFsrsStatePreserved();
      expect(reviews.recordedRevisitPending, isFalse);
    },
  );

  test('a guessed correct choice is recorded as again', () async {
    final review = await submitAnswer(
      sessionCard: sessionCard,
      chosen: 'kucing',
      responseMs: 500,
      guessed: true,
      now: now,
    );

    expect(review.correct, isTrue);
    expect(review.guessed, isTrue);
    expect(review.grade, Grade.again);
    expect(reviews.recordedSchedule, same(scheduler.next));
    expect(reviews.recordedRevisitPending, isFalse);
  });

  test('a capped answer is stored at 60 s and graded hard', () async {
    final review = await submitAnswer(
      sessionCard: sessionCard,
      chosen: 'kucing',
      responseMs: 90000,
      now: now,
    );

    expect(review.responseMs, 60000);
    expect(review.grade, Grade.hard);
  });

  test('the direction history drives the median grade', () async {
    reviews.history = GradingHistory(List.filled(30, 5000));

    final review = await submitAnswer(
      sessionCard: sessionCard,
      chosen: 'kucing',
      responseMs: 2000,
      now: now,
    );

    expect(review.grade, Grade.easy);
  });
}

class FakeScheduler implements Scheduler {
  Card? scheduledWith;
  final next = ScheduledCard(
    due: DateTime.utc(2026, 12, 10),
    stability: 4,
    difficulty: 5,
    state: CardState.review,
  );

  @override
  ScheduledCard schedule({
    required DateTime now,
    required Grade grade,
    required Card card,
    int dayBoundaryHour = 4,
  }) {
    scheduledWith = card;
    return next;
  }
}

class FakeReviewRepository implements ReviewRepository {
  Review? recorded;
  ScheduledCard? recordedSchedule;
  bool? recordedRevisitPending;
  GradingHistory history = const GradingHistory([]);

  @override
  Future<void> record(
    Review review,
    ScheduledCard schedule, {
    int leechThreshold = 8,
    bool revisitPending = false,
  }) async {
    recorded = review;
    recordedSchedule = schedule;
    recordedRevisitPending = revisitPending;
  }

  @override
  Future<GradingHistory> historyFor(Card card) async => history;

  @override
  Future<int> count() async => recorded == null ? 0 : 1;

  @override
  Future<int> countSince(DateTime since) async => 0;

  @override
  Future<int> countNewEntriesSince(DateTime since) async => 0;

  @override
  Future<int> startSession(int roundSize, DateTime now) async => 1;

  @override
  Future<void> endSession(int id, DateTime now) async {}

  @override
  Future<void> undo(Card previous) async {}

  @override
  Future<void> unsuspendForEntry(int entryId) async {}
}
