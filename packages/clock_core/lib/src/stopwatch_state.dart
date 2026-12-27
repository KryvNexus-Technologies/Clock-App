/// Immutable state of a stopwatch that counts up.
///
/// Completed runs are stored in [accumulated]. The current run is stored as
/// [startedAt], so elapsed time is always computed from real timestamps.
class StopwatchState {
  const StopwatchState({this.accumulated = Duration.zero, this.startedAt});

  /// Time collected from all completed runs before the current one.
  final Duration accumulated;

  /// When the current run started, or `null` while stopped.
  final DateTime? startedAt;

  /// Whether the stopwatch is currently counting.
  bool get isRunning => startedAt != null;

  /// Total elapsed time at [now].
  Duration elapsedAt(DateTime now) {
    final start = startedAt;
    if (start == null) return accumulated;
    final delta = now.difference(start);
    return accumulated + (delta.isNegative ? Duration.zero : delta);
  }

  /// Starts the stopwatch at [now]; no-op if already running.
  StopwatchState start(DateTime now) => isRunning
      ? this
      : StopwatchState(accumulated: accumulated, startedAt: now);

  /// Stops the stopwatch at [now], folding the run into [accumulated].
  StopwatchState stop(DateTime now) =>
      isRunning ? StopwatchState(accumulated: elapsedAt(now)) : this;

  /// Starts when stopped, stops when running.
  StopwatchState toggle(DateTime now) => isRunning ? stop(now) : start(now);

  /// Returns a brand new zeroed stopwatch.
  StopwatchState reset() => const StopwatchState();
}
