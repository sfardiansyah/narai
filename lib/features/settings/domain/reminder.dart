import '../../review/domain/repositories.dart';
import '../../review/domain/session.dart';
import 'settings.dart';

/// The platform's local-notification boundary.
abstract interface class ReminderScheduler {
  /// Cancels any reminder the app has already scheduled.
  Future<void> cancel();

  /// Whether notifications can be shown; [request] asks the user when needed.
  Future<bool> ensurePermission({bool request = false});

  /// Schedules one reminder at [at]; the body may mention [dueCount].
  Future<void> schedule(DateTime at, {required int dueCount});
}

/// Schedules the daily reminder only when Cards are actually due by then.
class ReminderService {
  const ReminderService({
    required this.study,
    required this.scheduler,
    this.reviews,
  });

  final StudyRepository study;
  final ReminderScheduler scheduler;
  final ReviewRepository? reviews;

  Future<void> sync(
    AppSettings settings, {
    DateTime? now,
    bool requestPermission = false,
  }) async {
    await scheduler.cancel();
    if (!settings.reminderEnabled) return;
    if (!await scheduler.ensurePermission(request: requestPermission)) return;

    final localNow = now ?? DateTime.now();
    final at = nextReminder(localNow, settings.reminderTime);
    final due = await eligibleDueCount(
      study: study,
      reviews: reviews,
      now: at,
      settings: settings,
    );
    if (due <= 0) return;
    await scheduler.schedule(at, dueCount: due);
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
