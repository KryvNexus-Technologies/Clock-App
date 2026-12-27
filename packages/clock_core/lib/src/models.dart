/// Core data models shared by every clock feature.
library;

/// Weekday numbers follow [DateTime]: Monday is 1 and Sunday is 7.
const Set<int> kAllWeekdays = {
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
};

/// Whether [value] is a valid weekday number in the range 1..7.
bool isValidWeekday(int value) =>
    value >= DateTime.monday && value <= DateTime.sunday;

/// A wall-clock time of day, independent of date and time zone.
class ClockTime implements Comparable<ClockTime> {
  const ClockTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  /// Parses a 24-hour `HH:mm` string such as `"07:30"` or `"23:05"`.
  factory ClockTime.parse(String value) {
    final parts = value.split(':');
    if (parts.length != 2) {
      throw FormatException('Expected HH:mm', value);
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      throw FormatException('Expected HH:mm', value);
    }
    return ClockTime(hour, minute);
  }

  /// Hour of the day in 24-hour form (0..23).
  final int hour;

  /// Minute of the hour (0..59).
  final int minute;

  /// Total minutes since midnight, useful for comparisons and math.
  int get minutesSinceMidnight => hour * 60 + minute;

  /// Returns a new time shifted by [minutes], wrapping around midnight.
  ClockTime shiftMinutes(int minutes) {
    final total = (minutesSinceMidnight + minutes) % (24 * 60);
    return ClockTime(total ~/ 60, total % 60);
  }

  @override
  int compareTo(ClockTime other) =>
      minutesSinceMidnight.compareTo(other.minutesSinceMidnight);

  @override
  bool operator ==(Object other) =>
      other is ClockTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// A weekly repeating alarm.
class Alarm {
  const Alarm({
    required this.id,
    required this.time,
    this.label = '',
    this.weekdays = kAllWeekdays,
    this.enabled = true,
  });

  /// Stable identifier used for persistence.
  final String id;

  /// Local time of day the alarm rings.
  final ClockTime time;

  /// Human-readable label shown on the alarm screen.
  final String label;

  /// Weekdays the alarm repeats on (1 = Monday .. 7 = Sunday).
  ///
  /// An empty set means the alarm never rings.
  final Set<int> weekdays;

  /// Whether the alarm is currently switched on.
  final bool enabled;

  /// Returns a copy with the given fields replaced.
  Alarm copyWith({
    String? id,
    ClockTime? time,
    String? label,
    Set<int>? weekdays,
    bool? enabled,
  }) {
    return Alarm(
      id: id ?? this.id,
      time: time ?? this.time,
      label: label ?? this.label,
      weekdays: weekdays ?? this.weekdays,
      enabled: enabled ?? this.enabled,
    );
  }
}
