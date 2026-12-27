import 'package:clock_app/app.dart';
import 'package:clock_app/state/settings_controller.dart';
import 'package:clock_app/state/world_clock_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _TestApp = ({
  SettingsController settings,
  WorldClockController worldClock,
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

  await tester.pumpWidget(ClockApp(settings: settings, worldClock: worldClock));
  // Avoid pumpAndSettle here: the world clock schedules a periodic 1 s timer.
  return (settings: settings, worldClock: worldClock, prefs: prefs);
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

  testWidgets('all tabs fit a narrow 320px phone screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpClockApp(tester);
    expect(find.text('New York'), findsOneWidget);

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
