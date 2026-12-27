import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  group('BedtimeSchedule.sleepDuration', () {
    test('handles a window that crosses midnight', () {
      const schedule = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
      );
      expect(schedule.sleepDuration, const Duration(hours: 8));
    });

    test('handles a same-day window', () {
      const schedule = BedtimeSchedule(
        bedtime: ClockTime(1, 0),
        wakeTime: ClockTime(9, 0),
      );
      expect(schedule.sleepDuration, const Duration(hours: 8));
    });

    test('equal bedtime and wake time means a full day', () {
      const schedule = BedtimeSchedule(
        bedtime: ClockTime(22, 0),
        wakeTime: ClockTime(22, 0),
      );
      expect(schedule.sleepDuration, const Duration(hours: 24));
    });
  });

  group('BedtimeSchedule.nextBedtime', () {
    const schedule = BedtimeSchedule(
      bedtime: ClockTime(23, 0),
      wakeTime: ClockTime(7, 0),
    );

    test('returns tonight when bedtime is still ahead', () {
      expect(
        schedule.nextBedtime(DateTime(2026, 1, 5, 10)),
        DateTime(2026, 1, 5, 23),
      );
    });

    test('moves to tomorrow once bedtime has passed', () {
      expect(
        schedule.nextBedtime(DateTime(2026, 1, 5, 23, 30)),
        DateTime(2026, 1, 6, 23),
      );
    });

    test('respects selected weekdays', () {
      const fridayOnly = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
        weekdays: {DateTime.friday},
      );
      // Monday 5 Jan 2026 -> Friday 9 Jan 2026.
      expect(
        fridayOnly.nextBedtime(DateTime(2026, 1, 5, 10)),
        DateTime(2026, 1, 9, 23),
      );
    });

    test('returns null when disabled or with no weekdays', () {
      const disabled = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
        enabled: false,
      );
      const noDays = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
        weekdays: {},
      );

      expect(disabled.nextBedtime(DateTime(2026, 1, 5)), isNull);
      expect(noDays.nextBedtime(DateTime(2026, 1, 5)), isNull);
    });
  });

  group('BedtimeSchedule.nextWindDown', () {
    const schedule = BedtimeSchedule(
      bedtime: ClockTime(23, 0),
      wakeTime: ClockTime(7, 0),
      windDown: Duration(minutes: 30),
    );

    test('returns today when wind-down is still ahead', () {
      expect(
        schedule.nextWindDown(DateTime(2026, 1, 5, 22)),
        DateTime(2026, 1, 5, 22, 30),
      );
    });

    test('skips to tomorrow once wind-down has started', () {
      expect(
        schedule.nextWindDown(DateTime(2026, 1, 5, 22, 45)),
        DateTime(2026, 1, 6, 22, 30),
      );
    });

    test('wind-down can fall on the evening before the bedtime weekday', () {
      const mondayNight = BedtimeSchedule(
        bedtime: ClockTime(0, 15),
        wakeTime: ClockTime(8, 0),
        windDown: Duration(minutes: 30),
        weekdays: {DateTime.monday},
      );
      // Sunday 4 Jan 2026 23:00 -> wind-down Sunday 23:45, bedtime Monday 00:15.
      final from = DateTime(2026, 1, 4, 23);
      expect(mondayNight.nextWindDown(from), DateTime(2026, 1, 4, 23, 45));
      expect(mondayNight.nextBedtime(from), DateTime(2026, 1, 5, 0, 15));
    });

    test('returns null when disabled', () {
      const disabled = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
        enabled: false,
      );
      expect(disabled.nextWindDown(DateTime(2026, 1, 5, 20)), isNull);
    });
  });

  group('BedtimeSchedule.nextWake', () {
    const schedule = BedtimeSchedule(
      bedtime: ClockTime(23, 0),
      wakeTime: ClockTime(7, 0),
    );

    test('after bedtime returns the next morning wake time', () {
      expect(
        schedule.nextWake(DateTime(2026, 1, 5, 23, 30)),
        DateTime(2026, 1, 6, 7),
      );
    });

    test('before wake time returns today wake time', () {
      expect(
        schedule.nextWake(DateTime(2026, 1, 6, 6)),
        DateTime(2026, 1, 6, 7),
      );
    });

    test('after wake time returns tomorrow wake time', () {
      expect(
        schedule.nextWake(DateTime(2026, 1, 6, 8)),
        DateTime(2026, 1, 7, 7),
      );
    });

    test('weekdays refer to the bedtime evening', () {
      const mondayNight = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
        weekdays: {DateTime.monday},
      );
      // Monday 5 Jan 2026 08:00 -> wake Tuesday 6 Jan 07:00.
      expect(
        mondayNight.nextWake(DateTime(2026, 1, 5, 8)),
        DateTime(2026, 1, 6, 7),
      );
      // Tuesday 6 Jan 08:00 -> next one is Tuesday 13 Jan 07:00.
      expect(
        mondayNight.nextWake(DateTime(2026, 1, 6, 8)),
        DateTime(2026, 1, 13, 7),
      );
    });

    test('same-day bedtime window maps weekday correctly', () {
      const earlyMorning = BedtimeSchedule(
        bedtime: ClockTime(1, 0),
        wakeTime: ClockTime(9, 0),
        weekdays: {DateTime.monday},
      );
      // Bedtime Monday 01:00 -> wake Monday 09:00.
      expect(
        earlyMorning.nextWake(DateTime(2026, 1, 5, 0, 30)),
        DateTime(2026, 1, 5, 9),
      );
    });

    test('returns null when disabled', () {
      const disabled = BedtimeSchedule(
        bedtime: ClockTime(23, 0),
        wakeTime: ClockTime(7, 0),
        enabled: false,
      );
      expect(disabled.nextWake(DateTime(2026, 1, 5)), isNull);
    });
  });
}
