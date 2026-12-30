import 'models.dart';

/// Formats [time] as either 24-hour (`"14:05"`) or 12-hour (`"2:05 PM"`).
String formatClockTime(ClockTime time, {required bool use24Hour}) =>
    formatHourMinute(time.hour, time.minute, use24Hour: use24Hour);

/// Formats an hour/minute pair as either 24-hour or 12-hour text.
String formatHourMinute(int hour, int minute, {required bool use24Hour}) {
  if (use24Hour) {
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }
  final period = hour < 12 ? 'AM' : 'PM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:${minute.toString().padLeft(2, '0')} $period';
}

/// Formats hour, minute and second as 24-hour or 12-hour text.
///
/// Example: `"14:05:09"` or `"2:05:09 PM"`.
String formatHourMinuteSecond(
  int hour,
  int minute,
  int second, {
  required bool use24Hour,
}) {
  final ss = second.toString().padLeft(2, '0');
  if (use24Hour) {
    return '${formatHourMinute(hour, minute, use24Hour: true)}:$ss';
  }
  final period = hour < 12 ? 'AM' : 'PM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final mm = minute.toString().padLeft(2, '0');
  return '$hour12:$mm:$ss $period';
}

/// Formats stopwatch [elapsed] time as `MM:SS.cc`, adding an hours field
/// once the duration reaches one hour (`H:MM:SS.cc`).
String formatStopwatchTime(Duration elapsed) {
  final totalCentiseconds = elapsed.inMicroseconds ~/ 10000;
  final centiseconds = totalCentiseconds % 100;
  final totalSeconds = totalCentiseconds ~/ 100;
  final seconds = totalSeconds % 60;
  final totalMinutes = totalSeconds ~/ 60;
  final minutes = totalMinutes % 60;
  final hours = totalMinutes ~/ 60;

  final cs = centiseconds.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final mm = minutes.toString().padLeft(2, '0');
    return '$hours:$mm:$ss.$cs';
  }
  final mm = minutes.toString().padLeft(2, '0');
  return '$mm:$ss.$cs';
}

/// Formats a countdown [remaining] as `MM:SS` under one hour, or `H:MM:SS`.
///
/// Partial seconds round up so a running timer shows `01:00` until a full
/// second has elapsed, and negative durations clamp to `00:00`.
String formatCountdown(Duration remaining) {
  final totalSeconds = remaining.isNegative
      ? 0
      : (remaining.inMilliseconds + 999) ~/ 1000;
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  final totalMinutes = totalSeconds ~/ 60;
  if (totalMinutes >= 60) {
    final hours = totalMinutes ~/ 60;
    final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
  return '${totalMinutes.toString().padLeft(2, '0')}:$seconds';
}

/// Short label describing a city's calendar day relative to local today.
String formatDayOffset(int dayOffset) {
  return switch (dayOffset) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ when dayOffset > 0 => '+$dayOffset days',
    _ => '$dayOffset days',
  };
}

/// Formats a UTC offset such as `Duration(hours: 5, minutes: 30)` as
/// `"UTC+05:30"`.
String formatUtcOffset(Duration offset) {
  final sign = offset.isNegative ? '-' : '+';
  final totalMinutes = offset.inMinutes.abs();
  final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
  final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
  return 'UTC$sign$hours:$minutes';
}

/// Describes how far ahead or behind a time zone is compared to local time.
///
/// [difference] is the city's UTC offset minus the local UTC offset.
String formatRelativeOffset(Duration difference) {
  if (difference == Duration.zero) return 'Same as local time';

  final ahead = !difference.isNegative;
  final totalMinutes = difference.inMinutes.abs();
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  final parts = <String>[
    if (hours > 0) '${hours}h',
    if (minutes > 0) '${minutes}m',
  ];
  return '${parts.join(' ')} ${ahead ? 'ahead' : 'behind'}';
}
