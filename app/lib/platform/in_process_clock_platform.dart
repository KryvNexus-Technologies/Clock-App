import 'dart:async';

import 'package:clock_core/clock_core.dart';

import 'clock_platform.dart';

/// Default [ClockPlatform] backed by Dart [Timer]s.
///
/// Works on every platform Flutter targets while the app process is alive:
/// enough to build and test alarm/timer flows today. It cannot fire after the
/// app is backgrounded or killed, hence [supportsBackgroundScheduling] is
/// `false`; Phase 2's Android adapter replaces it behind the same interface.
class InProcessClockPlatform implements ClockPlatform {
  InProcessClockPlatform({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final StreamController<ClockRingEvent> _rings =
      StreamController<ClockRingEvent>.broadcast();
  final Map<String, Timer> _alarmTimers = {};
  final Map<String, Alarm> _pendingAlarms = {};
  final Map<String, Timer> _timerTimers = {};
  final Map<String, String> _timerLabels = {};

  @override
  bool get supportsBackgroundScheduling => false;

  @override
  Stream<ClockRingEvent> get rings => _rings.stream;

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleAlarm(Alarm alarm, DateTime at) async {
    _cancelAlarmTimer(alarm.id);
    _pendingAlarms[alarm.id] = alarm;
    final delay = at.difference(_now());
    _alarmTimers[alarm.id] = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => _fireAlarm(alarm.id),
    );
  }

  @override
  Future<void> cancelAlarm(String alarmId) async {
    _cancelAlarmTimer(alarmId);
  }

  @override
  Future<void> scheduleTimer(
    String timerId,
    DateTime deadline, {
    String label = '',
  }) async {
    _cancelTimerTimer(timerId);
    _timerLabels[timerId] = label;
    final delay = deadline.difference(_now());
    _timerTimers[timerId] = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => _fireTimer(timerId, label),
    );
  }

  @override
  Future<void> cancelTimer(String timerId) async {
    _cancelTimerTimer(timerId);
  }

  @override
  Future<void> stopRinging() async {}

  void _fireAlarm(String alarmId) {
    _alarmTimers.remove(alarmId);
    final alarm = _pendingAlarms.remove(alarmId);
    if (alarm == null) return;
    _emit(
      ClockRingEvent(
        kind: ClockRingKind.alarm,
        alarmId: alarm.id,
        label: alarm.label,
        firedAt: _now(),
      ),
    );
  }

  void _fireTimer(String timerId, String label) {
    _timerTimers.remove(timerId);
    final storedLabel = _timerLabels.remove(timerId) ?? label;
    _emit(
      ClockRingEvent(kind: ClockRingKind.timer, label: storedLabel, firedAt: _now()),
    );
  }

  void _cancelAlarmTimer(String alarmId) {
    _alarmTimers.remove(alarmId)?.cancel();
    _pendingAlarms.remove(alarmId);
  }

  void _cancelTimerTimer(String timerId) {
    _timerTimers.remove(timerId)?.cancel();
    _timerLabels.remove(timerId);
  }

  void _emit(ClockRingEvent event) {
    if (!_rings.isClosed) _rings.add(event);
  }

  /// Cancels every pending schedule and closes the ring stream.
  Future<void> dispose() async {
    for (final timer in _alarmTimers.values) {
      timer.cancel();
    }
    for (final timer in _timerTimers.values) {
      timer.cancel();
    }
    _alarmTimers.clear();
    _pendingAlarms.clear();
    _timerTimers.clear();
    _timerLabels.clear();
    await _rings.close();
  }
}
