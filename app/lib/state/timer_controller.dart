import 'dart:async';

import 'package:clock_core/clock_core.dart';
import 'package:flutter/foundation.dart';

import '../platform/clock_platform.dart';

/// Runs the single countdown timer and schedules its expiry through a
/// [ClockPlatform].
///
/// All timing math lives in [CountdownTimer]: state is stored as an absolute
/// deadline, so pausing, resuming and late callbacks can never drift. The
/// controller only mirrors the state and tells the platform when to fire.
class TimerController extends ChangeNotifier {
  TimerController({required this._platform, DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _timer = CountdownTimer.idle(presetDurations[1]);
    _ringSubscription = _platform.rings.listen(_handleRing);
  }

  /// Identifier used when talking to the platform for this timer.
  static const String timerId = 'countdown';

  /// Quick-pick durations offered on the timer screen.
  static const List<Duration> presetDurations = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 25),
    Duration(minutes: 30),
    Duration(hours: 1),
  ];

  final ClockPlatform _platform;
  final DateTime Function() _now;
  late final StreamSubscription<ClockRingEvent> _ringSubscription;

  late CountdownTimer _timer;
  bool _ringing = false;

  /// The underlying drift-free timer state.
  CountdownTimer get timer => _timer;

  /// Duration currently configured on the timer (preset or resumed).
  Duration get selectedDuration => _timer.duration;

  /// Remaining time at the current moment.
  Duration get remaining => _timer.remainingAt(_now());

  /// Whether the timer is actively counting down.
  bool get isRunning => _timer.isRunning;

  /// Whether the timer has reached zero and is waiting to be dismissed.
  bool get isRinging => _ringing;

  /// Chooses a new duration. Ignored while running or ringing.
  void selectDuration(Duration duration) {
    if (_timer.isRunning || _ringing || duration <= Duration.zero) return;
    _timer = CountdownTimer.idle(duration);
    notifyListeners();
  }

  /// Starts or resumes the countdown and schedules its expiry.
  Future<void> start() async {
    if (_ringing) return;
    final next = _timer.start(_now());
    if (identical(next, _timer)) return;
    _timer = next;
    notifyListeners();
    await _platform.scheduleTimer(timerId, _timer.deadline!);
  }

  /// Pauses a running timer, freezing the remaining time and cancelling the
  /// platform schedule.
  Future<void> pause() async {
    if (!_timer.isRunning) return;
    _timer = _timer.pause(_now());
    notifyListeners();
    await _platform.cancelTimer(timerId);
  }

  /// Stops and resets the timer to its configured duration.
  Future<void> reset() async {
    if (_ringing) {
      _ringing = false;
      await _platform.stopRinging();
    }
    if (_timer.isRunning) {
      await _platform.cancelTimer(timerId);
    }
    _timer = CountdownTimer.idle(_timer.duration);
    notifyListeners();
  }

  /// Dismisses the finished timer and returns it to its configured duration.
  Future<void> dismissRinging() async {
    if (!_ringing) return;
    _ringing = false;
    await _platform.stopRinging();
    _timer = CountdownTimer.idle(_timer.duration);
    notifyListeners();
  }

  void _handleRing(ClockRingEvent event) {
    if (event.kind != ClockRingKind.timer || _ringing) return;
    // Ignore stale events, e.g. one delivered just after the user reset.
    if (!_timer.isFinishedAt(_now())) return;
    _ringing = true;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_ringSubscription.cancel());
    super.dispose();
  }
}
