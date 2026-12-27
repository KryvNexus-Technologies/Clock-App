# clock_app

Flutter front end for the offline krynara clock app.

Phase 1 screens:

- **World clock** — local time plus saved cities with DST-aware local times, day labels and UTC offsets.
- **Stopwatch** — start/stop, laps with split and total times, reset.
- **Settings** — theme (system/light/dark), 24-hour toggle, show-seconds toggle, offline note.

All time rules live in the pure Dart [`clock_core`](../packages/clock_core) package. Settings and saved cities are stored locally with `shared_preferences`.

## Run

```sh
flutter pub get
flutter run -d chrome    # web
flutter run               # Android/iOS device or emulator
```

## Test

```sh
flutter analyze
flutter test
```
