/// The local start of the study day that contains [now]. The 4 AM default
/// keeps a late-night sitting on the same day.
DateTime studyDayStart(DateTime now, int boundaryHour) {
  final local = now.isUtc ? now.toLocal() : now;
  var start = DateTime(local.year, local.month, local.day, boundaryHour);
  if (local.isBefore(start)) {
    start = DateTime(local.year, local.month, local.day - 1, boundaryHour);
  }
  return start;
}

/// The last second of the study day that contains [now]. Every Card due by
/// then is due today, whatever its time of day.
DateTime studyDayEnd(DateTime now, int boundaryHour) {
  final start = studyDayStart(now, boundaryHour);
  return DateTime(
    start.year,
    start.month,
    start.day + 1,
    boundaryHour,
  ).subtract(const Duration(seconds: 1));
}

/// How many study days lie between [from] and [to]; 0 within one study day.
int studyDaysBetween(DateTime from, DateTime to, int boundaryHour) {
  // Counted on UTC dates, since a local day may last 23 or 25 hours.
  DateTime date(DateTime at) {
    final start = studyDayStart(at, boundaryHour);
    return DateTime.utc(start.year, start.month, start.day);
  }

  return date(to).difference(date(from)).inDays;
}
