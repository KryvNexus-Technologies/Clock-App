import 'package:material_ui/material_ui.dart';

import '../state/settings_controller.dart';

/// Settings shell: theme, time format and app information.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const _SectionHeader('Appearance'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {controller.themeMode},
                  onSelectionChanged: (selection) {
                    controller.setThemeMode(selection.first);
                  },
                ),
              ),
              const SizedBox(height: 8),
              const Divider(),
              const _SectionHeader('Time format'),
              SwitchListTile(
                secondary: const Icon(Icons.schedule),
                title: const Text('24-hour clock'),
                subtitle: const Text('Show 14:05 instead of 2:05 PM'),
                value: controller.use24Hour,
                onChanged: controller.setUse24Hour,
              ),
              SwitchListTile(
                secondary: const Icon(Icons.timer_outlined),
                title: const Text('Show seconds'),
                subtitle: const Text('Display seconds on the world clock'),
                value: controller.showSeconds,
                onChanged: controller.setShowSeconds,
              ),
              const Divider(),
              const _SectionHeader('About'),
              const ListTile(
                leading: Icon(Icons.offline_bolt_outlined),
                title: Text('Works offline'),
                subtitle: Text(
                  'No account, no sync, no analytics. '
                  'Everything stays on this device.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('krynara clock'),
                subtitle: Text(
                  'Version 0.1.0 · Phase 1',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
