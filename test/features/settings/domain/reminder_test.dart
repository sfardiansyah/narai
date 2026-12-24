import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/grading.dart';
import 'package:narai/features/review/domain/repositories.dart';
import 'package:narai/features/review/domain/review.dart';
import 'package:narai/features/review/domain/scheduler.dart';
import 'package:narai/features/settings/domain/reminder.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  final now = DateTime(2026, 12, 8, 10);

  test('a disabled reminder only cancels an earlier notification', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(due: 5),
      scheduler: scheduler,
    );

    await service.sync(const AppSettings(), now: now);

    expect(scheduler.cancelled, 1);
    expect(scheduler.scheduled, isNull);
  });

  test('nothing is scheduled when no Cards are due at the reminder', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(due: 0),
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );

    expect(scheduler.scheduled, isNull);
  });

  test('a reminder is planned for the first day that has due Cards', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(
        cards: [
          Card(
            id: 1,
            entryId: 1,
            promptFace: Face.kanji,
            answerFace: Face.gloss,
            due: DateTime(2026, 12, 11, 21),
          ),
        ],
      ),
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '08:00'),
      now: now,
    );

    // A repeating notification ignores its date and would start tomorrow, so
    // later days are planned one by one.
    expect(scheduler.all.first.at, DateTime(2026, 12, 12, 8));
    expect(scheduler.all[1].at, DateTime(2026, 12, 13, 8));
    expect(scheduler.all.every((reminder) => !reminder.daily), isTrue);
    expect(scheduler.all.first.dueCount, 1);
  });

  test('a reminder with Cards due next repeats daily', () async {
    final scheduler = FakeScheduler();
    await ReminderService(study: FakeStudy(due: 4), scheduler: scheduler).sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );

    expect(scheduler.all.single.daily, isTrue);
  });

  test('turning reminders off beats a sync still counting', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(due: 4),
      scheduler: scheduler,
    );

    final older = service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );
    await service.sync(const AppSettings(), now: now);
    await older;

    expect(scheduler.all, isEmpty);
  });

  test('turning reminders on asks permission even with nothing due', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(due: 0),
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
      requestPermission: true,
    );

    expect(scheduler.permissionRequests, [true]);
    expect(scheduler.scheduled, isNull);
    expect(scheduler.calls, ['cancel', 'permission:request']);
  });

  test('a due reminder requests permission before scheduling', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(due: 4),
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
      requestPermission: true,
    );

    expect(scheduler.calls, ['cancel', 'permission:request', 'schedule']);
  });

  test('a due reminder names the Card count and time', () async {
    final scheduler = FakeScheduler();
    final service = ReminderService(
      study: FakeStudy(due: 4),
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );

    expect(scheduler.scheduled!.at, DateTime(2026, 12, 8, 20));
    expect(scheduler.scheduled!.dueCount, 4);
  });

  test('no schedule is made when notification permission is denied', () async {
    final scheduler = FakeScheduler(permission: false);
    final service = ReminderService(
      study: FakeStudy(due: 4),
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );

    expect(scheduler.scheduled, isNull);
  });

  test('reminder counts skip Cards still locked by recognition', () async {
    final scheduler = FakeScheduler();
    final study = FakeStudy(
      cards: [
        Card(
          id: 1,
          entryId: 1,
          promptFace: Face.gloss,
          answerFace: Face.kanji,
          due: now,
        ),
        Card(
          id: 2,
          entryId: 1,
          promptFace: Face.kanji,
          answerFace: Face.gloss,
          due: now.add(const Duration(days: 365)),
          stability: 0,
        ),
      ],
    );
    final service = ReminderService(study: study, scheduler: scheduler);

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );
    expect(scheduler.scheduled, isNull);

    await service.sync(
      const AppSettings(
        reminderEnabled: true,
        reminderTime: '20:00',
        unlockStability: 0,
      ),
      now: now,
    );
    expect(scheduler.scheduled?.dueCount, 1);
  });

  test('reminder counts apply the daily review and new-entry limits', () async {
    final scheduler = FakeScheduler();
    final study = FakeStudy(due: 3);
    final reviews = FakeReviews(newEntriesToday: 20);
    final service = ReminderService(
      study: study,
      reviews: reviews,
      scheduler: scheduler,
    );

    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );
    expect(scheduler.scheduled, isNull);

    reviews.newEntriesToday = 19;
    reviews.reviewsToday = 200;
    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );
    expect(scheduler.scheduled, isNull);

    // One new Entry is still allowed, though three are due.
    reviews.reviewsToday = 0;
    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );
    expect(scheduler.scheduled?.dueCount, 1);

    // One Review is still allowed, though three new Entries are.
    reviews.newEntriesToday = 0;
    reviews.reviewsToday = 199;
    await service.sync(
      const AppSettings(reminderEnabled: true, reminderTime: '20:00'),
      now: now,
    );
    expect(scheduler.scheduled?.dueCount, 1);
  });

  test('the reminder moves to tomorrow once today has passed', () {
    expect(nextReminder(now, '09:00'), DateTime(2026, 12, 9, 9));
    expect(nextReminder(now, '20:00'), DateTime(2026, 12, 8, 20));
  });

  test('an unreadable time falls back to 08:00', () {
    expect(nextReminder(now, 'nope'), DateTime(2026, 12, 9, 8));
  });
}

class FakeStudy implements StudyRepository {
  FakeStudy({int due = 0, List<Card>? cards})
    : cards =
          cards ??
          [
            for (var index = 1; index <= due; index++)
              Card(
                id: index,
                entryId: index,
                promptFace: Face.kanji,
                answerFace: Face.gloss,
                due: DateTime(2026, 12, 8, 10),
              ),
          ];

  final List<Card> cards;

  Iterable<Card> _due(DateTime at) =>
      cards.where((card) => !card.due!.isAfter(at));

  @override
  Future<int> dueCount(DateTime now, {int? deckId}) async => _due(now).length;

  @override
  Future<List<Card>> dueCards(
    DateTime now, {
    int? deckId,
    bool shuffled = false,
  }) async => _due(now).toList();

  @override
  Future<List<Card>> cardsForEntry(int entryId) async =>
      cards.where((card) => card.entryId == entryId).toList();

  @override
  Future<bool> hasReviews(int entryId) async => false;

  @override
  Future<Card?> cardById(int id) async =>
      cards.where((card) => card.id == id).firstOrNull;

  @override
  Future<Entry?> entryById(int id) => throw UnimplementedError();

  @override
  Future<DecoySet?> decoySetFor(int entryId, Face answerFace) =>
      throw UnimplementedError();
}

class FakeReviews implements ReviewRepository {
  FakeReviews({this.reviewsToday = 0, this.newEntriesToday = 0});

  int reviewsToday;
  int newEntriesToday;

  @override
  Future<int> countSince(DateTime since) async => reviewsToday;

  @override
  Future<int> countNewEntriesSince(DateTime since) async => newEntriesToday;

  @override
  Future<int> count() => throw UnimplementedError();

  @override
  Future<GradingHistory> historyFor(Card card) => throw UnimplementedError();

  @override
  Future<void> record(
    Review review,
    ScheduledCard schedule, {
    int leechThreshold = 8,
    bool revisitPending = false,
  }) => throw UnimplementedError();

  @override
  Future<int> startSession(int roundSize, DateTime now) =>
      throw UnimplementedError();

  @override
  Future<void> endSession(int id, DateTime now) => throw UnimplementedError();

  @override
  Future<void> undo(Card previous) => throw UnimplementedError();

  @override
  Future<void> unsuspendForEntry(int entryId) => throw UnimplementedError();
}

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.permission = true});

  final bool permission;
  final List<bool> permissionRequests = [];
  final List<String> calls = [];
  int cancelled = 0;
  final List<({DateTime at, int dueCount, bool daily})> all = [];
  ({DateTime at, int dueCount, bool daily})? get scheduled => all.lastOrNull;

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    all.clear();
    cancelled++;
  }

  @override
  Future<bool> ensurePermission({bool request = false}) async {
    calls.add(request ? 'permission:request' : 'permission');
    permissionRequests.add(request);
    return permission;
  }

  @override
  Future<void> schedule(
    DateTime at, {
    required int dueCount,
    required bool daily,
  }) async {
    calls.add('schedule');
    all.add((at: at, dueCount: dueCount, daily: daily));
  }
}
