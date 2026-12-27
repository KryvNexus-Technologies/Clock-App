import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'state/settings_controller.dart';
import 'state/world_clock_controller.dart';

/// Seed colour used to generate the light and dark colour schemes.
const Color _seedColor = Color(0xFF3D5AFE);

/// Root widget of the app.
///
/// It listens to [SettingsController] so changing the theme rebuilds the
/// whole [MaterialApp] immediately.
class ClockApp extends StatelessWidget {
  const ClockApp({super.key, required this.settings, required this.worldClock});

  final SettingsController settings;
  final WorldClockController worldClock;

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
          home: HomeShell(settings: settings, worldClock: worldClock),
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
