import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'state/settings_controller.dart';
import 'state/world_clock_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the bundled time zone database before the first frame.
  initWorldClockData();

  // Local, on-device storage for settings and saved cities.
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ClockApp(
      settings: SettingsController(prefs),
      worldClock: WorldClockController(prefs),
    ),
  );
}
