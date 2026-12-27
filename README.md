# Clock-App

**A cross-platform krynara clock.** One Flutter app, a pure-Dart shared engine, and thin native adapters only where the operating system requires them.

> **Status:** Planning / pre-Phase 0. No application code has been started yet. This README is the working spec, feature-by-feature build plan, and roadmap.

Clock-App is a standalone Flutter alarm-clock product covering **world clock, stopwatch, timers, alarms, focus sessions, bedtime, and settings**. It is mobile-first (Android first), with iOS, desktop targets, and an eventual own-OS target added behind the same interfaces.

It is **local-only**: no backend, no accounts, no cloud sync, and no analytics. All state lives on the device (SQLite via `drift`); if data ever needs to move, that would be an explicit user export/import, not sync.

The project is not tied to any existing OS codebase. The future own-OS target is a portability constraint: nothing above the adapter layer may assume Android, iOS, Windows, Linux, or an existing host runtime.

## Contents

- [1. Overview](#1-overview)
- [2. Stack and language split](#2-stack-and-language-split)
- [3. Architecture](#3-architecture)
- [4. Feature-by-feature development](#4-feature-by-feature-development)
- [5. Roadmap](#5-roadmap)
- [6. What stays the same vs. what changes for your own OS](#6-what-stays-the-same-vs-what-changes-for-your-own-os)
- [7. Current status and next steps](#7-current-status-and-next-steps)

## 1. Overview

### Product principles

- **Reliability first.** An alarm that misses once gets deleted by the user. Alarm calculations, deadlines, and recurrence rules live in tested shared code, not in widgets.
- **Offline and local-first.** No network dependency for any feature. There is no backend language because there is no backend.
- **One UI, swappable OS layer.** Every OS-facing action (schedule, ring, notify, DND, vibrate) goes through an interface. Android/Kotlin, iOS/Swift, desktop, and the future own OS are just different implementations.
- **No host-specific assumptions in shared code.** The UI and engine ask adapters what they *can* do via capability flags instead of assuming Android behavior everywhere.
- **Mobile first.** Android comes first because it is the best-served alarm platform and holds the bulk of the native work. iOS follows with its platform limits documented, then desktop, then own OS.

### Feature scope

| Area | Included |
|---|---|
| World clock | Saved zones, local-time comparison, offset/overlap view, day/night indication |
| Stopwatch | Monotonic timing, pause/resume, laps with shortest/longest highlight |
| Timer | Deadline-based countdowns, labels, background/killed firing through adapters |
| Alarm | Repeating schedules, DST-safe next occurrence, ring UI, snooze, boot reschedule |
| Focus | Focus/break state machine, session history, daily goal, streaks, optional DND |
| Bedtime | Linked wake-up alarm + bedtime reminder, sleep duration, display-only cycles |
| Settings | Notifications, time zone override, language, sounds, theme, history, DND, clock style, 24-hour/seconds, haptics |

### Deliberately deferred or excluded

- **Does not exist at all:** backend, accounts, cloud sync, analytics.
- **Deferred until reliability ships:** weather, calendar integration, wake-up challenges.

## 2. Stack and language split

| Layer | Language | Notes |
|---|---|---|
| UI + all screens | **Dart / Flutter** | ~80% of the codebase |
| Shared engine | **Dart** (pure package, no Flutter imports) | ~15% |
| Android OS kernel | **Kotlin** | Only where Flutter can't reach: `AlarmManager`, receivers, ringing service, DND |
| iOS / macOS (later) | **Swift** | AlarmKit / notifications |
| Windows / Linux desktop (later) | **Dart FFI**, small Rust only if unavoidable | Tray app, toast/D-Bus, scheduler |
| Your own OS (last) | **Adapter in whatever your OS exposes** | Same interfaces, zero changes above |

Flutter was chosen over desktop-first options because Android is a first-class priority and one mature UI codebase can target all planned platforms. Native code is limited to the parts Flutter cannot reach; everything else stays in Dart.

## 3. Architecture

### Planned repository layout

```text
clock_core/                  pure Dart package — no Flutter imports, no plugins
  models/                    Alarm, TimerItem, StopwatchLap, FocusSession, WorldClockEntry, Bedtime
  engine/                    nextOccurrence(), timer deadlines, streak math, DST rules
  scheduling/                AlarmScheduler interface + occurrence types
  capabilities.dart          PlatformCapabilities flags
  test/                      unit tests only; no device required

app/                         Flutter application
  ui/                        alarms, timers, stopwatch, clock, focus, bedtime, settings
  state/                     Riverpod (or Bloc) providers
  data/                      drift/SQLite repositories
  l10n/                      ARB files

platform/
  android/                   Kotlin adapter implementation (Phase 2)
  ios/                       Swift adapter implementation (Phase 4)
  desktop/                   Windows + Linux adapters (Phase 5)
  <own-os>/                  own-OS adapter + embedder (Phase 6, once the OS exposes APIs)
```

This layout is a target for the phases below, not an existing scaffold.

### Core rules

1. **`clock_core` is pure Dart.** Zero Flutter imports, no widgets, no `BuildContext`, no plugins. Every business rule must be testable without a device.
2. **Nobody above the adapter layer touches the OS directly.** Shared code never calls `RingtoneManager`, `SharedPreferences`, notification APIs, or audio APIs. Scheduling, sound, notifications, DND, haptics, and monotonic time all go through interfaces.
3. **Adapters declare capabilities; UI adapts.** Screens check capability flags instead of assuming a platform's behavior.
4. **Absolute deadlines, never decrementing counters.** A countdown renders the difference between now and a stored deadline. This is what makes timers survive backgrounding, wake-from-sleep, and process restarts.
5. **Never queue infinite occurrences.** Only the next 1–3 alarm occurrences are handed to the OS, and the next one is armed after each fire.

### The adapter seam

Every OS-facing action is behind these interfaces:

```dart
abstract class AlarmScheduler {
  Future<void> schedule(AlarmOccurrence o);
  Future<void> cancel(String alarmId);
  Future<void> rescheduleAll(List<AlarmOccurrence> o);
  Future<PermissionState> ensurePermissions();
  Stream<FiredAlarm> get fired;
}

abstract class SoundService {
  Future<void> playLoop(SoundRef s, double gain);
  Future<void> rampTo(double g, Duration d);
  Future<void> stop();
}

abstract class NotificationService {
  Future<void> show(...);
  Future<void> requestPermission();
}

abstract class DndService {
  Future<bool> set(bool on);
  bool get supported;
}

abstract class HapticsService {
  Future<void> pulse(HapticPattern p);
}

abstract class MonotonicClock {
  Duration get elapsed;
}
```

### Capability flags

The UI reads these from the active adapter rather than guessing:

- `canRingWhileKilled`
- `canBypassDnd`
- `canWakeFromSleep`
- `canFullScreenUI`
- `supportsCustomVolume`
- `supportsCustomSound`
- `maxSoundSeconds`
- `canScheduleExact`

Examples: Android may report `canRingWhileKilled` and `canBypassDnd` when permissions are granted; a desktop tray adapter reports `canWakeFromSleep = false`; an early own-OS adapter can honestly expose only what its OS provides.

### Terminology: "embedding"

- **Desktop embedding** means adding desktop build targets to the same Flutter codebase. It is not wrapping the mobile app; only the scheduler adapter and tray packaging are new.
- **Own-OS embedding** additionally means hosting the Flutter engine/runtime on that OS and implementing the platform adapter. That work starts only once the OS exposes an app runtime plus scheduling/notification APIs.

## 4. Feature-by-feature development

Each feature is built in the same order: **shared logic and tests first, Flutter UI second, native adapter work last** — and only where the feature actually needs the OS.

### Feature map

| Feature | Phase | Effort | Shared `clock_core` / Dart | Flutter UI | OS-facing seam |
|---|---|---|---|---|---|
| World clock | 1 | Low | Zone math, compare/overlap, day/night | Saved clocks, add/edit/delete, compare view | None |
| Stopwatch | 1 | Low | Elapsed/lap math, min/max lap | Controls, laps list | `MonotonicClock`, `SoundService`, `HapticsService` |
| Settings | 1 shell; native rows as adapters land | Medium (breadth) | Preferences, formatting, localization | All settings rows/sheets | `NotificationService`, `DndService`, `SoundService`, `HapticsService` |
| Focus | 1 logic; 3 UI | Medium | State machine, session aggregates, streaks | Focus flow, goal sheet, stats | `DndService`, `NotificationService`, timer/alarm engines |
| Bedtime | 1 logic; 3 UI | Low once alarms exist | Linked alarm/reminder definitions, duration math | Bedtime view | `AlarmScheduler`, timer/alarm engines |
| Timer | 2 (Android); later adapters | Medium | Deadline state, remaining time | Timer list/editor, ringing overlay | `AlarmScheduler`, `SoundService`, `NotificationService` |
| Alarm | 2 (Android); later adapters | High on Android | Model, `nextOccurrence`, DST, snooze/ring timing | Alarm list/editor, ring UI | `AlarmScheduler`, `SoundService`, `NotificationService`, `DndService`, `HapticsService` |

### World clock (Phase 1)

**Shared data and logic**
- `WorldClockEntry { tzId, label, pinned, order }` stored in local SQLite (`drift`).
- Time via the `timezone` package (bundled IANA tzdata) and `intl` for formatting; DST handling comes from tzdata.
- Compare-times data: offset difference versus local time and an "overlap hours" bar.
- Day/night tint from a sunrise/sunset formula using latitude/longitude from a static city table.

**Flutter UI**
- Add, edit, delete, pin, and reorder clocks.
- World view with compare times, offset difference, overlap bar, and day/night tint.
- Tick aligned to the second/minute boundary so all displayed clocks flip together.

**OS seam:** none. Pure Dart.

**Done when:** CRUD persists; timestamps stay correct across timezone and DST changes; engine tests cover offsets, overlap, and day/night math; all clocks update on aligned ticks.

### Stopwatch (Phase 1)

**Shared logic**
- Elapsed time comes from a monotonic source, never wall-clock arithmetic.
- Pause/resume stores `accumulatedMs`.
- Lap model: `{ index, lapMs, totalMs }`; shortest and longest laps are computed once per lap in `clock_core`, never in a widget.
- Optional kill recovery: persist `startedAtEpochMs` and reconstruct on launch, accepting minor drift across clock changes.

**Flutter UI**
- Start, pause, resume, reset, and lap controls.
- Lap list highlighting shortest and longest laps.

**OS seam:** `MonotonicClock`; break sound through `SoundService` plus haptic pattern through `HapticsService`.

**Done when:** lap and elapsed math are unit-tested; no widget computes min/max lap; sound/haptics degrade gracefully when unsupported.

### Settings (Phase 1 shell, native-backed rows as adapters land)

Settings is mostly breadth: Flutter preference rows backed by local storage. The Phase 1 shell includes the Dart-only rows; permission, DND, sound, and haptic rows activate as their adapter ships.

| Setting | How it works |
|---|---|
| Notifications | Per-OS permission request + category toggles via `NotificationService` |
| Time & zone | System time vs. manual timezone override; the override feeds the engine |
| Language | `flutter_localizations` + ARB files (`gen-l10n`) |
| Session sound | Asset picker + preview through `SoundService` |
| App theme | `ThemeData` variants + accent color + AMOLED black |
| Clear history | Deletes fired-alarm and focus-session history tables |
| DND-silenced alarm | Android: real system DND via `ACCESS_NOTIFICATION_POLICY` + `setInterruptionFilter`. Desktop/iOS: mute/suppress this app and optionally deep-link to OS Focus/DND settings; never promise system-wide silence. Row visibility follows `DndService.supported`. |
| Analog / digital clock | Digital is a text widget; analog is a `CustomPainter` |
| 24-hour + seconds | `DateFormat` patterns that react to preference changes |
| Haptics | `HapticFeedback` plus a small Kotlin channel for custom `VibrationEffect` patterns via `HapticsService` |

**Done when:** preferences persist locally; every row reflects adapter capability; DND copy states OS limits honestly.

### Focus session (Phase 1 logic, Phase 3 UI)

**Shared logic**
- State machine in `clock_core`: `idle → focus → break → …`.
- Quick break is a short timer reusing the timer engine.
- Session record: `FocusSession { startedAt, endedAt, plannedMs, type, completed }`.
- Pure aggregators compute today's minutes, yesterday's total, daily goal progress, and streaks. The weekend streak rule is a pure function covered by tests.

**Flutter UI**
- Focus/break flow, session history, goal progress, and streak display.
- Goal edit sheet edits a draft model; **Save** commits, **Cancel** discards.

**OS seam**
- "Turn off notifications and app alerts": on Android, real system DND through `DndService` when supported/permitted. On desktop and iOS, suppress the app's own notifications and audio and optionally deep-link to OS Focus/DND settings.

**Done when:** transitions, day/week rollover, goal draft behavior, and weekend-aware streak rules are tested; UI is wired to timer/alarm engines in Phase 3.

### Bedtime (Phase 1 logic, Phase 3 UI)

**Shared logic**
- Not a new engine: bedtime is a view plus two linked objects:
  - a wake-up alarm (`Alarm { kind: bedtime }`), and
  - a bedtime reminder as a one-shot occurrence.
- Sleep length = wake time − bedtime time with midnight wrap.
- Sleep-cycle count is display-only math.

**Flutter UI**
- Bedtime setup with separate toggles for the wake-up alarm and bedtime reminder. Each toggle creates or cancels its occurrence through the same `AlarmScheduler`.

**OS seam:** `AlarmScheduler` and the timer/alarm engines; wiring happens in Phase 3.

**Done when:** linked alarm/reminder updates and cancellations stay in sync; midnight-wrap and cycle math are tested.

### Timer (Phase 2 on Android; later adapters)

**Shared data and logic**
- Model: `TimerItem { id, label, durationMs, fireAtEpochMs, state, remainingMs }`.
- Always derive the countdown from the absolute deadline (`fireAtEpochMs`), never from a decrementing counter.
- Foreground ticking only renders remaining time from the deadline.
- Supports labels, multiple timers, delete, and "goes off at HH:MM".

**Firing by platform**
- **Android (Kotlin, Phase 2):** exact `AlarmManager` scheduling → `BroadcastReceiver` → ringing activity/foreground service with looping sound on the alarm audio stream (`USAGE_ALARM`) and full-screen intent. `setExactAndAllowWhileIdle` for timer deadlines.
- **iOS (later):** `UNTimeIntervalNotificationTrigger`; custom sound capped at roughly 30 seconds; Live Activity for the visible countdown.
- **Windows / Linux (later):** resident tray app + toast/D-Bus notification + audio. After sleep or resume, recompute from `fireAtEpochMs` and fire late if the deadline passed while the machine was asleep.

**Done when:** timers fire while the Android app is backgrounded or killed; returning to the app re-syncs from deadlines; overdue timers fire once, not repeatedly.

### Alarm (Phase 2 on Android; later adapters)

Alarm is the highest-risk feature and the bulk of the native work.

**Model**

```text
Alarm {
  id, label, hour, minute, weekdaysMask, enabled,
  soundRef, volume, vibrate, rampSeconds,
  ringMinutes, snoozeEnabled, snoozeMinutes, snoozeLimit,
  tzOverride?, createdAt, kind
}
```

**Shared logic**
- `nextOccurrence(alarm, now)` lives in `clock_core`: weekday bitmask matching plus DST rules in one place, heavily unit-tested.
- DST policy must be explicit before tests are written:
  - ambiguous fall-back time → fire once;
  - nonexistent spring-forward time → choose skip or shift to 03:00 (see [next steps](#7-current-status-and-next-steps)).
- Only the next 1–3 occurrences are handed to the OS; the next one is re-armed after each fire. Never queue infinite occurrences.
- Toggle = `enabled` + adapter `schedule()` / `cancel()`.
- "Next alarm in…" is derived from `nextOccurrence`, never stored.
- Snooze creates a persisted one-shot occurrence at `now + snoozeMinutes` so it survives process death; `snoozeLimit` caps repeats. "Snooze until stop" means dismissal ends the alarm.
- Ring duration is an engine timer that auto-dismisses the ringing service after `ringMinutes`.
- Volume is a per-alarm gain multiplier on top of the audio player's volume, ramped over `rampSeconds` via `SoundService.playLoop` + `rampTo`.
- Ring UI shows a full-screen ringing view with **Snooze** and **Dismiss**.

**Android adapter (Kotlin, Phase 2)**
- `setAlarmClock` so the system shows the alarm icon and bypasses Doze.
- Exact-alarm permission (`USE_EXACT_ALARM` / `SCHEDULE_EXACT_ALARM`) with clear permission UX.
- `RECEIVE_BOOT_COMPLETED` receiver to re-arm alarms after reboot.
- `ACTION_TIME_CHANGED` and `ACTION_TIMEZONE_CHANGED` receivers to reschedule after clock/timezone changes.
- `USE_FULL_SCREEN_INTENT`, foreground ringing service, `setShowWhenLocked`, alarm audio stream (`USAGE_ALARM`).
- DND integration via `ACCESS_NOTIFICATION_POLICY` + `setInterruptionFilter` when granted.
- Clear guidance for OEM battery-optimization restrictions.

**iOS / macOS (later)**
- iOS: AlarmKit where available (iOS 26+) for system alarm UI and snooze; the system owns playback, so custom volume granularity is limited. Below iOS 26, local notifications are the fallback with documented limits (64 pending notifications, ~30 second custom sounds, no true alarm UI).
- macOS: launchd agent + local notifications; do not assume AlarmKit is available on macOS.

**Desktop (later)**
- Resident tray app + OS notification. Scheduled toast notifications can be dropped if the machine was off past their delivery window, so use them only as a fallback.
- Optional Task Scheduler task (Windows) / systemd user timer (Linux), depending on power settings; wake-from-sleep is not guaranteed and must be documented, not hidden.

**Done when:** `nextOccurrence` passes weekday/DST/timezone-override tests; Android device tests cover background/killed firing, reboot reschedule, snooze persistence, ring timeout, and DND granted/denied; unsupported capabilities are hidden or explained by the UI.

## 5. Roadmap

| Phase | Deliverable | Native code | Status |
|---|---|---|---|
| 0 | `clock_core` package + tests: models, `nextOccurrence`, timer deadlines, focus/streak math | none | Planned |
| 1 | World clock, stopwatch, settings shell, focus/bedtime logic — usable everywhere Flutter runs | none | Planned |
| 2 | **Android**: timer + alarm firing, permissions, ring UI, snooze, boot reschedule | Kotlin (bulk of native effort) | Planned |
| 3 | Focus + bedtime UI wired to timer/alarm engines | none new | Planned |
| 4 | iOS adapter (AlarmKit where available) | Swift | Planned |
| 5 | Desktop targets — same app, new adapter + tray packaging ("embedding" = adding build targets) | small | Planned |
| 6 | Own-OS adapter + embedder — only once your OS exposes app runtime + scheduling/notification APIs | your OS's stack | Planned |

**Build order rule:** do not start a phase before the previous phase's shared logic and tests are complete. Native code enters only at Phase 2; later platforms add adapters, not rewrites.

## 6. What stays the same vs. what changes for your own OS

- **Same:** every screen, model, engine function, test, storage layer, and feature.
- **Changes:** only files under `platform/<os>/` — one scheduler, one notification/audio/haptic binding, and one capability profile.
- **Own-OS phase starts only when the OS exposes an app runtime plus scheduling/notification APIs.** If the OS has no alarm/scheduler API yet, that is the only thing standing between the app and the platform; the app itself is done.
- **Flutter embedding path:** Flutter has a documented engine-embedder path, so the future OS would host the Flutter engine and implement the platform adapter. This is not built now; it is simply not blocked.
- **Doesn't exist at all:** backend, accounts, sync, analytics.

## 7. Current status and next steps

**Now:** planning only. The repository contains this README.

**Next:** start Phase 0 — create the `clock_core` package and its test suite (models, `nextOccurrence`, timer deadlines, focus/streak math). No UI, no plugins, no native code.

**Decisions to lock before Phase 0 tests are finalized:**

1. **DST gap policy:** when a spring-forward transition skips the alarm's local time, skip that occurrence or shift it to 03:00. (Fall-back overlap already fires once.)
2. **State management:** Riverpod or Bloc for `app/state/`.
