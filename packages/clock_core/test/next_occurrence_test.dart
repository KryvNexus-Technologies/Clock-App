import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  const wakeUp = Alarm(id: 'wake', time: ClockTime(7, 30));

  group('nextOccurrence', () {
    test('returns today when the time is still ahead', () {
      final from = DateTime(2026, 1, 5, 6, 0); // Monday
      expect(nextOccurrence(wakeUp, from), DateTime(2026, 1, 5, 7, 30));
    });

    test('is strictly after: exact match moves to the next day', () {
      final from = DateTime(2026, 1, 5, 7, 30);
      expect(nextOccurrence(wakeUp, from), DateTime(2026, 1, 6, 7, 30));
    });

    test('ignores seconds and milliseconds of the reference time', () {
      final from = DateTime(2026, 1, 5, 7, 29, 59, 999);
      expect(nextOccurrence(wakeUp, from), DateTime(2026, 1, 5, 7, 30));
    });

    test('respects selected weekdays', () {
      const alarm = Alarm(
        id: 'midweek',
        time: ClockTime(9, 15),
        weekdays: {DateTime.wednesday},
      );
      final monday = DateTime(2026, 1, 5, 10, 0);

      expect(nextOccurrence(alarm, monday), DateTime(2026, 1, 7, 9, 15));
    });

    test('picks the earliest matching day among several weekdays', () {
      const alarm = Alarm(
        id: 'gym',
        time: ClockTime(6, 0),
        weekdays: {DateTime.monday, DateTime.thursday, DateTime.saturday},
      );
      // Monday after 06:00 -> Thursday is the next match.
      final mondayLate = DateTime(2026, 1, 5, 6, 30);
      expect(nextOccurrence(alarm, mondayLate), DateTime(2026, 1, 8, 6, 0));

      // Friday -> Saturday is the next match.
      final friday = DateTime(2026, 1, 9, 12, 0);
      expect(nextOccurrence(alarm, friday), DateTime(2026, 1, 10, 6, 0));
    });

    test('wraps to next week when today is the only selected weekday', () {
      const alarm = Alarm(
        id: 'monday',
        time: ClockTime(7, 0),
        weekdays: {DateTime.monday},
      );
      final mondayAfter = DateTime(2026, 1, 5, 8, 0);

      expect(nextOccurrence(alarm, mondayAfter), DateTime(2026, 1, 12, 7, 0));
    });

    test('rolls over months and years', () {
      final from = DateTime(2026, 12, 31, 23, 30);
      expect(nextOccurrence(wakeUp, from), DateTime(2027, 1, 1, 7, 30));
    });

    test('returns null when disabled or with no weekdays', () {
      final from = DateTime(2026, 1, 5, 6, 0);
      final disabled = wakeUp.copyWith(enabled: false);
      final emptyDays = wakeUp.copyWith(weekdays: <int>{});

      expect(nextOccurrence(disabled, from), isNull);
      expect(nextOccurrence(emptyDays, from), isNull);
    });
  });

  group('nextTimeOfDay', () {
    test('returns null when weekdays is empty', () {
      expect(
        nextTimeOfDay(const ClockTime(7, 30), <int>{}, DateTime(2026, 1, 5)),
        isNull,
      );
    });

    test('does not mutate the reference time', () {
      final from = DateTime(2026, 1, 5, 6, 0);
      nextTimeOfDay(const ClockTime(7, 30), {DateTime.monday}, from);
      expect(from, DateTime(2026, 1, 5, 6, 0));
    });
  });
}
