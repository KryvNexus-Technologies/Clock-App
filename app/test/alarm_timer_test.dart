import 'package:clock_app/platform/clock_platform.dart';
import 'package:clock_app/state/alarm_controller.dart';
import 'package:clock_app/state/timer_controller.dart';
import 'package:clock_core/clock_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_clock_platform.dart';

Future<SharedPreferences> _mockPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

DateTime get _mondayMorning => DateTime(2026, 6, 15, 8);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AlarmController', () {
    test('creates an alarm, schedules its next occurrence and persists it', () async {
      final prefs = await _mockPrefs();
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final clock = MutableClock(_mondayMorning);
      final controller = AlarmController(
        prefs: prefs,
        platform: platform,
        now: clock.call,
      );
      addTearDown(controller.dispose);

      final alarm = await controller.createAlarm(
        time: const ClockTime(7, 30),
        label: '  Wake up  ',
        weekdays: {DateTime.monday, DateTime.wednesday},
      );

      expect(alarm.label, 'Wake up');
      expect(alarm.enabled, isTrue);
      expect(controller.alarms, hasLength(1));
      // Monday 07:30 already passed at Monday 08:00, so Wednesday is next.
      expect(
        platform.scheduledAlarms[alarm.id]!.at,
        DateTime(2026, 6, 17, 7, 30),
      );
      expect(prefs.getStringList('alarms.items'), hasLength(1));

      final reloaded = AlarmController(
        prefs: prefs,
        platform: platform,
        now: clock.call,
      );
      addTearDown(reloaded.dispose);
      expect(reloaded.alarms, hasLength(1));
      expect(reloaded.alarms.single.id, alarm.id);
      expect(reloaded.alarms.single.time, const ClockTime(7, 30));
      expect(reloaded.alarms.single.weekdays, {
        DateTime.monday,
        DateTime.wednesday,
      });
      expect(reloaded.alarms.single.label, 'Wake up');
    });

    test('disabling cancels the schedule and enabling re-arms it', () async {
      final prefs = await _mockPrefs();
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final controller = AlarmController(
        prefs: prefs,
        platform: platform,
        now: MutableClock(_mondayMorning).call,
      );
      addTearDown(controller.dispose);

      final alarm = await controller.createAlarm(
        time: const ClockTime(9, 0),
      );
      expect(platform.scheduledAlarms, contains(alarm.id));

      await controller.setEnabled(alarm.id, false);
      expect(controller.alarms.single.enabled, isFalse);
      expect(platform.scheduledAlarms, isNot(contains(alarm.id)));

      await controller.setEnabled(alarm.id, true);
      expect(controller.alarms.single.enabled, isTrue);
      expect(
        platform.scheduledAlarms[alarm.id]!.at,
        DateTime(2026, 6, 15, 9),
      );
    });

    test('deleting removes the alarm and cancels its schedule', () async {
      final prefs = await _mockPrefs();
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final controller = AlarmController(
        prefs: prefs,
        platform: platform,
        now: MutableClock(_mondayMorning).call,
      );
      addTearDown(controller.dispose);

      final alarm = await controller.createAlarm(
        time: const ClockTime(9, 0),
      );
      await controller.deleteAlarm(alarm.id);

      expect(controller.alarms, isEmpty);
      expect(platform.scheduledAlarms, isEmpty);
      expect(prefs.getStringList('alarms.items'), isEmpty);
    });

    test('ringing supports snooze and dismiss', () async {
      final prefs = await _mockPrefs();
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final clock = MutableClock(_mondayMorning);
      final controller = AlarmController(
        prefs: prefs,
        platform: platform,
        now: clock.call,
      );
      addTearDown(controller.dispose);

      final alarm = await controller.createAlarm(
        time: const ClockTime(7, 30),
        label: 'Wake up',
      );
      platform.emit(
        ClockRingEvent(
          kind: ClockRingKind.alarm,
          alarmId: alarm.id,
          label: alarm.label,
          firedAt: clock.value,
        ),
      );
      await pumpEventQueue();
      expect(controller.ringingAlarm?.id, alarm.id);

      await controller.snoozeRinging();
      expect(controller.ringingAlarm, isNull);
      expect(platform.stopRingingCalls, 1);
      expect(
        platform.scheduledAlarms[alarm.id]!.at,
        clock.value.add(const Duration(minutes: 5)),
      );

      platform.emit(
        ClockRingEvent(
          kind: ClockRingKind.alarm,
          alarmId: alarm.id,
          firedAt: clock.value,
        ),
      );
      await pumpEventQueue();
      expect(controller.ringingAlarm?.id, alarm.id);

      await controller.dismissRinging();
      expect(controller.ringingAlarm, isNull);
      expect(platform.stopRingingCalls, 2);
      expect(
        platform.scheduledAlarms[alarm.id]!.at,
        nextOccurrence(alarm, clock.value),
      );
    });

    test('ignores malformed stored entries but keeps valid ones', () async {
      final now = _mondayMorning;
      final valid = await _mockPrefs({
        'alarms.items': [
          'not json',
          '{"id":"bad","hour":99,"minute":0,"weekdays":[1],"enabled":true}',
          '{"id":"ok","hour":6,"minute":15,"label":"Run","weekdays":[1,7],"enabled":false}',
        ],
      });
      final controller = AlarmController(
        prefs: valid,
        platform: FakeClockPlatform(),
        now: () => now,
      );
      addTearDown(controller.dispose);

      expect(controller.alarms, hasLength(1));
      expect(controller.alarms.single.id, 'ok');
      expect(controller.alarms.single.time, const ClockTime(6, 15));
      expect(controller.alarms.single.weekdays, {1, 7});
      expect(controller.alarms.single.enabled, isFalse);
    });
  });

  group('TimerController', () {
    test('start schedules a deadline and pause cancels it', () async {
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final clock = MutableClock(_mondayMorning);
      final controller = TimerController(platform: platform, now: clock.call);
      addTearDown(controller.dispose);

      expect(controller.selectedDuration, const Duration(minutes: 5));
      expect(controller.timer.isIdle, isTrue);

      controller.selectDuration(const Duration(minutes: 1));
      await controller.start();
      expect(controller.isRunning, isTrue);
      expect(
        platform.scheduledTimers[TimerController.timerId],
        clock.value.add(const Duration(minutes: 1)),
      );

      clock.advance(const Duration(seconds: 20));
      await controller.pause();
      expect(controller.isRunning, isFalse);
      expect(controller.timer.isPaused, isTrue);
      expect(controller.remaining, const Duration(seconds: 40));
      expect(platform.scheduledTimers, isEmpty);

      // Resuming continues from the paused remaining time.
      clock.advance(const Duration(seconds: 10));
      await controller.start();
      expect(
        platform.scheduledTimers[TimerController.timerId],
        clock.value.add(const Duration(seconds: 40)),
      );
    });

    test('a timer ring can be dismissed and resets to its duration', () async {
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final clock = MutableClock(_mondayMorning);
      final controller = TimerController(platform: platform, now: clock.call);
      addTearDown(controller.dispose);

      controller.selectDuration(const Duration(minutes: 1));
      await controller.start();
      clock.advance(const Duration(minutes: 1));

      platform.emit(
        ClockRingEvent(kind: ClockRingKind.timer, firedAt: clock.value),
      );
      await pumpEventQueue();
      expect(controller.isRinging, isTrue);
      expect(controller.remaining, Duration.zero);

      await controller.dismissRinging();
      expect(controller.isRinging, isFalse);
      expect(controller.timer.isIdle, isTrue);
      expect(controller.selectedDuration, const Duration(minutes: 1));
      expect(platform.stopRingingCalls, 1);
    });

    test('reset cancels a running timer and restores the duration', () async {
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final controller = TimerController(
        platform: platform,
        now: MutableClock(_mondayMorning).call,
      );
      addTearDown(controller.dispose);

      await controller.start();
      expect(platform.scheduledTimers, isNotEmpty);

      await controller.reset();
      expect(controller.timer.isIdle, isTrue);
      expect(platform.scheduledTimers, isEmpty);
    });

    test('ignores stale ring events after a reset', () async {
      final platform = FakeClockPlatform();
      addTearDown(platform.dispose);
      final clock = MutableClock(_mondayMorning);
      final controller = TimerController(platform: platform, now: clock.call);
      addTearDown(controller.dispose);

      await controller.start();
      await controller.reset();
      clock.advance(const Duration(minutes: 10));

      platform.emit(
        ClockRingEvent(kind: ClockRingKind.timer, firedAt: clock.value),
      );
      await pumpEventQueue();
      expect(controller.isRinging, isFalse);
    });
  });
}
