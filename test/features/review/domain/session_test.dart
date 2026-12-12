import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/deck/domain/gloss_language.dart';
import 'package:seikai/features/decoy/domain/decoy_set.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';
import 'package:seikai/features/review/domain/build_session.dart';
import 'package:seikai/features/review/domain/grade.dart';
import 'package:seikai/features/review/domain/grading.dart';
import 'package:seikai/features/review/domain/repositories.dart';
import 'package:seikai/features/review/domain/review.dart';
import 'package:seikai/features/review/domain/scheduler.dart';
import 'package:seikai/features/review/domain/session.dart';
import 'package:seikai/features/review/domain/submit_answer.dart';
import 'package:seikai/features/settings/domain/settings.dart';

void main() {
  test('a Round ends after its size and the recap lists the answers', () async {
    final study = FakeStudy(3);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, roundSize: 2);

    await session.start();
    expect(session.current?.card.id, 1);

    await session.submit('kucing', 500);
    await session.next();
    expect(session.current?.card.id, 2);

    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.size, 2);
    expect(session.recap!.correct, 2);
    expect(session.recap!.remaining, 1);
    expect(session.recap!.last, isFalse);
    expect(session.recap!.answers.map((answer) => answer.card.card.id), [1, 2]);

    await session.startNextRound();
    expect(session.current?.card.id, 3);
    await session.finish();
    expect(reviews.endedSessions, [1]);
  });

  test('an again Card comes back later in the same session', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);

    await session.start();
    expect(session.current?.card.id, 1);
    expect(
      session.current?.options,
      containsAll(['kucing', 'anjing', 'burung', 'ikan']),
    );

    await session.submit('anjing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.card);
    expect(session.current?.card.id, 1);
    // The requeue schedules from the first attempt's FSRS state.
    expect(session.current?.card.state, CardState.review);

    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.last, isTrue);
    expect(session.totals.answers, 2);
    expect(session.totals.correct, 1);
    expect(reviews.logs, hasLength(2));
  });

  test('reshow rebuilds the options from the refilled pool', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);
    await session.start();
    expect(session.current!.options, contains('anjing'));

    study.decoys[1] = const DecoySet(
      id: 1,
      entryId: 1,
      answerFace: Face.gloss,
      decoys: ['sapi', 'ayam', 'bebek'],
    );
    await session.reshow();

    expect(
      session.current!.options,
      containsAll(['kucing', 'sapi', 'ayam', 'bebek']),
    );
  });

  test('a Card that reaches the leech threshold is not requeued', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, leechThreshold: 1);

    await session.start();
    await session.submit('anjing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.last, isTrue);
  });

  test('the daily Review cap ends the session', () async {
    final study = FakeStudy(2);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, dailyReviews: 1);

    await session.start();
    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.recap);
    expect(session.recap!.size, 1);
    expect(session.recap!.remaining, 0);
    expect(session.recap!.last, isTrue);

    await session.startNextRound();
    expect(session.phase, ReviewPhase.finished);
  });

  test('the daily Review cap resets across the day boundary', () async {
    final study = FakeStudy(3);
    final reviews = FakeReviews(study);
    var now = DateTime(2026, 12, 9, 3, 59);
    final session = sessionFor(
      study,
      reviews,
      dailyReviews: 2,
      clock: () => now,
    );

    await session.start();
    await session.submit('kucing', 500);
    await session.next();
    expect(session.current?.card.id, 2);

    now = DateTime(2026, 12, 9, 4, 1);
    await session.submit('kucing', 500);
    await session.next();

    expect(session.phase, ReviewPhase.card);
    expect(session.current?.card.id, 3);
  });

  test('the daily new-Entry limit leaves fresh Cards hidden', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews, dailyNewEntries: 0);

    await session.start();

    expect(session.phase, ReviewPhase.finished);
    expect(session.totals.answers, 0);
  });

  test('undo restores the Card and removes the answer', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);

    await session.start();
    await session.submit('kucing', 500);
    expect(session.totals.answers, 1);

    await session.undo();

    expect(session.lastReview, isNull);
    expect(session.totals.answers, 0);
    expect(reviews.logs, isEmpty);
    expect(study.answered, isEmpty);

    await session.submit('kucing', 500);
    expect(session.totals.answers, 1);
  });

  test('two undo calls remove only one answer', () async {
    final study = FakeStudy(2);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);

    await session.start();
    await session.submit('kucing', 500);
    await session.next();
    await session.submit('kucing', 500);
    expect(reviews.logs, hasLength(2));

    await Future.wait([session.undo(), session.undo()]);

    expect(reviews.logs, hasLength(1));
    expect(session.totals.answers, 1);
  });

  test('undo rebuilds options from the current Decoy pool', () async {
    final study = FakeStudy(1);
    final reviews = FakeReviews(study);
    final session = sessionFor(study, reviews);

    await session.start();
    await session.submit('kucing', 500);
    study.decoys[1] = const DecoySet(
      id: 1,
      entryId: 1,
      answerFace: Face.gloss,
      decoys: ['sapi', 'ayam', 'bebek'],
    );

    await session.undo();

    expect(
      session.current!.options,
      containsAll(['kucing', 'sapi', 'ayam', 'bebek']),
    );
  });

  test('the study day starts at the configured boundary', () {
    final before = DateTime(2026, 12, 8, 2, 30);
    final after = DateTime(2026, 12, 8, 5);

    expect(studyDayStart(before, 4), DateTime(2026, 12, 7, 4));
    expect(studyDayEnd(before, 4), DateTime(2026, 12, 8, 4));
    expect(studyDayStart(after, 4), DateTime(2026, 12, 8, 4));
    expect(studyDayEnd(after, 4), DateTime(2026, 12, 9, 4));
  });
}

ReviewSession sessionFor(
  FakeStudy study,
  FakeReviews reviews, {
  int roundSize = 7,
  int dailyReviews = 200,
  int dailyNewEntries = 20,
  int leechThreshold = 8,
  DateTime Function()? clock,
}) {
  final settings = AppSettings(
    roundSize: roundSize,
    dailyReviews: dailyReviews,
    dailyNewEntries: dailyNewEntries,
    leechThreshold: leechThreshold,
  );
  return ReviewSession(
    deckId: 1,
    settings: settings,
    build: BuildSession(study),
    study: study,
    reviews: reviews,
    submitAnswer: SubmitAnswer(reviews: reviews, scheduler: FakeScheduler()),
    clock: clock ?? () => DateTime.utc(2026, 12, 8, 10),
  );
}

class FakeStudy implements StudyRepository {
  FakeStudy(int count)
    : cards = [
        for (var index = 1; index <= count; index++)
          Card(
            id: index,
            entryId: index,
            promptFace: Face.kanji,
            answerFace: Face.gloss,
            due: DateTime.utc(2026, 12, 8, 9),
          ),
      ],
      entries = {
        for (var index = 1; index <= count; index++)
          index: Entry(
            id: index,
            kanji: '猫$index',
            reading: 'ねこ',
            gloss: 'kucing',
            glossLanguage: GlossLanguage.id,
          ),
      },
      decoys = {
        for (var index = 1; index <= count; index++)
          index: DecoySet(
            id: index,
            entryId: index,
            answerFace: Face.gloss,
            decoys: const ['anjing', 'burung', 'ikan'],
          ),
      };

  final List<Card> cards;
  final Map<int, Entry> entries;
  final Map<int, DecoySet> decoys;
  final Set<int> answered = {};
  final Set<int> reviewedEntries = {};

  @override
  Future<Card?> nextDueCard(
    DateTime now, {
    int? deckId,
    Set<int> skip = const {},
  }) async {
    for (final card in cards) {
      if (!skip.contains(card.id) &&
          !answered.contains(card.id) &&
          !card.due!.isAfter(now)) {
        return card;
      }
    }
    return null;
  }

  @override
  Future<List<Card>> dueCards(DateTime now, {int? deckId}) async => [
    for (final card in cards)
      if (!answered.contains(card.id) && !card.due!.isAfter(now)) card,
  ];

  @override
  Future<List<Card>> cardsForEntry(int entryId) async =>
      cards.where((card) => card.entryId == entryId).toList();

  @override
  Future<Card?> cardById(int id) async =>
      cards.where((card) => card.id == id).firstOrNull;

  @override
  Future<int> dueCount(DateTime now, {int? deckId}) async => cards
      .where((card) => !answered.contains(card.id) && !card.due!.isAfter(now))
      .length;

  @override
  Future<bool> hasReviews(int entryId) async =>
      reviewedEntries.contains(entryId);

  @override
  Future<Entry?> entryById(int id) async => entries[id];

  @override
  Future<DecoySet?> decoySetFor(int entryId, Face answerFace) async =>
      decoys[entryId];
}

class FakeReviews implements ReviewRepository {
  FakeReviews(this.study);

  final FakeStudy study;
  final List<Review> logs = [];
  final List<int> endedSessions = [];

  @override
  Future<void> record(
    Review review,
    ScheduledCard schedule, {
    DateTime? buryUntil,
    int leechThreshold = 8,
  }) async {
    logs.add(review);
    study.answered.add(review.cardId);
    final index = study.cards.indexWhere((card) => card.id == review.cardId);
    final card = study.cards[index];
    study.reviewedEntries.add(card.entryId);
    study.cards[index] = Card(
      id: card.id,
      entryId: card.entryId,
      promptFace: card.promptFace,
      answerFace: card.answerFace,
      due: schedule.due,
      stability: schedule.stability,
      difficulty: schedule.difficulty,
      state: schedule.state,
      lastReviewedAt: review.reviewedAt,
      reps: card.reps + 1,
      lapses: card.lapses + (review.grade == Grade.again ? 1 : 0),
    );
  }

  @override
  Future<GradingHistory> historyFor(Card card) async =>
      const GradingHistory([]);

  @override
  Future<void> undo(Card previous) async {
    logs.removeLast();
    study.answered.remove(previous.id);
  }

  @override
  Future<int> count() async => logs.length;

  @override
  Future<int> countSince(DateTime since) async =>
      logs.where((log) => !log.reviewedAt.isBefore(since)).length;

  @override
  Future<int> countNewEntriesSince(DateTime since) async => 0;

  @override
  Future<int> startSession(int roundSize, DateTime now) async => 1;

  @override
  Future<void> endSession(int id, DateTime now) async => endedSessions.add(id);

  @override
  Future<void> unsuspendForEntry(int entryId) async {}
}

class FakeScheduler implements Scheduler {
  @override
  ScheduledCard schedule({
    required DateTime now,
    required Grade grade,
    required Card card,
  }) => ScheduledCard(
    due: now.add(const Duration(days: 1)),
    stability: 3,
    difficulty: 5,
    state: CardState.review,
  );
}
