import 'dart:async';

import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';

/// Stopwatch screen backed by the drift-free [StopwatchState] from clock_core.
class StopwatchScreen extends StatefulWidget {
  const StopwatchScreen({super.key});

  @override
  State<StopwatchScreen> createState() => _StopwatchScreenState();
}

class _StopwatchScreenState extends State<StopwatchScreen> {
  StopwatchState _stopwatch = const StopwatchState();
  final List<Duration> _laps = [];
  Timer? _ticker;

  void _syncTicker() {
    _ticker?.cancel();
    _ticker = null;
    if (_stopwatch.isRunning) {
      // Repaint roughly 60 times a second while the stopwatch runs.
      _ticker = Timer.periodic(const Duration(milliseconds: 16), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _toggle() {
    setState(() {
      _stopwatch = _stopwatch.toggle(DateTime.now());
      _syncTicker();
    });
  }

  void _recordLap() {
    if (!_stopwatch.isRunning) return;
    setState(() {
      _laps.add(_stopwatch.elapsedAt(DateTime.now()));
    });
  }

  void _reset() {
    _ticker?.cancel();
    _ticker = null;
    setState(() {
      _stopwatch = const StopwatchState();
      _laps.clear();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final elapsed = _stopwatch.elapsedAt(DateTime.now());
    final running = _stopwatch.isRunning;
    final canReset = !running && elapsed > Duration.zero;

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    final buttonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(132, 56)),
      shape: WidgetStatePropertyAll(buttonShape),
      textStyle: WidgetStatePropertyAll(
        theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Stopwatch')),
      body: Column(
        children: [
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatStopwatchTime(elapsed),
                style: theme.textTheme.displayLarge?.copyWith(
                  fontWeight: FontWeight.w300,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                style: buttonStyle,
                onPressed: running ? _recordLap : (canReset ? _reset : null),
                child: Text(running ? 'Lap' : 'Reset'),
              ),
              const SizedBox(width: 20),
              FilledButton(
                style: running
                    ? buttonStyle.copyWith(
                        backgroundColor: WidgetStatePropertyAll(
                          colorScheme.error,
                        ),
                        foregroundColor: WidgetStatePropertyAll(
                          colorScheme.onError,
                        ),
                      )
                    : buttonStyle,
                onPressed: _toggle,
                child: Text(running ? 'Stop' : 'Start'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(height: 1),
          Expanded(
            child: _laps.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        running
                            ? 'Tap Lap to record a split time.'
                            : 'Start the stopwatch to record lap times.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _laps.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      // Show the most recent lap first.
                      final lapIndex = _laps.length - 1 - index;
                      final total = _laps[lapIndex];
                      final previous = lapIndex == 0
                          ? Duration.zero
                          : _laps[lapIndex - 1];
                      final split = total - previous;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Lap ${lapIndex + 1}',
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                            Text(
                              formatStopwatchTime(split),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            Text(
                              formatStopwatchTime(total),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
