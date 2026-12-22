import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/repositories.dart';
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

  test('the reminder moves to tomorrow once today has passed', () {
    expect(nextReminder(now, '09:00'), DateTime(2026, 12, 9, 9));
    expect(nextReminder(now, '20:00'), DateTime(2026, 12, 8, 20));
  });

  test('an unreadable time falls back to 08:00', () {
    expect(nextReminder(now, 'nope'), DateTime(2026, 12, 9, 8));
  });
}

class FakeStudy implements StudyRepository {
  FakeStudy({required this.due});

  final int due;

  @override
  Future<int> dueCount(DateTime now, {int? deckId}) async => due;

  @override
  Future<Card?> nextDueCard(
    DateTime now, {
    int? deckId,
    Set<int> skip = const {},
  }) => throw UnimplementedError();

  @override
  Future<List<Card>> dueCards(DateTime now, {int? deckId}) =>
      throw UnimplementedError();

  @override
  Future<List<Card>> cardsForEntry(int entryId) => throw UnimplementedError();

  @override
  Future<Card?> cardById(int id) => throw UnimplementedError();

  @override
  Future<bool> hasReviews(int entryId) => throw UnimplementedError();

  @override
  Future<Entry?> entryById(int id) => throw UnimplementedError();

  @override
  Future<DecoySet?> decoySetFor(int entryId, Face answerFace) =>
      throw UnimplementedError();
}

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.permission = true});

  final bool permission;
  final List<bool> permissionRequests = [];
  final List<String> calls = [];
  int cancelled = 0;
  ({DateTime at, int dueCount})? scheduled;

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    cancelled++;
  }

  @override
  Future<bool> ensurePermission({bool request = false}) async {
    calls.add(request ? 'permission:request' : 'permission');
    permissionRequests.add(request);
    return permission;
  }

  @override
  Future<void> schedule(DateTime at, {required int dueCount}) async {
    calls.add('schedule');
    scheduled = (at: at, dueCount: dueCount);
  }
}
