# Proposal

## Why

Android is the third platform tier. Tablets and phones next to a trainer are a common setup. Android needs its own Bluetooth backend and a way to hand exported files to the user, since export is hidden on Android in `app-foundation`.

## What Changes

- An Android plugin (Kotlin) exposing Bluetooth LE scan, connect and raw byte exchange to the existing protocol layer.
- Runtime permissions (Bluetooth scan/connect, and location on older Android versions), with clear messages when they are refused.
- Keep the screen on and the ride running while the app is in the foreground during a ride.
- Activity export on Android saved to the Downloads folder (FIT, and GPX for free rides).
- Android export preset with touch-sized buttons and landscape orientation (the screens are laid out for landscape).
- Out of scope: background riding with the screen off, Play Store publishing.

## Capabilities

### New Capabilities
- None.

### Modified Capabilities
- `trainer-connection`: real trainers can be connected on Android. Requires `trainer-connection` to be archived first.
- `activity-export`: exported files are saved to the device's Downloads folder on Android. Requires `app-foundation` to be archived first.
- `ride-recording`: the screen stays on while a ride is recording (all platforms, needed most on Android).

## Dependencies

- **Depends on:** `app-foundation` (`activity-export`), `trainer-connection` (service interface and protocol layer).
- **Independent of:** `desktop-bluetooth`, `structured-workouts`, `free-ride`. If `free-ride` is already done, GPX sharing is included; if not, `free-ride` adds it later.

## Impact

- Android build toolchain (SDK, Gradle custom build) and a Kotlin plugin.
- Performance checks of the 3D world on mid-range devices, if `free-ride` is done.
