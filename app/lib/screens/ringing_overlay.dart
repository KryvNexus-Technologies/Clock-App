import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';

import '../state/alarm_controller.dart';
import '../state/settings_controller.dart';
import '../state/timer_controller.dart';

/// Full-screen alert shown above the whole shell while an alarm or timer rings.
///
/// Keeps snooze/dismiss in one place regardless of which tab is open; the
/// platform adapter will later draw its own lock-screen version of this UI.
class RingingOverlay extends StatelessWidget {
  const RingingOverlay({
    super.key,
    required this.alarms,
    required this.timer,
    required this.settings,
  });

  final AlarmController alarms;
  final TimerController timer;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([alarms, timer, settings]),
      builder: (context, _) {
        final alarm = alarms.ringingAlarm;
        final timerRinging = timer.isRinging;
        if (alarm == null && !timerRinging) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final isAlarm = alarm != null;
        final title = alarm != null
            ? (alarm.label.isEmpty ? 'Alarm' : alarm.label)
            : 'Timer done';
        final subtitle = alarm != null
            ? formatClockTime(alarm.time, use24Hour: settings.use24Hour)
            : 'Time is up';

        return Material(
          color: colorScheme.primaryContainer,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAlarm ? Icons.alarm : Icons.hourglass_bottom,
                      size: 72,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (isAlarm) ...[
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(220, 52),
                        ),
                        onPressed: alarms.snoozeRinging,
                        icon: const Icon(Icons.snooze),
                        label: const Text('Snooze 5 min'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(220, 52),
                          foregroundColor: colorScheme.onPrimaryContainer,
                        ),
                        onPressed: alarms.dismissRinging,
                        child: const Text('Dismiss'),
                      ),
                    ] else
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(220, 52),
                        ),
                        onPressed: timer.dismissRinging,
                        icon: const Icon(Icons.check),
                        label: const Text('Dismiss'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
