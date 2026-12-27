import 'package:clock_app/state/settings_controller.dart';
import 'package:clock_app/state/world_clock_controller.dart';
import 'package:clock_core/clock_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _mockPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsController', () {
    test('uses defaults when nothing is stored', () async {
      final controller = SettingsController(await _mockPrefs());

      expect(controller.themeMode, ThemeMode.system);
      expect(controller.use24Hour, isTrue);
      expect(controller.showSeconds, isTrue);
    });

    test('loads stored values and ignores unknown theme names', () async {
      final loaded = SettingsController(
        await _mockPrefs({
          'settings.themeMode': 'dark',
          'settings.use24Hour': false,
          'settings.showSeconds': false,
        }),
      );
      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.use24Hour, isFalse);
      expect(loaded.showSeconds, isFalse);

      final unknown = SettingsController(
        await _mockPrefs({'settings.themeMode': 'sepia'}),
      );
      expect(unknown.themeMode, ThemeMode.system);
    });

    test('setters update state, persist and notify only on change', () async {
      final prefs = await _mockPrefs();
      final controller = SettingsController(prefs);
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.setThemeMode(ThemeMode.light);
      controller.setUse24Hour(false);
      controller.setShowSeconds(false);
      controller.setThemeMode(ThemeMode.light); // same value, no notify
      expect(notifications, 3);

      // A fresh controller reads back the persisted values.
      final reloaded = SettingsController(prefs);
      expect(reloaded.themeMode, ThemeMode.light);
      expect(reloaded.use24Hour, isFalse);
      expect(reloaded.showSeconds, isFalse);
    });
  });

  group('WorldClockController', () {
    test('starts with default cities when nothing is stored', () async {
      final controller = WorldClockController(await _mockPrefs());

      expect(controller.cities.map((c) => c.id), [
        'new-york',
        'london',
        'tokyo',
      ]);
      expect(controller.isEmpty, isFalse);
    });

    test(
      'respects a stored empty list instead of restoring defaults',
      () async {
        final controller = WorldClockController(
          await _mockPrefs({'worldClock.cityIds': <String>[]}),
        );

        expect(controller.isEmpty, isTrue);
        expect(controller.cities, isEmpty);
      },
    );

    test('filters unknown stored ids and keeps stored order', () async {
      final controller = WorldClockController(
        await _mockPrefs({
          'worldClock.cityIds': ['paris', 'atlantis', 'new-delhi'],
        }),
      );

      expect(controller.cities.map((c) => c.id), ['paris', 'new-delhi']);
    });

    test('addCity ignores duplicates and persists the new city', () async {
      final prefs = await _mockPrefs();
      final controller = WorldClockController(prefs);
      final paris = worldClockCityById('paris')!;

      expect(controller.addCity(paris), isTrue);
      expect(controller.addCity(paris), isFalse);
      expect(controller.cities.length, 4);
      expect(prefs.getStringList('worldClock.cityIds'), [
        'new-york',
        'london',
        'tokyo',
        'paris',
      ]);
      expect(controller.availableCities.any((c) => c.id == 'paris'), isFalse);
    });

    test('removeCity reports missing ids and persists removal', () async {
      final prefs = await _mockPrefs();
      final controller = WorldClockController(prefs);

      expect(controller.removeCity('paris'), isFalse);
      expect(controller.removeCity('london'), isTrue);
      expect(controller.cities.map((c) => c.id), ['new-york', 'tokyo']);
      expect(prefs.getStringList('worldClock.cityIds'), ['new-york', 'tokyo']);

      final reloaded = WorldClockController(prefs);
      expect(reloaded.cities.map((c) => c.id), ['new-york', 'tokyo']);
    });

    test('notifies listeners on add and remove', () async {
      final controller = WorldClockController(await _mockPrefs());
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.addCity(worldClockCityById('paris')!);
      controller.removeCity('paris');
      controller.removeCity('paris'); // missing, no notification

      expect(notifications, 2);
    });
  });
}
