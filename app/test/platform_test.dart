import 'package:clock_app/platform/clock_platform.dart';
import 'package:clock_app/platform/in_process_clock_platform.dart';
import 'package:clock_core/clock_core.dart';
import 'package:flutter_test/flutter_test.dart';

const Alarm _alarm = Alarm(
  id: 'a1',
  time: ClockTime(7, 30),
  label: 'Wake up',
);

void main() {
  group('InProcessClockPlatform', () {
    test('reports foreground-only scheduling and grants permissions', () async {
      final platform = InProcessClockPlatform();
      addTearDown(platform.dispose);

      expect(platform.supportsBackgroundScheduling, isFalse);
      expect(await platform.requestPermissions(), isTrue);
    });

    test('fires an alarm whose trigger time has passed', () async {
      final platform = InProcessClockPlatform();
      addTearDown(platform.dispose);
      final events = <ClockRingEvent>[];
      final sub = platform.rings.listen(events.add);
      addTearDown(sub.cancel);

      await platform.scheduleAlarm(
        _alarm,
        DateTime.now().subtract(const Duration(seconds: 1)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(events, hasLength(1));
      expect(events.single.kind, ClockRingKind.alarm);
      expect(events.single.alarmId, 'a1');
      expect(events.single.label, 'Wake up');
    });

    test('rescheduling replaces the previous alarm for the same id', () async {
      final platform = InProcessClockPlatform();
      addTearDown(platform.dispose);
      final events = <ClockRingEvent>[];
      final sub = platform.rings.listen(events.add);
      addTearDown(sub.cancel);

      await platform.scheduleAlarm(
        _alarm,
        DateTime.now().add(const Duration(hours: 1)),
      );
      await platform.scheduleAlarm(
        _alarm.copyWith(label: 'Updated'),
        DateTime.now().subtract(const Duration(seconds: 1)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(events, hasLength(1));
      expect(events.single.label, 'Updated');
    });

    test('cancelled alarms never fire', () async {
      final platform = InProcessClockPlatform();
      addTearDown(platform.dispose);
      final events = <ClockRingEvent>[];
      final sub = platform.rings.listen(events.add);
      addTearDown(sub.cancel);

      await platform.scheduleAlarm(
        _alarm,
        DateTime.now().subtract(const Duration(seconds: 1)),
      );
      await platform.cancelAlarm(_alarm.id);
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(events, isEmpty);
    });

    test('fires timers and honours cancellation', () async {
      final platform = InProcessClockPlatform();
      addTearDown(platform.dispose);
      final events = <ClockRingEvent>[];
      final sub = platform.rings.listen(events.add);
      addTearDown(sub.cancel);

      await platform.scheduleTimer(
        'countdown',
        DateTime.now().subtract(const Duration(seconds: 1)),
        label: 'Tea',
      );
      await platform.scheduleTimer(
        'cancelled',
        DateTime.now().subtract(const Duration(seconds: 1)),
      );
      await platform.cancelTimer('cancelled');
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(events, hasLength(1));
      expect(events.single.kind, ClockRingKind.timer);
      expect(events.single.label, 'Tea');
    });
  });
}
