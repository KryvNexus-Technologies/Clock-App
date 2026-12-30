import 'dart:async';

import 'package:clock_app/platform/clock_platform.dart';
import 'package:clock_core/clock_core.dart';

/// Controllable clock so controller tests never depend on wall time.
class MutableClock {
  MutableClock(this.value);

  DateTime value;

  DateTime call() => value;

  void advance(Duration duration) {
    value = value.add(duration);
  }
}

/// Test double for [ClockPlatform] that records scheduled calls and lets
/// tests emit ring events by hand.
class FakeClockPlatform implements ClockPlatform {
  final Map<String, ({Alarm alarm, DateTime at})> scheduledAlarms = {};
  final Map<String, DateTime> scheduledTimers = {};
  final StreamController<ClockRingEvent> _rings =
      StreamController<ClockRingEvent>.broadcast();

  int stopRingingCalls = 0;
  int permissionRequests = 0;

  @override
  bool get supportsBackgroundScheduling => false;

  @override
  Stream<ClockRingEvent> get rings => _rings.stream;

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> scheduleAlarm(Alarm alarm, DateTime at) async {
    scheduledAlarms[alarm.id] = (alarm: alarm, at: at);
  }

  @override
  Future<void> cancelAlarm(String alarmId) async {
    scheduledAlarms.remove(alarmId);
  }

  @override
  Future<void> scheduleTimer(
    String timerId,
    DateTime deadline, {
    String label = '',
  }) async {
    scheduledTimers[timerId] = deadline;
  }

  @override
  Future<void> cancelTimer(String timerId) async {
    scheduledTimers.remove(timerId);
  }

  @override
  Future<void> stopRinging() async {
    stopRingingCalls++;
  }

  void emit(ClockRingEvent event) {
    _rings.add(event);
  }

  Future<void> dispose() => _rings.close();
}
