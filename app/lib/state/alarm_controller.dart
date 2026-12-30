import 'dart:async';
import 'dart:convert';

import 'package:clock_core/clock_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../platform/clock_platform.dart';

/// Holds the user's alarms, persists them, and keeps the platform's schedule
/// in sync with the enabled ones.
///
/// The controller computes the next ring time with [nextOccurrence] and hands
/// that absolute time to a [ClockPlatform]. When the platform reports an alarm
/// fired, the controller exposes it as [ringingAlarm] so the UI can show the
/// ring screen with snooze/dismiss actions.
class AlarmController extends ChangeNotifier {
  AlarmController({
    required this._prefs,
    required this._platform,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _alarms = _load();
    _ringSubscription = _platform.rings.listen(_handleRing);
    // Re-arm every saved alarm so a fresh process (or an adapter that forgets
    // schedules on restart) always has the upcoming occurrence registered.
    for (final alarm in _alarms) {
      unawaited(_schedule(alarm));
    }
  }

  /// How far ahead the snooze button postpones a ringing alarm.
  static const Duration snoozeDuration = Duration(minutes: 5);

  static const String _storageKey = 'alarms.items';

  final SharedPreferences _prefs;
  final ClockPlatform _platform;
  final DateTime Function() _now;
  late final StreamSubscription<ClockRingEvent> _ringSubscription;

  late List<Alarm> _alarms;
  String? _ringingAlarmId;
  int _idCounter = 0;

  /// All saved alarms, in the order they were created.
  List<Alarm> get alarms => List.unmodifiable(_alarms);

  /// The alarm currently ringing, or `null` when nothing is ringing.
  Alarm? get ringingAlarm => _alarmById(_ringingAlarmId);

  Alarm? _alarmById(String? id) {
    if (id == null) return null;
    for (final alarm in _alarms) {
      if (alarm.id == id) return alarm;
    }
    return null;
  }

  /// Creates an enabled alarm, persists it and schedules its next ring.
  Future<Alarm> createAlarm({
    required ClockTime time,
    String label = '',
    Set<int> weekdays = kAllWeekdays,
  }) async {
    final alarm = Alarm(
      id: 'alarm-${_now().microsecondsSinceEpoch}-${_idCounter++}',
      time: time,
      label: label.trim(),
      weekdays: Set.unmodifiable(weekdays),
      enabled: true,
    );
    _alarms = [..._alarms, alarm];
    _persist();
    await _schedule(alarm);
    notifyListeners();
    return alarm;
  }

  /// Replaces the stored alarm with the same id and reschedules it.
  Future<void> updateAlarm(Alarm alarm) async {
    final index = _alarms.indexWhere((item) => item.id == alarm.id);
    if (index == -1) return;
    _alarms = [..._alarms]..[index] = alarm;
    _persist();
    await _platform.cancelAlarm(alarm.id);
    await _schedule(alarm);
    notifyListeners();
  }

  /// Switches [id] on or off. Disabling cancels its pending ring.
  Future<void> setEnabled(String id, bool enabled) async {
    final alarm = _alarmById(id);
    if (alarm == null || alarm.enabled == enabled) return;
    await updateAlarm(alarm.copyWith(enabled: enabled));
  }

  /// Deletes [id] and cancels its pending ring.
  Future<void> deleteAlarm(String id) async {
    final next = [
      for (final alarm in _alarms)
        if (alarm.id != id) alarm,
    ];
    if (next.length == _alarms.length) return;
    _alarms = next;
    if (_ringingAlarmId == id) _ringingAlarmId = null;
    _persist();
    await _platform.cancelAlarm(id);
    notifyListeners();
  }

  /// Stops the ringing alarm and schedules its next regular occurrence.
  Future<void> dismissRinging() async {
    final alarm = ringingAlarm;
    _ringingAlarmId = null;
    await _platform.stopRinging();
    if (alarm != null) await _schedule(alarm);
    notifyListeners();
  }

  /// Stops the ringing alarm and rings it again after [duration].
  Future<void> snoozeRinging({Duration duration = snoozeDuration}) async {
    final alarm = ringingAlarm;
    if (alarm == null) return;
    _ringingAlarmId = null;
    await _platform.stopRinging();
    await _platform.scheduleAlarm(alarm, _now().add(duration));
    notifyListeners();
  }

  void _handleRing(ClockRingEvent event) {
    if (event.kind != ClockRingKind.alarm) return;
    final alarm = _alarmById(event.alarmId);
    if (alarm == null) return;
    _ringingAlarmId = alarm.id;
    notifyListeners();
  }

  Future<void> _schedule(Alarm alarm) async {
    final triggerAt = nextOccurrence(alarm, _now());
    if (triggerAt == null) {
      await _platform.cancelAlarm(alarm.id);
      return;
    }
    await _platform.scheduleAlarm(alarm, triggerAt);
  }

  void _persist() {
    unawaited(_prefs.setStringList(_storageKey, [for (final a in _alarms) _encode(a)]));
  }

  List<Alarm> _load() {
    final saved = _prefs.getStringList(_storageKey) ?? const [];
    final loaded = <Alarm>[];
    for (final entry in saved) {
      final alarm = _decode(entry);
      if (alarm != null) loaded.add(alarm);
    }
    return loaded;
  }

  static String _encode(Alarm alarm) {
    return jsonEncode({
      'id': alarm.id,
      'hour': alarm.time.hour,
      'minute': alarm.time.minute,
      'label': alarm.label,
      'weekdays': alarm.weekdays.toList()..sort(),
      'enabled': alarm.enabled,
    });
  }

  static Alarm? _decode(String entry) {
    try {
      final map = jsonDecode(entry) as Map<String, dynamic>;
      final id = map['id'];
      final hour = map['hour'];
      final minute = map['minute'];
      if (id is! String ||
          hour is! int ||
          minute is! int ||
          hour < 0 ||
          hour > 23 ||
          minute < 0 ||
          minute > 59) {
        return null;
      }
      final rawWeekdays = map['weekdays'];
      final weekdays = <int>{
        if (rawWeekdays is List)
          for (final day in rawWeekdays.whereType<int>())
            if (isValidWeekday(day)) day,
      };
      return Alarm(
        id: id,
        time: ClockTime(hour, minute),
        label: map['label'] is String ? map['label'] as String : '',
        weekdays: weekdays,
        enabled: map['enabled'] is bool ? map['enabled'] as bool : true,
      );
    } catch (_) {
      // Ignore malformed entries instead of losing the whole alarm list.
      return null;
    }
  }

  @override
  void dispose() {
    unawaited(_ringSubscription.cancel());
    super.dispose();
  }
}
