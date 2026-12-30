# krynara clock

A cross-platform, offline-only clock app covering world clock, alarms, timers,
stopwatch, focus sessions and bedtime.

All UI and shared clock logic are written in Dart / Flutter and reused across
platforms. Thin native adapters handle only what Flutter cannot reach — alarm
scheduling, background ringing and notifications. There is no backend, account,
sync or analytics: everything stays on the device.

Built mobile-first: Android, then iOS, desktop and Krynara OS behind the same
interfaces.

## Contents

- [Features](#features)
- [Roadmap](#roadmap)
- [Status](#status)
- [Architecture](#architecture)
- [Project layout](#project-layout)
- [Requirements](#requirements)
- [Getting started](#getting-started)
- [Testing](#testing)
- [Local storage](#local-storage)
- [Design notes](#design-notes)
- [Contributing](#contributing)
- [License](#license)

## Features

| Area | What works today |
|---|---|
| World clock | Local time plus a saved city list with DST-aware times, day labels and UTC offsets; add/remove cities from the built-in catalogue. |
| Alarm | Weekly repeating alarms with label and weekday selection; enable/disable, edit, delete, snooze 5 minutes, dismiss. Persisted locally. |
| Timer | Countdown timer with presets (1m to 1h), start, pause, resume, reset, and a dismissible "Time's up" alert. Deadline-based, so it never drifts. |
| Stopwatch | Start/stop, laps with split and total times, reset. |
| Ringing overlay | Full-screen alarm/timer alert above the shell with snooze/dismiss actions. |
| Settings | Theme (system / light / dark), 24-hour clock toggle, show-seconds toggle, offline note. |

Focus sessions and bedtime have complete engines and tests in `clock_core`;
their screens arrive in Phase 3.

Alarms and timers currently fire while the app process is alive. Background /
killed-app firing, exact-alarm permissions and boot rescheduling are the next
native step (Phase 2).

## Roadmap

| Phase | Deliverable | Native code |
|---|---|---|
| 0 | `clock_core` package + tests: models, `nextOccurrence`, timer deadlines, focus/streak math | none |
| 1 | World clock, stopwatch, settings shell, focus/bedtime logic — usable everywhere Flutter runs | none |
| 2 | **Android**: timer + alarm firing, permissions, ring UI, snooze, boot reschedule | Kotlin (bulk of native effort) |
| 3 | Focus + bedtime UI wired to timer/alarm engines | none new |
| 4 | iOS adapter (AlarmKit where available) | Swift |
| 5 | Desktop targets — same app, new adapter + tray packaging ("embedding" = adding build targets) | small |
| 6 | Krynara-OS adapter + embedder — scheduling/notification APIs | OS's stack |

## Status

- **Phase 0 — done**: `packages/clock_core` pure Dart engine with models,
  `nextOccurrence`, countdown deadlines, stopwatch state, focus cycle + streak
  math, bedtime math, world-clock time zones, formatting helpers, and unit
  tests.
- **Phase 1 — done**: `app/` Flutter app with world clock (DST-aware,
  add/remove cities), stopwatch (laps, reset), settings shell (theme, 12/24-hour,
  seconds) and persisted preferences. Focus/bedtime logic lives in `clock_core`
  with tests; their UI arrives in Phase 3.
- **Phase 2 — in progress**:
  - Done (Dart side): `ClockPlatform` contract + foreground
    `InProcessClockPlatform` fallback; persisted alarms with `nextOccurrence`
    scheduling, snooze and dismiss; countdown timer controller; Alarm and Timer
    screens; full-screen ringing overlay.
  - Next: Android Kotlin adapter implementing `ClockPlatform` (exact alarms,
    permissions, ringing foreground service, boot reschedule). `app/android`
    and `app/ios` platform folders exist, but no native Kotlin/Swift code has
    been added yet.

## Architecture

| Layer | Language | Notes |
|---|---|---|
| UI + all screens | Dart / Flutter | ~80% of the codebase |
| Shared engine (`clock_core`) | Dart (pure package, no Flutter imports) | ~15% |
| Android OS kernel | Kotlin | Only where Flutter can't reach: `AlarmManager`, receivers, ringing service, DND |
| iOS / macOS (later) | Swift | AlarmKit / notifications |
| Windows / Linux desktop (later) | Dart FFI, small Rust only if unavoidable | Tray app, toast/D-Bus, scheduler |
| Krynara OS | Adapter in the OS | Same interfaces, zero changes above |

Key ideas:

- **Shared engine**: every clock rule (next alarm occurrence, countdown
  deadlines, stopwatch elapsed time, focus streaks, bedtime windows, world
  clock time zones, formatting) lives in `clock_core` with no Flutter imports,
  so it is fast to unit-test and reusable on any platform.
- **State is deadline-based**: timers and stopwatches store absolute
  timestamps instead of counting ticks, so UI jank or late callbacks can never
  cause drift.
- **Platform boundary**: `app/lib/platform/clock_platform.dart` defines
  `ClockPlatform` (`scheduleAlarm`, `cancelAlarm`, `scheduleTimer`,
  `cancelTimer`, `requestPermissions`, `stopRinging`, `rings`). The app computes
  absolute trigger times and hands them to the platform. Today
  `InProcessClockPlatform` implements it with Dart `Timer`s; the Android
  adapter will implement the same interface without changing anything above it.
- **Controllers**: `ChangeNotifier` controllers own settings, saved cities,
  alarms and the timer, persist to `SharedPreferences`, and expose state to
  screens through `ListenableBuilder`.

## Project layout

```text
packages/clock_core/             Pure Dart shared engine (no Flutter imports)
  lib/src/models.dart            ClockTime, Alarm, weekday helpers
  lib/src/next_occurrence.dart   nextOccurrence / nextTimeOfDay
  lib/src/countdown_timer.dart   deadline-based countdown timer
  lib/src/stopwatch_state.dart   timestamp-based stopwatch state
  lib/src/focus_math.dart        FocusCycle and daily streaks
  lib/src/bedtime_math.dart      BedtimeSchedule (wind-down, sleep, wake)
  lib/src/world_clock.dart       city catalogue + DST-aware city times
  lib/src/formatting.dart        12/24h, countdown, stopwatch and offset formatting
  test/                          Unit tests

app/                             Flutter app (Android, iOS, web targets generated)
  lib/main.dart                  Startup: init time zones, load prefs, wire controllers
  lib/app.dart                   MaterialApp + light/dark themes
  lib/platform/                  ClockPlatform contract + in-process Dart fallback
  lib/state/                     ChangeNotifier controllers (settings, cities, alarms, timer)
  lib/screens/                   World clock, add city, alarm, timer, stopwatch, settings,
                                 ringing overlay, bottom-nav shell
  test/                          Controller, platform and widget tests
```

## Requirements

- Flutter 3.50.x (stable) with Dart 3.14.x — the app uses `sdk: ^3.14.4`.
- `clock_core` uses `sdk: ^3.14.0` with the `timezone` package (`^0.11.2`).
- For mobile runs: Android Studio / SDK and an emulator or device, or Xcode on
  macOS for iOS. Web runs need only Chrome.

## Getting started

```sh
git clone <repository-url>
cd Clock-App

# 1. Pure Dart engine (optional for running the app; useful for engine tests)
cd packages/clock_core
dart pub get

# 2. Flutter app
cd ../../app
flutter pub get
flutter run -d chrome    # web
flutter run              # Android/iOS device or emulator
```

Useful Flutter targets:

```sh
flutter devices          # list available devices / emulators
flutter run -d <id>      # run on a specific device
flutter build apk        # Android debug/release APK (release currently signs with debug keys)
```

## Testing

```sh
# Pure Dart engine
cd packages/clock_core
dart analyze
dart test

# Flutter app
cd app
flutter analyze
flutter test
```

Test coverage includes:

- `clock_core`: models, next-occurrence math, countdown/stopwatch behavior,
  focus and bedtime math, world clock time zones, formatting.
- `app`: controller persistence and scheduling behavior, the in-process
  `ClockPlatform`, and widget tests for every tab, alarm/timer ringing flows,
  and a 320px-wide phone layout check.

## Local storage

All data is stored on-device with `shared_preferences`:

| Key | Contents |
|---|---|
| `settings.themeMode` | `system`, `light` or `dark` |
| `settings.use24Hour` | 24-hour vs 12-hour display |
| `settings.showSeconds` | Whether the world clock shows seconds |
| `worldClock.cityIds` | Ordered list of saved city ids |
| `alarms.items` | JSON-encoded alarm list (id, time, label, weekdays, enabled) |

Malformed stored alarm entries are ignored individually rather than discarding
the whole list.

## Design notes

- **Platform adapters**: keep OS-specific code behind `ClockPlatform`. A new
  platform implements the interface and returns real ring events; the Dart
  controllers, screens and tests stay unchanged.
- **Android next**: `AlarmManager.setExactAndAllowWhileIdle`, permission
  requests (`SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`, `POST_NOTIFICATIONS`,
  `RECEIVE_BOOT_COMPLETED`, foreground-service permissions), a ringing
  foreground service with full-screen UI, a boot receiver that re-arms alarms,
  and snooze via the same controller API.
- **Scheduling rule**: `nextOccurrence(alarm, now)` is strictly after `now`,
  so dismissing an alarm at its ring time naturally picks the next weekly
  occurrence.
- **Offline only**: no network calls, accounts, sync or analytics are part of
  the design. Future features should preserve that.

## Contributing

- Keep `packages/clock_core` free of Flutter imports.
- Put reusable time logic in `clock_core` with unit tests, and keep platform
  code behind `ClockPlatform`.
- Before opening a PR / committing, run `dart analyze && dart test` in
  `packages/clock_core` and `flutter analyze && flutter test` in `app`.
- Follow the existing formatting and lint rules (`flutter_lints` for the app,
  `lints` for `clock_core`).

## License

No license has been chosen for this project yet. Add a `LICENSE` file before
distributing or accepting external contributions.
