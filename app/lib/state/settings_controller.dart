import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the user's display preferences and saves them on the device.
///
/// Extending [ChangeNotifier] lets widgets listen for changes: whenever a
/// setter runs it saves the new value and calls [notifyListeners].
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    _themeMode = _parseThemeMode(_prefs.getString(_themeModeKey));
    _use24Hour = _prefs.getBool(_use24HourKey) ?? true;
    _showSeconds = _prefs.getBool(_showSecondsKey) ?? true;
  }

  static const String _themeModeKey = 'settings.themeMode';
  static const String _use24HourKey = 'settings.use24Hour';
  static const String _showSecondsKey = 'settings.showSeconds';

  final SharedPreferences _prefs;

  late ThemeMode _themeMode;
  late bool _use24Hour;
  late bool _showSeconds;

  /// Whether the app follows the system theme, or forces light/dark.
  ThemeMode get themeMode => _themeMode;

  /// Whether times use the 24-hour format (`14:05`) instead of 12-hour.
  bool get use24Hour => _use24Hour;

  /// Whether seconds are displayed on the world clock.
  bool get showSeconds => _showSeconds;

  void setThemeMode(ThemeMode value) {
    if (value == _themeMode) return;
    _themeMode = value;
    unawaited(_prefs.setString(_themeModeKey, value.name));
    notifyListeners();
  }

  void setUse24Hour(bool value) {
    if (value == _use24Hour) return;
    _use24Hour = value;
    unawaited(_prefs.setBool(_use24HourKey, value));
    notifyListeners();
  }

  void setShowSeconds(bool value) {
    if (value == _showSeconds) return;
    _showSeconds = value;
    unawaited(_prefs.setBool(_showSecondsKey, value));
    notifyListeners();
  }

  static ThemeMode _parseThemeMode(String? value) {
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.system,
    );
  }
}
