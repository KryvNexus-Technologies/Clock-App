# Clock-App

Cross-platform krynara clock.

A standalone Flutter clock app covering world clock, stopwatch, timers, alarms, focus sessions, and bedtime. The UI and shared engine (`clock_core`, pure Dart with no Flutter imports) are reused across platforms; thin native adapters handle only what Flutter can't reach. It is offline-only (no backend, accounts, sync, or analytics) and built mobile-first: Android, then iOS, desktop, and own OS later behind the same interfaces.

## Stack and language split

| Layer | Language | Notes |
|---|---|---|
| UI + all screens | Dart / Flutter | ~80% of the codebase |
| Shared engine | Dart (pure package, no Flutter imports) | ~15% |
| Android OS kernel | Kotlin | Only where Flutter can't reach: `AlarmManager`, receivers, ringing service, DND |
| iOS / macOS (later) | Swift | AlarmKit / notifications |
| Windows / Linux desktop (later) | Dart FFI, small Rust only if unavoidable | Tray app, toast/D-Bus, scheduler |
| Krynara OS | Adapter in the OS | Same interfaces, zero changes above |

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

- **Phase 0 — done**: `packages/clock_core` pure Dart engine with models, `nextOccurrence`, countdown deadlines, stopwatch state, focus cycle + streak math, bedtime math, world-clock time zones, formatting helpers, and unit tests.
- **Phase 1 — done**: `app/` Flutter app with world clock (DST-aware, add/remove cities), stopwatch (laps, reset), settings shell (theme, 12/24-hour, seconds) and persisted preferences. Focus/bedtime logic lives in `clock_core` with tests; their UI arrives in Phase 3.
- **Next**: Phase 2 — Android native adapter (timer/alarm firing, permissions, ring UI, snooze, boot reschedule). Note that `app/android` and `app/ios` platform folders exist, but no native Kotlin/Swift code has been added yet.

## Project layout

```text
packages/clock_core/   Pure Dart shared engine (no Flutter imports)
  lib/src/models.dart           ClockTime, Alarm, weekday helpers
  lib/src/next_occurrence.dart  nextOccurrence / nextTimeOfDay
  lib/src/countdown_timer.dart  deadline-based countdown timer
  lib/src/stopwatch_state.dart  timestamp-based stopwatch state
  lib/src/focus_math.dart       FocusCycle and daily streaks
  lib/src/bedtime_math.dart     BedtimeSchedule (wind-down, sleep, wake)
  lib/src/world_clock.dart      city catalogue + DST-aware city times
  lib/src/formatting.dart       12/24h, stopwatch and offset formatting
  test/                         Unit tests

app/                     Flutter app (Android, iOS, web targets generated)
  lib/main.dart          Startup: init time zones, load prefs, run app
  lib/app.dart           MaterialApp + light/dark themes
  lib/state/             ChangeNotifier controllers (settings, saved cities)
  lib/screens/           World clock, add city, stopwatch, settings, shell
  test/                  Controller and widget tests
```

## Run and test

```sh
# Pure Dart engine
cd packages/clock_core
dart pub get
dart test

# Flutter app
cd app
flutter pub get
flutter test
flutter run -d chrome
```
