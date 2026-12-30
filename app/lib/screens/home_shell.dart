import 'package:material_ui/material_ui.dart';

import '../state/alarm_controller.dart';
import '../state/settings_controller.dart';
import '../state/timer_controller.dart';
import '../state/world_clock_controller.dart';
import 'alarms_screen.dart';
import 'ringing_overlay.dart';
import 'settings_screen.dart';
import 'stopwatch_screen.dart';
import 'timer_screen.dart';
import 'world_clock_screen.dart';

/// Bottom-navigation shell hosting the app's main screens.
///
/// An [IndexedStack] keeps every screen alive while switching tabs, so a
/// running stopwatch or timer keeps its state when the user visits another
/// tab. [RingingOverlay] sits above the scaffold so alarm/timer alerts show
/// regardless of the selected tab.
class HomeShell extends StatefulWidget {
  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: [
              WorldClockScreen(
                controller: widget.worldClock,
                settings: widget.settings,
              ),
              AlarmsScreen(
                controller: widget.alarms,
                settings: widget.settings,
              ),
              TimerScreen(controller: widget.timer),
              const StopwatchScreen(),
              SettingsScreen(controller: widget.settings),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.public_outlined),
                selectedIcon: Icon(Icons.public),
                label: 'World Clock',
              ),
              NavigationDestination(
                icon: Icon(Icons.alarm_outlined),
                selectedIcon: Icon(Icons.alarm),
                label: 'Alarm',
              ),
              NavigationDestination(
                icon: Icon(Icons.hourglass_empty),
                selectedIcon: Icon(Icons.hourglass_bottom),
                label: 'Timer',
              ),
              NavigationDestination(
                icon: Icon(Icons.timer_outlined),
                selectedIcon: Icon(Icons.timer),
                label: 'Stopwatch',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: RingingOverlay(
            alarms: widget.alarms,
            timer: widget.timer,
            settings: widget.settings,
          ),
        ),
      ],
    );
  }
}
