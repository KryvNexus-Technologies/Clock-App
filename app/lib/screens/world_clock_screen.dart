import 'dart:async';

import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';

import '../state/settings_controller.dart';
import '../state/world_clock_controller.dart';
import 'add_city_screen.dart';

/// World clock screen: local time plus saved cities, ticking every second.
class WorldClockScreen extends StatefulWidget {
  const WorldClockScreen({
    super.key,
    required this.controller,
    required this.settings,
  });

  final WorldClockController controller;
  final SettingsController settings;

  @override
  State<WorldClockScreen> createState() => _WorldClockScreenState();
}

class _WorldClockScreenState extends State<WorldClockScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // A 1-second tick is enough to keep the displayed seconds accurate.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _openAddCity() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddCityScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.settings]),
      builder: (context, _) {
        final now = DateTime.now();
        final use24Hour = widget.settings.use24Hour;
        final showSeconds = widget.settings.showSeconds;
        final cities = widget.controller.cities;
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('World Clock'),
            actions: [
              IconButton(
                onPressed: _openAddCity,
                icon: const Icon(Icons.add),
                tooltip: 'Add city',
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _LocalTimeCard(
                now: now,
                use24Hour: use24Hour,
                showSeconds: showSeconds,
              ),
              const SizedBox(height: 20),
              if (cities.isEmpty)
                _EmptyCitiesCard(onAdd: _openAddCity)
              else ...[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'World clock',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                for (final city in cities)
                  _CityTimeCard(
                    key: ValueKey(city.id),
                    city: city,
                    now: now,
                    use24Hour: use24Hour,
                    showSeconds: showSeconds,
                    onRemove: () => widget.controller.removeCity(city.id),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LocalTimeCard extends StatelessWidget {
  const _LocalTimeCard({
    required this.now,
    required this.use24Hour,
    required this.showSeconds,
  });

  final DateTime now;
  final bool use24Hour;
  final bool showSeconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final timeText = showSeconds
        ? formatHourMinuteSecond(
            now.hour,
            now.minute,
            now.second,
            use24Hour: use24Hour,
          )
        : formatHourMinute(now.hour, now.minute, use24Hour: use24Hour);
    final dateText = MaterialLocalizations.of(context).formatFullDate(now);
    final offsetText = formatUtcOffset(now.timeZoneOffset);

    return Card(
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LOCAL TIME · $offsetText',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                timeText,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              dateText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityTimeCard extends StatelessWidget {
  const _CityTimeCard({
    super.key,
    required this.city,
    required this.now,
    required this.use24Hour,
    required this.showSeconds,
    required this.onRemove,
  });

  final WorldClockCity city;
  final DateTime now;
  final bool use24Hour;
  final bool showSeconds;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final cityTime = cityTimeAt(city, instant: now, localInstant: now);
    final timeText = showSeconds
        ? formatHourMinuteSecond(
            cityTime.hour,
            cityTime.minute,
            cityTime.second,
            use24Hour: use24Hour,
          )
        : formatHourMinute(
            cityTime.hour,
            cityTime.minute,
            use24Hour: use24Hour,
          );
    final dayLabel = formatDayOffset(cityTime.dayOffset);
    final relativeLabel = formatRelativeOffset(
      cityTime.utcOffset - now.timeZoneOffset,
    );
    final isDaytime = cityTime.hour >= 6 && cityTime.hour < 18;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.secondaryContainer,
                  foregroundColor: colorScheme.onSecondaryContainer,
                  child: Icon(
                    isDaytime
                        ? Icons.wb_sunny_outlined
                        : Icons.nightlight_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        city.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        city.country,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                  tooltip: 'Remove ${city.name}',
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 52, right: 12, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      timeText,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$dayLabel · $relativeLabel',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  Text(
                    formatUtcOffset(cityTime.utcOffset),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCitiesCard extends StatelessWidget {
  const _EmptyCitiesCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            Icon(
              Icons.public_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text('No cities yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Add cities to see their local time at a glance.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add city'),
            ),
          ],
        ),
      ),
    );
  }
}
