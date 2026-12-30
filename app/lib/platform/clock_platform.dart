import 'package:clock_core/clock_core.dart';

/// What kind of clock event fired.
enum ClockRingKind { alarm, timer }

/// Emitted when a scheduled alarm or timer reaches its trigger time.
class ClockRingEvent {
  const ClockRingEvent({
    required this.kind,
    required this.firedAt,
    this.alarmId,
    this.label = '',
  });

  /// Whether an alarm or a countdown timer fired.
  final ClockRingKind kind;

  /// Identifier of the alarm that fired, or `null` for timers.
  final String? alarmId;

  /// Label of the alarm or timer that fired.
  final String label;

  /// The moment the event was delivered.
  final DateTime firedAt;
}

/// Boundary between the shared Dart app and an OS-specific scheduler.
///
/// The app decides *when* something should fire (using [nextOccurrence] and
/// [CountdownTimer] from `clock_core`) and hands absolute local times to this
/// interface. Each platform implements the same small set of calls:
///
/// - [InProcessClockPlatform] in Dart (foreground only, used everywhere today)
/// - an Android Kotlin adapter (`AlarmManager`, services, receivers) next
/// - Swift / desktop adapters later
///
/// Nothing above this layer needs to change when a new adapter is added.
abstract interface class ClockPlatform {
  /// Whether scheduled items still fire while the app is backgrounded or
  /// killed by the OS.
  bool get supportsBackgroundScheduling;

  /// Asks the OS for the permissions needed to schedule and show alarms.
  ///
  /// Returns whether the permissions are now granted. Implementations that
  /// need no permissions return `true`.
  Future<bool> requestPermissions();

  /// Schedules [alarm] to fire at the absolute local time [at].
  ///
  /// Calling this again for the same alarm id replaces the previous schedule.
  Future<void> scheduleAlarm(Alarm alarm, DateTime at);

  /// Cancels any pending schedule for [alarmId].
  Future<void> cancelAlarm(String alarmId);

  /// Schedules a timer to fire at the absolute time [deadline].
  ///
  /// Calling this again for the same [timerId] replaces the previous schedule.
  Future<void> scheduleTimer(
    String timerId,
    DateTime deadline, {
    String label = '',
  });

  /// Cancels any pending schedule for [timerId].
  Future<void> cancelTimer(String timerId);

  /// Stops any sound, vibration or ringing UI for the event that just fired.
  Future<void> stopRinging();

  /// Emitted when an alarm or timer reaches its trigger time.
  Stream<ClockRingEvent> get rings;
}
