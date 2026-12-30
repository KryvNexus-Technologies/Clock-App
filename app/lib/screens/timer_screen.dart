import 'dart:async';

import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';

import '../state/timer_controller.dart';

/// Countdown timer screen backed by [TimerController] and [CountdownTimer].
class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key, required this.controller});

  final TimerController controller;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncTicker);
    _syncTicker();
  }

  /// Runs a repaint timer only while the countdown is actually running.
  void _syncTicker() {
    final shouldTick =
        widget.controller.isRunning && !widget.controller.isRinging;
    if (shouldTick && _ticker == null) {
      // Repaint a few times a second so the displayed seconds stay in step
      // with the deadline.
      _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (mounted) setState(() {});
      });
    } else if (!shouldTick && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTicker);
    _ticker?.cancel();
    super.dispose();
  }

  String _presetLabel(Duration duration) {
    if (duration.inHours >= 1 && duration.inMinutes % 60 == 0) {
      return '${duration.inHours}h';
    }
    return '${duration.inMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final controller = widget.controller;
        final running = controller.isRunning && !controller.isRinging;
        final ringing = controller.isRinging;
        final paused = controller.timer.isPaused;
        final idle = controller.timer.isIdle;

        final status = ringing
            ? "Time's up"
            : running
            ? 'Counting down'
            : paused
            ? 'Paused'
            : 'Ready';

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
          appBar: AppBar(title: const Text('Timer')),
          body: Column(
            children: [
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatCountdown(controller.remaining),
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w300,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                status,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 28),
              if (!ringing)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in TimerController.presetDurations)
                      ChoiceChip(
                        label: Text(_presetLabel(preset)),
                        selected: controller.selectedDuration == preset,
                        onSelected: (_) => controller.selectDuration(preset),
                      ),
                  ],
                ),
              const SizedBox(height: 32),
              if (!ringing)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      style: buttonStyle,
                      onPressed: idle ? null : controller.reset,
                      child: const Text('Reset'),
                    ),
                    const SizedBox(width: 20),
                    FilledButton(
                      style: buttonStyle,
                      onPressed: running
                          ? controller.pause
                          : controller.start,
                      child: Text(
                        running ? 'Pause' : (paused ? 'Resume' : 'Start'),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 24),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      ringing
                          ? 'Dismiss the alert to start another timer.'
                          : 'Pick a duration, then press Start. The timer '
                                'keeps its deadline even when paused.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
