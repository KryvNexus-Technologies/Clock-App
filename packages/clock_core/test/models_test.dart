import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  group('ClockTime', () {
    test('stores hour and minute and compares by time of day', () {
      const early = ClockTime(7, 5);
      const late = ClockTime(19, 30);

      expect(early.hour, 7);
      expect(early.minute, 5);
      expect(early.minutesSinceMidnight, 425);
      expect(early.compareTo(late), lessThan(0));
      expect(late.compareTo(early), greaterThan(0));
      expect(early == const ClockTime(7, 5), isTrue);
      expect(early.hashCode, const ClockTime(7, 5).hashCode);
      expect(early.toString(), '07:05');
    });

    test('parse accepts valid 24-hour values', () {
      expect(ClockTime.parse('00:00'), const ClockTime(0, 0));
      expect(ClockTime.parse('23:59'), const ClockTime(23, 59));
      expect(ClockTime.parse('07:30'), const ClockTime(7, 30));
    });

    test('parse rejects malformed values', () {
      for (final value in [
        '7',
        '24:00',
        '12:60',
        '-1:00',
        'ab:cd',
        '12:30:00',
        '',
      ]) {
        expect(
          () => ClockTime.parse(value),
          throwsFormatException,
          reason: 'should reject "$value"',
        );
      }
    });

    test('shiftMinutes wraps across midnight in both directions', () {
      expect(const ClockTime(23, 45).shiftMinutes(30), const ClockTime(0, 15));
      expect(const ClockTime(0, 15).shiftMinutes(-30), const ClockTime(23, 45));
      expect(const ClockTime(12, 0).shiftMinutes(0), const ClockTime(12, 0));
      expect(
        const ClockTime(10, 0).shiftMinutes(24 * 60 + 5),
        const ClockTime(10, 5),
      );
    });
  });

  group('Alarm', () {
    test('defaults to every day and enabled', () {
      const alarm = Alarm(id: 'a1', time: ClockTime(7, 0));

      expect(alarm.weekdays, kAllWeekdays);
      expect(alarm.enabled, isTrue);
      expect(alarm.label, isEmpty);
    });

    test('copyWith replaces only the requested fields', () {
      const alarm = Alarm(
        id: 'a1',
        time: ClockTime(7, 0),
        label: 'Wake up',
        weekdays: {DateTime.monday},
      );
      final changed = alarm.copyWith(enabled: false, label: 'Later');

      expect(changed.id, 'a1');
      expect(changed.time, const ClockTime(7, 0));
      expect(changed.label, 'Later');
      expect(changed.weekdays, {DateTime.monday});
      expect(changed.enabled, isFalse);
      expect(alarm.enabled, isTrue);
    });

    test('isValidWeekday accepts 1..7 only', () {
      expect(isValidWeekday(1), isTrue);
      expect(isValidWeekday(7), isTrue);
      expect(isValidWeekday(0), isFalse);
      expect(isValidWeekday(8), isFalse);
    });
  });
}
