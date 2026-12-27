import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime(2026, 1, 5, 10, 0, 0);
  const fiveMinutes = Duration(minutes: 5);

  group('CountdownTimer', () {
    test('starts idle with the full duration remaining', () {
      const timer = CountdownTimer.idle(fiveMinutes);

      expect(timer.duration, fiveMinutes);
      expect(timer.remaining, fiveMinutes);
      expect(timer.deadline, isNull);
      expect(timer.isIdle, isTrue);
      expect(timer.isRunning, isFalse);
      expect(timer.isPaused, isFalse);
      expect(timer.remainingAt(t0), fiveMinutes);
      expect(timer.isFinishedAt(t0), isFalse);
    });

    test('running timer computes remaining time from its deadline', () {
      final timer = const CountdownTimer.idle(fiveMinutes).start(t0);

      expect(timer.isRunning, isTrue);
      expect(timer.isIdle, isFalse);
      expect(timer.deadline, t0.add(fiveMinutes));
      expect(timer.remainingAt(t0), fiveMinutes);
      expect(
        timer.remainingAt(t0.add(const Duration(seconds: 90))),
        const Duration(minutes: 3, seconds: 30),
      );
    });

    test('clamps remaining time to zero at and after the deadline', () {
      final timer = const CountdownTimer.idle(fiveMinutes).start(t0);

      expect(timer.remainingAt(t0.add(fiveMinutes)), Duration.zero);
      expect(
        timer.remainingAt(t0.add(fiveMinutes + const Duration(seconds: 1))),
        Duration.zero,
      );
      expect(timer.isFinishedAt(t0.add(fiveMinutes)), isTrue);
      expect(
        timer.isFinishedAt(t0.add(const Duration(minutes: 4, seconds: 59))),
        isFalse,
      );
    });

    test('pause freezes the remaining time', () {
      final timer = const CountdownTimer.idle(fiveMinutes).start(t0);
      final paused = timer.pause(t0.add(const Duration(minutes: 2)));

      expect(paused.isRunning, isFalse);
      expect(paused.isPaused, isTrue);
      expect(paused.isIdle, isFalse);
      expect(paused.remaining, const Duration(minutes: 3));
      expect(
        paused.remainingAt(t0.add(const Duration(hours: 1))),
        const Duration(minutes: 3),
      );
    });

    test('resume starts counting from the paused remainder', () {
      final started = const CountdownTimer.idle(fiveMinutes).start(t0);
      final pauseTime = t0.add(const Duration(minutes: 2));
      final paused = started.pause(pauseTime);
      final resumeTime = t0.add(const Duration(minutes: 10));
      final resumed = paused.resume(resumeTime);

      expect(resumed.isRunning, isTrue);
      expect(resumed.deadline, resumeTime.add(const Duration(minutes: 3)));
      expect(
        resumed.remainingAt(resumeTime.add(const Duration(minutes: 1))),
        const Duration(minutes: 2),
      );
    });

    test('multiple pause/resume cycles do not lose or gain time', () {
      var timer = const CountdownTimer.idle(fiveMinutes).start(t0);
      // Run 1 minute, pause 5 minutes, run 1 minute, pause 5 minutes.
      timer = timer.pause(t0.add(const Duration(minutes: 1)));
      timer = timer.resume(t0.add(const Duration(minutes: 6)));
      timer = timer.pause(t0.add(const Duration(minutes: 7)));
      expect(timer.remaining, const Duration(minutes: 3));

      final resumeAt = t0.add(const Duration(minutes: 12));
      timer = timer.resume(resumeAt);
      expect(
        timer.remainingAt(resumeAt.add(const Duration(minutes: 3))),
        Duration.zero,
      );
      expect(
        timer.isFinishedAt(resumeAt.add(const Duration(minutes: 3))),
        isTrue,
      );
    });

    test('start and pause are no-ops when they do not apply', () {
      final idle = const CountdownTimer.idle(fiveMinutes);
      expect(identical(idle.pause(t0), idle), isTrue);

      final running = idle.start(t0);
      expect(
        identical(running.start(t0.add(const Duration(seconds: 1))), running),
        isTrue,
      );
      expect(identical(running.resume(t0), running), isTrue);

      final paused = running.pause(t0.add(const Duration(minutes: 1)));
      expect(
        identical(paused.pause(t0.add(const Duration(minutes: 2))), paused),
        isTrue,
      );
    });

    test('reset returns a fresh idle timer', () {
      final timer = const CountdownTimer.idle(fiveMinutes)
          .start(t0)
          .pause(t0.add(const Duration(minutes: 2)));
      final reset = timer.reset();

      expect(reset.isIdle, isTrue);
      expect(reset.isRunning, isFalse);
      expect(reset.isPaused, isFalse);
      expect(reset.duration, fiveMinutes);
      expect(reset.remaining, fiveMinutes);
    });

    test('zero-length timer cannot be started', () {
      const timer = CountdownTimer.idle(Duration.zero);
      final started = timer.start(t0);

      expect(started.isRunning, isFalse);
      expect(started.isIdle, isTrue);
      expect(started.isFinishedAt(t0), isTrue);
    });

    test('pausing after expiry yields zero remaining and cannot resume', () {
      final expired = const CountdownTimer.idle(fiveMinutes).start(t0);
      final pausedLate = expired.pause(t0.add(const Duration(minutes: 10)));

      expect(pausedLate.remaining, Duration.zero);
      expect(pausedLate.isPaused, isFalse);
      expect(pausedLate.resume(t0).isRunning, isFalse);
    });
  });
}
