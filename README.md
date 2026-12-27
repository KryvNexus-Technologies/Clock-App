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
| Your own OS (last) | Adapter in whatever your OS exposes | Same interfaces, zero changes above |

## Roadmap

| Phase | Deliverable | Native code |
|---|---|---|
| 0 | `clock_core` package + tests: models, `nextOccurrence`, timer deadlines, focus/streak math | none |
| 1 | World clock, stopwatch, settings shell, focus/bedtime logic — usable everywhere Flutter runs | none |
| 2 | **Android**: timer + alarm firing, permissions, ring UI, snooze, boot reschedule | Kotlin (bulk of native effort) |
| 3 | Focus + bedtime UI wired to timer/alarm engines | none new |
| 4 | iOS adapter (AlarmKit where available) | Swift |
| 5 | Desktop targets — same app, new adapter + tray packaging ("embedding" = adding build targets) | small |
| 6 | Own-OS adapter + embedder — only once your OS exposes app runtime + scheduling/notification APIs | your OS's stack |
