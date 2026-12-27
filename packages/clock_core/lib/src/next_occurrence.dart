import 'models.dart';

/// Returns the next moment [alarm] should ring, strictly after [from].
///
/// Returns `null` when the alarm is disabled or has no weekdays. The returned
/// [DateTime] is in the same local time zone as [from], with seconds and
/// milliseconds set to zero.
DateTime? nextOccurrence(Alarm alarm, DateTime from) {
  if (!alarm.enabled) return null;
  return nextTimeOfDay(alarm.time, alarm.weekdays, from);
}

/// Returns the next local date/time at [time] on one of [weekdays] that is
/// strictly after [from], or `null` if [weekdays] is empty.
DateTime? nextTimeOfDay(ClockTime time, Set<int> weekdays, DateTime from) {
  if (weekdays.isEmpty) return null;

  // Check today, then the next seven days. Eight days guarantees we wrap
  // around to the same weekday even when today's occurrence has passed.
  for (var dayOffset = 0; dayOffset <= 7; dayOffset++) {
    final day = DateTime(from.year, from.month, from.day + dayOffset);
    if (!weekdays.contains(day.weekday)) continue;

    final candidate = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    if (candidate.isAfter(from)) return candidate;
  }
  return null;
}
