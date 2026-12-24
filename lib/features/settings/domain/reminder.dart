import '../../review/domain/repositories.dart';
import '../../review/domain/session.dart';
import 'settings.dart';

/// The platform's local-notification boundary.
abstract interface class ReminderScheduler {
  /// Cancels every reminder the app has already scheduled.
  Future<void> cancel();

  /// Whether notifications can be shown; [request] asks the user when needed.
  Future<bool> ensurePermission({bool request = false});

  /// Schedules one reminder at [at]; the body may mention [dueCount]. A [daily]
  /// one repeats from the next time of day it matches, ignoring [at]'s date.
  Future<void> schedule(
    DateTime at, {
    required int dueCount,
    required bool daily,
  });
}

/// How many reminder times ahead to plan. iOS keeps at most 64 pending.
const _daysAhead = 30;

/// Schedules the daily reminder only when Cards are actually due by then.
class ReminderService {
  ReminderService({required this.study, required this.scheduler, this.reviews});

  final StudyRepository study;
  final ReminderScheduler scheduler;
  final ReviewRepository? reviews;

  /// The latest [sync]; an older one still counting must not schedule.
  int _run = 0;

  Future<void> sync(
    AppSettings settings, {
    DateTime? now,
    bool requestPermission = false,
  }) async {
    final run = ++_run;
    await scheduler.cancel();
    if (!settings.reminderEnabled) return;
    if (!await scheduler.ensurePermission(request: requestPermission)) return;

    final localNow = now ?? DateTime.now();
    var at = nextReminder(localNow, settings.reminderTime);
    // Someone who stops opening the app never triggers another sync, so plan
    // from the first day with due Cards now.
    for (var day = 0; day < _daysAhead; day++) {
      final due = await eligibleDueCount(
        study: study,
        reviews: reviews,
        now: at,
        settings: settings,
      );
      if (run != _run) return;
      if (due > 0) {
        final daily = day == 0;
        await scheduler.schedule(at, dueCount: due, daily: daily);
        if (daily || run != _run) return;
      }
      at = nextReminder(at, settings.reminderTime);
    }
  }
}

/// The next local occurrence of `HH:mm` after [now].
DateTime nextReminder(DateTime now, String time) {
  final local = now.isUtc ? now.toLocal() : now;
  final parts = time.split(':');
  var hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
  var minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (hour == null || minute == null || hour > 23 || minute > 59) {
    hour = 8;
    minute = 0;
  }

  var at = DateTime(local.year, local.month, local.day, hour, minute);
  if (!at.isAfter(local)) {
    at = DateTime(local.year, local.month, local.day + 1, hour, minute);
  }
  return at;
}
