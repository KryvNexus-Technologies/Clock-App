import 'package:clock_app/app.dart';
import 'package:clock_app/platform/clock_platform.dart';
import 'package:clock_app/state/alarm_controller.dart';
import 'package:clock_app/state/settings_controller.dart';
import 'package:clock_app/state/timer_controller.dart';
import 'package:clock_app/state/world_clock_controller.dart';
import 'package:clock_core/clock_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_clock_platform.dart';

typedef _TestApp = ({
  SettingsController settings,
  WorldClockController worldClock,
  AlarmController alarms,
  TimerController timer,
  FakeClockPlatform platform,
  MutableClock clock,
  SharedPreferences prefs,
});

Future<_TestApp> _pumpClockApp(
  WidgetTester tester, {
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(prefs);
  final worldClock = WorldClockController(prefs);
  // Fixed Monday 08:00 so scheduling expectations are deterministic.
  final clock = MutableClock(DateTime(2026, 6, 15, 8));
  final platform = FakeClockPlatform();
  final alarms = AlarmController(
    prefs: prefs,
    platform: platform,
    now: clock.call,
  );
  final timer = TimerController(platform: platform, now: clock.call);

  await tester.pumpWidget(
    ClockApp(
      settings: settings,
      worldClock: worldClock,
      alarms: alarms,
      timer: timer,
    ),
  );
  // Avoid pumpAndSettle here: the world clock schedules a periodic 1 s timer.
  return (
    settings: settings,
    worldClock: worldClock,
    alarms: alarms,
    timer: timer,
    platform: platform,
    clock: clock,
    prefs: prefs,
  );
}

void main() {
  testWidgets('world clock shows local time and default cities', (
    tester,
  ) async {
    await _pumpClockApp(tester);

    expect(find.text('World Clock'), findsNWidgets(2)); // app bar + nav label
    expect(find.textContaining('LOCAL TIME'), findsOneWidget);
    expect(find.text('New York'), findsOneWidget);
    expect(find.text('London'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Tokyo'), 200);
    expect(find.text('Tokyo'), findsOneWidget);
  });

  testWidgets('stopwatch starts, records laps, stops and resets', (
    tester,
  ) async {
    await _pumpClockApp(tester);

    await tester.tap(find.text('Stopwatch'));
    await tester.pump();

    expect(find.text('00:00.00'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Lap'), findsOneWidget);

    await tester.tap(find.text('Lap'));
    await tester.pump();
    expect(find.text('Lap 1'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(find.text('00:00.00'), findsOneWidget);
    expect(find.text('Lap 1'), findsNothing);
  });

  testWidgets('settings change theme and time format and persist', (
    tester,
  ) async {
    final app = await _pumpClockApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('24-hour clock'), findsOneWidget);
    expect(find.text('Show seconds'), findsOneWidget);

    await tester.tap(find.text('24-hour clock'));
    await tester.pump();
    expect(app.settings.use24Hour, isFalse);
    expect(app.prefs.getBool('settings.use24Hour'), isFalse);

    await tester.tap(find.text('Show seconds'));
    await tester.pump();
    expect(app.settings.showSeconds, isFalse);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(app.settings.themeMode, ThemeMode.dark);
    expect(app.prefs.getString('settings.themeMode'), 'dark');

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);
  });

  testWidgets('12-hour format hides seconds on the world clock', (
    tester,
  ) async {
    await _pumpClockApp(
      tester,
      initialPrefs: {
        'settings.use24Hour': false,
        'settings.showSeconds': false,
      },
    );

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();

    // Times use the 12-hour form like "2:05 PM" with no seconds.
    expect(
      texts.where((t) => RegExp(r'^\d{1,2}:\d{2} [AP]M$').hasMatch(t)),
      isNotEmpty,
    );
    // No 24-hour times ("14:05" / "14:05:09") or 12-hour times with seconds.
    expect(
      texts.where((t) => RegExp(r'^\d{2}:\d{2}(:\d{2})?$').hasMatch(t)),
      isEmpty,
    );
    expect(
      texts.where((t) => RegExp(r'^\d{1,2}:\d{2}:\d{2} [AP]M$').hasMatch(t)),
      isEmpty,
    );
  });

  testWidgets('adding and removing a city updates and persists the list', (
    tester,
  ) async {
    final app = await _pumpClockApp(tester);

    await tester.tap(find.byTooltip('Add city'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.widgetWithText(AppBar, 'Add city'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'paris');
    await tester.pump();
    expect(find.text('Paris'), findsOneWidget);

    await tester.tap(find.text('Paris'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.widgetWithText(AppBar, 'Add city'), findsNothing);
    expect(app.worldClock.contains('paris'), isTrue);
    expect(app.prefs.getStringList('worldClock.cityIds'), contains('paris'));

    // The new city is appended at the bottom of the list, so scroll to it.
    await tester.scrollUntilVisible(find.text('Paris'), 200);
    expect(find.text('Paris'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Paris'));
    await tester.pump();
    expect(find.text('Paris'), findsNothing);
    expect(app.worldClock.contains('paris'), isFalse);
  });

  testWidgets('alarm screen creates, toggles, persists and deletes an alarm', (
    tester,
  ) async {
    final app = await _pumpClockApp(tester);

    await tester.tap(find.text('Alarm'));
    await tester.pump();
    expect(find.text('No alarms yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Add alarm'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('New alarm'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Wake up');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(app.alarms.alarms, hasLength(1));
    final alarm = app.alarms.alarms.single;
    expect(alarm.label, 'Wake up');
    expect(find.text('Wake up'), findsOneWidget);
    expect(find.text('Every day'), findsOneWidget);
    expect(app.platform.scheduledAlarms, contains(alarm.id));
    expect(app.prefs.getStringList('alarms.items'), hasLength(1));

    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump();
    expect(app.alarms.alarms.single.enabled, isFalse);
    expect(app.platform.scheduledAlarms, isNot(contains(alarm.id)));

    await tester.tap(find.byTooltip('Delete alarm'));
    await tester.pump();
    expect(app.alarms.alarms, isEmpty);
    expect(find.text('No alarms yet'), findsOneWidget);
  });

  testWidgets('timer selects a preset, starts, rings and dismisses', (
    tester,
  ) async {
    final app = await _pumpClockApp(tester);

    await tester.tap(find.text('Timer'));
    await tester.pump();
    expect(find.text('05:00'), findsOneWidget);

    await tester.tap(find.text('1m'));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Pause'), findsOneWidget);
    expect(
      app.platform.scheduledTimers[TimerController.timerId],
      app.clock.value.add(const Duration(minutes: 1)),
    );

    // Move the injected clock to the deadline; the ticker repaints at 00:00.
    app.clock.advance(const Duration(minutes: 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('00:00'), findsOneWidget);

    app.platform.emit(
      ClockRingEvent(kind: ClockRingKind.timer, firedAt: app.clock.value),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Timer done'), findsOneWidget);

    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Timer done'), findsNothing);
    expect(find.text('01:00'), findsOneWidget);
    expect(app.timer.isRinging, isFalse);
  });

  testWidgets('ringing alarm overlay snoozes and dismisses', (tester) async {
    final app = await _pumpClockApp(tester);
    final alarm = await app.alarms.createAlarm(
      time: const ClockTime(7, 30),
      label: 'Wake up',
      weekdays: {DateTime.monday, DateTime.tuesday},
    );
    await tester.pump();

    void ring() {
      app.platform.emit(
        ClockRingEvent(
          kind: ClockRingKind.alarm,
          alarmId: alarm.id,
          label: alarm.label,
          firedAt: app.clock.value,
        ),
      );
    }

    ring();
    await tester.pump();
    await tester.pump();
    expect(find.text('Snooze 5 min'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);

    await tester.tap(find.text('Snooze 5 min'));
    await tester.pump();
    await tester.pump();
    expect(app.alarms.ringingAlarm, isNull);
    expect(
      app.platform.scheduledAlarms[alarm.id]!.at,
      app.clock.value.add(const Duration(minutes: 5)),
    );
    expect(app.platform.stopRingingCalls, 1);

    ring();
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    await tester.pump();
    expect(app.alarms.ringingAlarm, isNull);
    expect(find.text('Snooze 5 min'), findsNothing);
    expect(
      app.platform.scheduledAlarms[alarm.id]!.at,
      nextOccurrence(alarm, app.clock.value),
    );
  });

  testWidgets('all tabs fit a narrow 320px phone screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpClockApp(tester);
    expect(find.text('New York'), findsOneWidget);

    await tester.tap(find.text('Alarm'));
    await tester.pump();
    expect(find.text('No alarms yet'), findsOneWidget);

    await tester.tap(find.text('Timer'));
    await tester.pump();
    expect(find.text('05:00'), findsOneWidget);

    await tester.tap(find.text('Stopwatch'));
    await tester.pump();
    expect(find.text('Start'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('24-hour clock'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(find.text('24-hour clock'), findsOneWidget);
  });

  testWidgets('empty city list shows the empty state with add button', (
    tester,
  ) async {
    await _pumpClockApp(
      tester,
      initialPrefs: {'worldClock.cityIds': <String>[]},
    );

    expect(find.text('No cities yet'), findsOneWidget);
    final addButton = find.widgetWithText(FilledButton, 'Add city');
    expect(addButton, findsOneWidget);

    await tester.tap(addButton);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.widgetWithText(AppBar, 'Add city'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add city'), findsNothing);
  });
}
