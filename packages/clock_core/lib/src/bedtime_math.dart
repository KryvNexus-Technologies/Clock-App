import 'models.dart';
import 'next_occurrence.dart';

/// A nightly sleep schedule: wind-down, bedtime and wake-up time.
///
/// The weekdays describe the evenings you go to bed. For example, a schedule
/// with Monday selected means you go to bed on Monday night and wake up on
/// Tuesday morning.
class BedtimeSchedule {
  const BedtimeSchedule({
    required this.bedtime,
    required this.wakeTime,
    this.windDown = const Duration(minutes: 30),
    this.weekdays = kAllWeekdays,
    this.enabled = true,
  });

  /// Time you get into bed, e.g. 23:00.
  final ClockTime bedtime;

  /// Time you wake up, e.g. 07:00.
  final ClockTime wakeTime;

  /// How long before [bedtime] the wind-down period starts.
  final Duration windDown;

  /// Evenings this schedule applies to (1 = Monday .. 7 = Sunday).
  final Set<int> weekdays;

  /// Whether the schedule is switched on.
  final bool enabled;

  /// Total time asleep from [bedtime] to [wakeTime].
  ///
  /// Handles wrapping past midnight: 23:00 to 07:00 is 8 hours. Equal times
  /// are treated as a full 24-hour sleep window.
  Duration get sleepDuration {
    final minutes =
        (wakeTime.minutesSinceMidnight - bedtime.minutesSinceMidnight) %
        (24 * 60);
    return Duration(minutes: minutes == 0 ? 24 * 60 : minutes);
  }

  /// Start of the current wind-down period, strictly after [from].
  ///
  /// May fall on the evening before a bedtime, e.g. 22:45 Sunday for a
  /// Monday 00:15 bedtime.
  DateTime? nextWindDown(DateTime from) {
    if (!enabled || weekdays.isEmpty) return null;

    for (var dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final day = DateTime(from.year, from.month, from.day + dayOffset);
      if (!weekdays.contains(day.weekday)) continue;

      final bed = DateTime(
        day.year,
        day.month,
        day.day,
        bedtime.hour,
        bedtime.minute,
      );
      final start = bed.subtract(windDown);
      if (start.isAfter(from)) return start;
    }
    return null;
  }

  /// Next bedtime strictly after [from].
  DateTime? nextBedtime(DateTime from) {
    if (!enabled) return null;
    return nextTimeOfDay(bedtime, weekdays, from);
  }

  /// Next wake-up time strictly after [from].
  ///
  /// Looks at upcoming wake times and checks that the bedtime that starts
  /// that night is one of [weekdays].
  DateTime? nextWake(DateTime from) {
    if (!enabled || weekdays.isEmpty) return null;

    final sleep = sleepDuration;
    for (var dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final day = DateTime(from.year, from.month, from.day + dayOffset);
      final wake = DateTime(
        day.year,
        day.month,
        day.day,
        wakeTime.hour,
        wakeTime.minute,
      );
      if (!wake.isAfter(from)) continue;

      final bed = wake.subtract(sleep);
      if (weekdays.contains(bed.weekday)) return wake;
    }
    return null;
  }
}
