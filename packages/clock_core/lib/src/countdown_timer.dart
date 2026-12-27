/// Immutable state of a countdown timer.
///
/// While running, the timer stores an absolute [deadline] instead of counting
/// ticks. Remaining time is always calculated from the current clock, so UI
/// ticks or a late callback can never make the timer drift.
class CountdownTimer {
  const CountdownTimer._({
    required this.duration,
    required this.remaining,
    this.deadline,
  });

  /// A fresh, idle timer that has not been started yet.
  const CountdownTimer.idle(Duration duration)
    : this._(duration: duration, remaining: duration);

  /// The total duration the timer was created with.
  final Duration duration;

  /// Remaining time while idle or paused. Ignored while running.
  final Duration remaining;

  /// The absolute moment the timer reaches zero while running.
  final DateTime? deadline;

  /// Whether the timer is currently counting down.
  bool get isRunning => deadline != null;

  /// Whether the timer is fresh and has not been started yet.
  bool get isIdle => deadline == null && remaining == duration;

  /// Whether the timer was started, then paused before finishing.
  bool get isPaused =>
      deadline == null && remaining != duration && remaining > Duration.zero;

  /// Remaining time at the given moment, clamped to zero once expired.
  Duration remainingAt(DateTime now) {
    final currentDeadline = deadline;
    if (currentDeadline == null) return remaining;
    final left = currentDeadline.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Whether the timer has reached zero by the given moment.
  bool isFinishedAt(DateTime now) => remainingAt(now) <= Duration.zero;

  /// Starts (or resumes) the timer at [now].
  ///
  /// Returns the same state if it is already running or has no time left.
  CountdownTimer start(DateTime now) {
    if (isRunning || remaining <= Duration.zero) return this;
    return CountdownTimer._(
      duration: duration,
      remaining: remaining,
      deadline: now.add(remaining),
    );
  }

  /// Freezes the remaining time at [now]. A no-op if not running.
  CountdownTimer pause(DateTime now) {
    if (!isRunning) return this;
    return CountdownTimer._(duration: duration, remaining: remainingAt(now));
  }

  /// Alias for [start] that reads naturally after [pause].
  CountdownTimer resume(DateTime now) => start(now);

  /// Returns a fresh idle timer with the original [duration].
  CountdownTimer reset() => CountdownTimer.idle(duration);
}
