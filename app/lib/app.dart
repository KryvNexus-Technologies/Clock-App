import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'state/alarm_controller.dart';
import 'state/settings_controller.dart';
import 'state/timer_controller.dart';
import 'state/world_clock_controller.dart';

/// Seed colour used to generate the light and dark colour schemes.
const Color _seedColor = Color(0xFF3D5AFE);

/// Root widget of the app.
///
/// It listens to [SettingsController] so changing the theme rebuilds the
/// whole [MaterialApp] immediately.
class ClockApp extends StatelessWidget {
  const ClockApp({
    super.key,
    required this.settings,
    required this.worldClock,
    required this.alarms,
    required this.timer,
  });

  final SettingsController settings;
  final WorldClockController worldClock;
  final AlarmController alarms;
  final TimerController timer;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'krynara clock',
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          home: HomeShell(
            settings: settings,
            worldClock: worldClock,
            alarms: alarms,
            timer: timer,
          ),
        );
      },
    );
  }
}

ThemeData _buildTheme(Brightness brightness) {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
  );
}
