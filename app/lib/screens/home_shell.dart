import 'package:material_ui/material_ui.dart';

import '../state/settings_controller.dart';
import '../state/world_clock_controller.dart';
import 'settings_screen.dart';
import 'stopwatch_screen.dart';
import 'world_clock_screen.dart';

/// Bottom-navigation shell that hosts the three Phase 1 screens.
///
/// An [IndexedStack] keeps every screen alive while switching tabs, so a
/// running stopwatch keeps its state when the user visits Settings.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.settings,
    required this.worldClock,
  });

  final SettingsController settings;
  final WorldClockController worldClock;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          WorldClockScreen(
            controller: widget.worldClock,
            settings: widget.settings,
          ),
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
    );
  }
}
