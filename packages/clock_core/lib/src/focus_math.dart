/// Focus session cycle rules and daily streak calculations.
library;

/// The three phases of a pomodoro-style focus cycle.
enum FocusPhase { focus, shortBreak, longBreak }

/// Durations and rhythm of a focus cycle.
class FocusSettings {
  const FocusSettings({
    this.focusDuration = const Duration(minutes: 25),
    this.shortBreakDuration = const Duration(minutes: 5),
    this.longBreakDuration = const Duration(minutes: 15),
    this.cyclesBeforeLongBreak = 4,
  }) : assert(cyclesBeforeLongBreak >= 1);

  /// Length of one focus block.
  final Duration focusDuration;

  /// Length of a break after a normal focus block.
  final Duration shortBreakDuration;

  /// Length of the longer break after the last focus block in a set.
  final Duration longBreakDuration;

  /// How many focus blocks are completed before a long break.
  final int cyclesBeforeLongBreak;

  /// Duration of [phase].
  Duration durationFor(FocusPhase phase) {
    return switch (phase) {
      FocusPhase.focus => focusDuration,
      FocusPhase.shortBreak => shortBreakDuration,
      FocusPhase.longBreak => longBreakDuration,
    };
  }
}

/// Immutable position inside a focus cycle.
class FocusCycle {
  const FocusCycle({
    this.settings = const FocusSettings(),
    this.phase = FocusPhase.focus,
    this.completedBlocks = 0,
  });

  /// Durations and rhythm used by this cycle.
  final FocusSettings settings;

  /// The phase currently running.
  final FocusPhase phase;

  /// Focus blocks finished since the last long break.
  final int completedBlocks;

  /// Length of the phase currently running.
  Duration get currentDuration => settings.durationFor(phase);

  /// Moves to the next phase after the current one finishes.
  FocusCycle advance() {
    switch (phase) {
      case FocusPhase.focus:
        final completed = completedBlocks + 1;
        final isLongBreak = completed % settings.cyclesBeforeLongBreak == 0;
        return FocusCycle(
          settings: settings,
          phase: isLongBreak ? FocusPhase.longBreak : FocusPhase.shortBreak,
          completedBlocks: completed,
        );
      case FocusPhase.shortBreak:
        return FocusCycle(
          settings: settings,
          phase: FocusPhase.focus,
          completedBlocks: completedBlocks,
        );
      case FocusPhase.longBreak:
        return FocusCycle(settings: settings);
    }
  }

  /// Starts the cycle over from the first focus block.
  FocusCycle reset() => FocusCycle(settings: settings);
}

/// Result of a daily streak calculation.
class StreakResult {
  const StreakResult({required this.current, required this.longest});

  /// Days in a row up to today (or yesterday, so an unfinished day does not
  /// break the streak).
  final int current;

  /// Longest run of consecutive active days ever recorded.
  final int longest;

  @override
  bool operator ==(Object other) =>
      other is StreakResult &&
      other.current == current &&
      other.longest == longest;

  @override
  int get hashCode => Object.hash(current, longest);

  @override
  String toString() => 'StreakResult(current: $current, longest: $longest)';
}

/// Computes current and longest daily streaks from [activeDays].
///
/// Only the calendar date part of each entry matters; times, duplicates and
/// ordering are ignored. [today] defines the present day.
StreakResult calculateStreak(
  Iterable<DateTime> activeDays, {
  required DateTime today,
}) {
  final days = activeDays
      .map((d) => DateTime.utc(d.year, d.month, d.day))
      .toSet();
  if (days.isEmpty) return const StreakResult(current: 0, longest: 0);

  final sorted = days.toList()..sort();

  var longest = 1;
  var run = 1;
  for (var i = 1; i < sorted.length; i++) {
    final gap = sorted[i].difference(sorted[i - 1]).inDays;
    if (gap == 1) {
      run++;
      if (run > longest) longest = run;
    } else {
      run = 1;
    }
  }

  final todayUtc = DateTime.utc(today.year, today.month, today.day);
  var cursor = days.contains(todayUtc)
      ? todayUtc
      : todayUtc.subtract(const Duration(days: 1));
  var current = 0;
  while (days.contains(cursor)) {
    current++;
    cursor = cursor.subtract(const Duration(days: 1));
  }

  return StreakResult(current: current, longest: longest);
}
