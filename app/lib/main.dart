import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'platform/in_process_clock_platform.dart';
import 'state/alarm_controller.dart';
import 'state/settings_controller.dart';
import 'state/timer_controller.dart';
import 'state/world_clock_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load the bundled time zone database before the first frame.
  initWorldClockData();

  // Local, on-device storage for settings, saved cities and alarms.
  final prefs = await SharedPreferences.getInstance();

  // Foreground-capable scheduler. The Phase 2 Android Kotlin adapter will
  // implement the same ClockPlatform interface and replace this line.
  final platform = InProcessClockPlatform();

  runApp(
    ClockApp(
      settings: SettingsController(prefs),
      worldClock: WorldClockController(prefs),
      alarms: AlarmController(prefs: prefs, platform: platform),
      timer: TimerController(platform: platform),
    ),
  );
}
