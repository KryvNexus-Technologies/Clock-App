import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  group('formatClockTime / formatHourMinute', () {
    test('24-hour format pads hour and minute', () {
      expect(formatClockTime(const ClockTime(7, 5), use24Hour: true), '07:05');
      expect(formatClockTime(const ClockTime(0, 0), use24Hour: true), '00:00');
      expect(
        formatClockTime(const ClockTime(23, 59), use24Hour: true),
        '23:59',
      );
    });

    test('12-hour format handles midnight, noon and afternoon', () {
      expect(
        formatClockTime(const ClockTime(0, 5), use24Hour: false),
        '12:05 AM',
      );
      expect(
        formatClockTime(const ClockTime(7, 30), use24Hour: false),
        '7:30 AM',
      );
      expect(
        formatClockTime(const ClockTime(12, 0), use24Hour: false),
        '12:00 PM',
      );
      expect(
        formatClockTime(const ClockTime(13, 5), use24Hour: false),
        '1:05 PM',
      );
      expect(
        formatClockTime(const ClockTime(23, 59), use24Hour: false),
        '11:59 PM',
      );
    });

    test('formatHourMinute works without a ClockTime', () {
      expect(formatHourMinute(9, 4, use24Hour: true), '09:04');
      expect(formatHourMinute(9, 4, use24Hour: false), '9:04 AM');
    });

    test('formatHourMinuteSecond places seconds before the period', () {
      expect(formatHourMinuteSecond(0, 5, 9, use24Hour: true), '00:05:09');
      expect(formatHourMinuteSecond(14, 5, 9, use24Hour: true), '14:05:09');
      expect(formatHourMinuteSecond(0, 5, 9, use24Hour: false), '12:05:09 AM');
      expect(formatHourMinuteSecond(12, 0, 1, use24Hour: false), '12:00:01 PM');
      expect(formatHourMinuteSecond(15, 5, 30, use24Hour: false), '3:05:30 PM');
    });
  });

  group('formatStopwatchTime', () {
    test('shows MM:SS.cc under an hour', () {
      expect(formatStopwatchTime(Duration.zero), '00:00.00');
      expect(
        formatStopwatchTime(
          const Duration(minutes: 1, seconds: 2, milliseconds: 340),
        ),
        '01:02.34',
      );
      expect(
        formatStopwatchTime(
          const Duration(minutes: 59, seconds: 59, milliseconds: 999),
        ),
        '59:59.99',
      );
      expect(
        formatStopwatchTime(const Duration(seconds: 59, milliseconds: 999)),
        '00:59.99',
      );
    });

    test('adds an hours field at one hour', () {
      expect(
        formatStopwatchTime(
          const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 40),
        ),
        '1:02:03.04',
      );
      expect(
        formatStopwatchTime(const Duration(hours: 12, minutes: 0, seconds: 5)),
        '12:00:05.00',
      );
    });

    test('truncates to centiseconds rather than rounding', () {
      expect(formatStopwatchTime(const Duration(milliseconds: 19)), '00:00.01');
      expect(formatStopwatchTime(const Duration(microseconds: 9)), '00:00.00');
    });
  });

  group('formatCountdown', () {
    test('shows MM:SS under an hour', () {
      expect(formatCountdown(Duration.zero), '00:00');
      expect(formatCountdown(const Duration(minutes: 1, seconds: 5)), '01:05');
      expect(formatCountdown(const Duration(minutes: 59, seconds: 59)), '59:59');
    });

    test('adds an hours field at one hour', () {
      expect(formatCountdown(const Duration(hours: 1)), '1:00:00');
      expect(
        formatCountdown(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
      expect(formatCountdown(const Duration(hours: 10, seconds: 9)), '10:00:09');
    });

    test('rounds partial seconds up and clamps negatives', () {
      expect(formatCountdown(const Duration(milliseconds: 1)), '00:01');
      expect(formatCountdown(const Duration(milliseconds: 1500)), '00:02');
      expect(formatCountdown(const Duration(seconds: -5)), '00:00');
    });
  });

  group('formatDayOffset', () {
    test('labels today, tomorrow and yesterday', () {
      expect(formatDayOffset(0), 'Today');
      expect(formatDayOffset(1), 'Tomorrow');
      expect(formatDayOffset(-1), 'Yesterday');
    });

    test('falls back to numeric days for larger offsets', () {
      expect(formatDayOffset(2), '+2 days');
      expect(formatDayOffset(-2), '-2 days');
    });
  });

  group('formatUtcOffset', () {
    test('formats positive, negative and zero offsets', () {
      expect(
        formatUtcOffset(const Duration(hours: 5, minutes: 30)),
        'UTC+05:30',
      );
      expect(formatUtcOffset(const Duration(hours: -4)), 'UTC-04:00');
      expect(
        formatUtcOffset(const Duration(hours: -5, minutes: -30)),
        'UTC-05:30',
      );
      expect(formatUtcOffset(Duration.zero), 'UTC+00:00');
    });
  });

  group('formatRelativeOffset', () {
    test('describes ahead, behind and equal offsets', () {
      expect(formatRelativeOffset(Duration.zero), 'Same as local time');
      expect(
        formatRelativeOffset(const Duration(hours: 5, minutes: 30)),
        '5h 30m ahead',
      );
      expect(formatRelativeOffset(const Duration(hours: -4)), '4h behind');
      expect(formatRelativeOffset(const Duration(minutes: 30)), '30m ahead');
      expect(formatRelativeOffset(const Duration(minutes: -45)), '45m behind');
    });
  });
}
