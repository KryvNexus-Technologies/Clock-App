import 'package:clock_core/clock_core.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime(2026, 1, 5, 10, 0, 0);

  group('StopwatchState', () {
    test('starts stopped at zero', () {
      const stopwatch = StopwatchState();
      expect(stopwatch.isRunning, isFalse);
      expect(stopwatch.elapsedAt(t0), Duration.zero);
      expect(stopwatch.accumulated, Duration.zero);
      expect(stopwatch.startedAt, isNull);
    });

    test('start begins counting from the start moment', () {
      final sw = const StopwatchState().start(t0);
      expect(sw.isRunning, isTrue);
      expect(
        sw.elapsedAt(t0.add(const Duration(seconds: 12, milliseconds: 500))),
        const Duration(seconds: 12, milliseconds: 500),
      );
    });

    test('stop folds the run into accumulated time', () {
      final running = const StopwatchState().start(t0);
      final stopped = running.stop(t0.add(const Duration(seconds: 30)));

      expect(stopped.isRunning, isFalse);
      expect(stopped.startedAt, isNull);
      expect(stopped.accumulated, const Duration(seconds: 30));
      expect(
        stopped.elapsedAt(t0.add(const Duration(minutes: 5))),
        const Duration(seconds: 30),
      );
    });

    test('restarting continues from the accumulated time', () {
      final firstRun = const StopwatchState()
          .start(t0)
          .stop(t0.add(const Duration(seconds: 30)));
      final restart = t0.add(const Duration(minutes: 2));
      final secondRun = firstRun.start(restart);

      expect(
        secondRun.elapsedAt(restart.add(const Duration(seconds: 15))),
        const Duration(seconds: 45),
      );
    });

    test('toggle alternates between running and stopped', () {
      final running = const StopwatchState().toggle(t0);
      expect(running.isRunning, isTrue);

      final stopped = running.toggle(t0.add(const Duration(seconds: 5)));
      expect(stopped.isRunning, isFalse);
      expect(stopped.accumulated, const Duration(seconds: 5));
    });

    test('start and stop are no-ops when they do not apply', () {
      const idle = StopwatchState();
      final running = idle.start(t0);
      expect(identical(running.start(t0), running), isTrue);
      expect(identical(idle.stop(t0), idle), isTrue);
    });

    test('reset clears accumulated time and returns to stopped', () {
      final sw = const StopwatchState()
          .start(t0)
          .stop(t0.add(const Duration(seconds: 10)));
      final reset = sw.reset();

      expect(reset.isRunning, isFalse);
      expect(reset.accumulated, Duration.zero);
      expect(reset.elapsedAt(t0), Duration.zero);
    });

    test('a backwards clock never produces negative elapsed time', () {
      final sw = const StopwatchState().start(t0);
      expect(
        sw.elapsedAt(t0.subtract(const Duration(seconds: 5))),
        Duration.zero,
      );
    });

    test('does not mutate previous states', () {
      const initial = StopwatchState();
      final running = initial.start(t0);
      final stopped = running.stop(t0.add(const Duration(seconds: 1)));

      expect(initial.isRunning, isFalse);
      expect(running.isRunning, isTrue);
      expect(stopped.isRunning, isFalse);
      expect(stopped.accumulated, const Duration(seconds: 1));
      expect(
        stopped.elapsedAt(t0.add(const Duration(seconds: 1))),
        const Duration(seconds: 1),
      );
    });
  });
}
