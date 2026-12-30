import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';

import '../state/alarm_controller.dart';
import '../state/settings_controller.dart';

/// Short weekday labels indexed by [DateTime.weekday] (Monday = 1).
const Map<int, String> _weekdayNames = {
  DateTime.monday: 'Mon',
  DateTime.tuesday: 'Tue',
  DateTime.wednesday: 'Wed',
  DateTime.thursday: 'Thu',
  DateTime.friday: 'Fri',
  DateTime.saturday: 'Sat',
  DateTime.sunday: 'Sun',
};

/// Human-readable repeat summary for [weekdays], e.g. `"Every day"`.
String describeWeekdays(Set<int> weekdays) {
  if (weekdays.isEmpty) return 'Never';
  if (weekdays.length == kAllWeekdays.length) return 'Every day';
  return [
    for (var day = DateTime.monday; day <= DateTime.sunday; day++)
      if (weekdays.contains(day)) _weekdayNames[day]!,
  ].join(', ');
}

/// Alarm list: toggle, edit, delete and create weekly alarms.
class AlarmsScreen extends StatelessWidget {
  const AlarmsScreen({
    super.key,
    required this.controller,
    required this.settings,
  });

  final AlarmController controller;
  final SettingsController settings;

  Future<void> _openEditor(BuildContext context, {Alarm? alarm}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AlarmEditorSheet(
        controller: controller,
        use24Hour: settings.use24Hour,
        alarm: alarm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, settings]),
      builder: (context, _) {
        final alarms = controller.alarms;
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(title: const Text('Alarm')),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openEditor(context),
            tooltip: 'Add alarm',
            child: const Icon(Icons.add),
          ),
          body: alarms.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.alarm_add_outlined,
                          size: 48,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text('No alarms yet', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Tap + to create an alarm. Alarms repeat on the '
                          'days you choose.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                  itemCount: alarms.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final alarm = alarms[index];
                    return _AlarmTile(
                      alarm: alarm,
                      use24Hour: settings.use24Hour,
                      onToggle: (value) =>
                          controller.setEnabled(alarm.id, value),
                      onEdit: () => _openEditor(context, alarm: alarm),
                      onDelete: () => controller.deleteAlarm(alarm.id),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _AlarmTile extends StatelessWidget {
  const _AlarmTile({
    required this.alarm,
    required this.use24Hour,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Alarm alarm;
  final bool use24Hour;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final timeText = formatClockTime(alarm.time, use24Hour: use24Hour);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      onTap: onEdit,
      title: Text(
        timeText,
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w500,
          color: alarm.enabled
              ? colorScheme.onSurface
              : colorScheme.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (alarm.label.isNotEmpty)
            Text(
              alarm.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          Text(
            describeWeekdays(alarm.weekdays),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: alarm.enabled,
            onChanged: onToggle,
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete alarm',
          ),
        ],
      ),
    );
  }
}

class _AlarmEditorSheet extends StatefulWidget {
  const _AlarmEditorSheet({
    required this.controller,
    required this.use24Hour,
    this.alarm,
  });

  final AlarmController controller;
  final bool use24Hour;
  final Alarm? alarm;

  @override
  State<_AlarmEditorSheet> createState() => _AlarmEditorSheetState();
}

class _AlarmEditorSheetState extends State<_AlarmEditorSheet> {
  late ClockTime _time;
  late TextEditingController _labelController;
  late Set<int> _weekdays;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.alarm;
    if (existing != null) {
      _time = existing.time;
      _weekdays = {...existing.weekdays};
    } else {
      final now = DateTime.now();
      _time = ClockTime(now.hour, now.minute);
      _weekdays = {...kAllWeekdays};
    }
    _labelController = TextEditingController(text: existing?.label ?? '');
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _time.hour, minute: _time.minute),
    );
    if (picked != null && mounted) {
      setState(() => _time = ClockTime(picked.hour, picked.minute));
    }
  }

  void _toggleWeekday(int day) {
    setState(() {
      if (_weekdays.contains(day)) {
        _weekdays.remove(day);
      } else {
        _weekdays.add(day);
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final existing = widget.alarm;
    if (existing == null) {
      await widget.controller.createAlarm(
        time: _time,
        label: _labelController.text,
        weekdays: _weekdays,
      );
    } else {
      await widget.controller.updateAlarm(
        existing.copyWith(
          time: _time,
          label: _labelController.text.trim(),
          weekdays: Set.unmodifiable(_weekdays),
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.alarm == null ? 'New alarm' : 'Edit alarm',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time),
              title: const Text('Time'),
              trailing: Text(
                formatClockTime(_time, use24Hour: widget.use24Hour),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              onTap: _pickTime,
            ),
            TextField(
              controller: _labelController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Label',
                hintText: 'Wake up',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text('Repeat', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  FilterChip(
                    label: Text(_weekdayNames[day]!),
                    selected: _weekdays.contains(day),
                    onSelected: (_) => _toggleWeekday(day),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
