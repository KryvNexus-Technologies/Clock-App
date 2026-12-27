import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  group('FocusSettings', () {
    test('has sensible defaults', () {
      const settings = FocusSettings();
      expect(settings.focusDuration, const Duration(minutes: 25));
      expect(settings.shortBreakDuration, const Duration(minutes: 5));
      expect(settings.longBreakDuration, const Duration(minutes: 15));
      expect(settings.cyclesBeforeLongBreak, 4);
    });

    test('durationFor returns the matching duration', () {
      const settings = FocusSettings(
        focusDuration: Duration(minutes: 50),
        shortBreakDuration: Duration(minutes: 10),
        longBreakDuration: Duration(minutes: 30),
        cyclesBeforeLongBreak: 2,
      );

      expect(
        settings.durationFor(FocusPhase.focus),
        const Duration(minutes: 50),
      );
      expect(
        settings.durationFor(FocusPhase.shortBreak),
        const Duration(minutes: 10),
      );
      expect(
        settings.durationFor(FocusPhase.longBreak),
        const Duration(minutes: 30),
      );
    });
  });

  group('FocusCycle', () {
    test('starts in a fresh focus block', () {
      const cycle = FocusCycle();
      expect(cycle.phase, FocusPhase.focus);
      expect(cycle.completedBlocks, 0);
      expect(cycle.currentDuration, const Duration(minutes: 25));
    });

    test(
      'cycles focus -> short break and gives a long break after 4 blocks',
      () {
        var cycle = const FocusCycle();
        final phases = <FocusPhase>[];

        for (var i = 0; i < 8; i++) {
          cycle = cycle.advance();
          phases.add(cycle.phase);
        }

        expect(phases, [
          FocusPhase.shortBreak,
          FocusPhase.focus,
          FocusPhase.shortBreak,
          FocusPhase.focus,
          FocusPhase.shortBreak,
          FocusPhase.focus,
          FocusPhase.longBreak,
          FocusPhase.focus,
        ]);
      },
    );

    test('completed block count resets after the long break', () {
      var cycle = const FocusCycle();

      // Complete three focus blocks and their short breaks (6 advances).
      for (var i = 0; i < 6; i++) {
        cycle = cycle.advance();
      }
      expect(cycle.phase, FocusPhase.focus);
      expect(cycle.completedBlocks, 3);

      // Fourth focus block -> long break with 4 completed blocks.
      cycle = cycle.advance();
      expect(cycle.phase, FocusPhase.longBreak);
      expect(cycle.completedBlocks, 4);
      expect(cycle.currentDuration, const Duration(minutes: 15));

      // Finishing the long break starts a fresh cycle.
      cycle = cycle.advance();
      expect(cycle.phase, FocusPhase.focus);
      expect(cycle.completedBlocks, 0);
    });

    test('supports custom cyclesBeforeLongBreak', () {
      const settings = FocusSettings(cyclesBeforeLongBreak: 2);
      var cycle = const FocusCycle(settings: settings);

      cycle = cycle.advance(); // short break after block 1
      expect(cycle.phase, FocusPhase.shortBreak);
      cycle = cycle.advance(); // focus 2
      cycle = cycle.advance(); // long break after block 2
      expect(cycle.phase, FocusPhase.longBreak);
      expect(cycle.completedBlocks, 2);
      expect(cycle.currentDuration, const Duration(minutes: 15));
    });

    test('reset returns to the initial focus phase keeping settings', () {
      const settings = FocusSettings(cyclesBeforeLongBreak: 2);
      var cycle = const FocusCycle(settings: settings).advance().advance();
      expect(cycle.completedBlocks, 1);

      final reset = cycle.reset();
      expect(reset.phase, FocusPhase.focus);
      expect(reset.completedBlocks, 0);
      expect(reset.settings, same(settings));
    });

    test('does not mutate earlier cycle states', () {
      const first = FocusCycle();
      final second = first.advance();
      expect(first.phase, FocusPhase.focus);
      expect(first.completedBlocks, 0);
      expect(second.phase, FocusPhase.shortBreak);
      expect(second.completedBlocks, 1);
    });
  });

  group('calculateStreak', () {
    final today = DateTime(2026, 1, 15, 18, 30);

    test('returns zero for no activity', () {
      expect(
        calculateStreak(const [], today: today),
        const StreakResult(current: 0, longest: 0),
      );
    });

    test('counts a single active day today', () {
      final result = calculateStreak([DateTime(2026, 1, 15, 9)], today: today);
      expect(result.current, 1);
      expect(result.longest, 1);
    });

    test('counts consecutive days ending today', () {
      final result = calculateStreak([
        DateTime(2026, 1, 13),
        DateTime(2026, 1, 14),
        DateTime(2026, 1, 15),
      ], today: today);

      expect(result.current, 3);
      expect(result.longest, 3);
    });

    test('keeps the current streak alive if yesterday was active', () {
      final result = calculateStreak([
        DateTime(2026, 1, 12),
        DateTime(2026, 1, 13),
        DateTime(2026, 1, 14),
      ], today: today);

      expect(result.current, 3);
      expect(result.longest, 3);
    });

    test('breaks the current streak after a missed day but keeps longest', () {
      final result = calculateStreak([
        // 5-day historical run.
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
        DateTime(2026, 1, 4),
        DateTime(2026, 1, 5),
        // Gap on Jan 6..12.
        DateTime(2026, 1, 13),
        DateTime(2026, 1, 14),
        // Nothing today.
      ], today: today);

      expect(result.current, 2);
      expect(result.longest, 5);
    });

    test('returns zero current streak when today and yesterday are missed', () {
      final result = calculateStreak([
        DateTime(2026, 1, 10),
        DateTime(2026, 1, 11),
        DateTime(2026, 1, 12),
      ], today: today);

      expect(result.current, 0);
      expect(result.longest, 3);
    });

    test('ignores duplicate days, times and unsorted input', () {
      final result = calculateStreak([
        DateTime(2026, 1, 15, 23, 59),
        DateTime(2026, 1, 13, 6),
        DateTime(2026, 1, 14, 12),
        DateTime(2026, 1, 14, 20),
        DateTime(2026, 1, 15, 0, 1),
      ], today: today);

      expect(result.current, 3);
      expect(result.longest, 3);
    });

    test('handles month and year boundaries', () {
      final newYear = DateTime(2027, 1, 1, 12);
      final result = calculateStreak([
        DateTime(2026, 12, 30),
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 1),
      ], today: newYear);

      expect(result.current, 3);
      expect(result.longest, 3);
    });

    test('future-only activity does not create a current streak', () {
      final result = calculateStreak([
        DateTime(2026, 1, 16),
        DateTime(2026, 1, 17),
      ], today: today);

      expect(result.current, 0);
      expect(result.longest, 2);
    });
  });
}
