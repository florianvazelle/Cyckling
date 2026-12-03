# Tasks

## 1. Native library

- [x] 1.1 Create the `native/ble` godot-rust crate with btleplug (`NativeBle`: is_available, scan, stop_scan, connect_device, subscribe, write, disconnect_device, poll) and build it for Linux into `bin/`; verify `cargo build --release` succeeds and Godot loads the class
- [x] 1.2 Add `bin/cyckling_ble.gdextension` and exclude `bin/*` from the web export; verify the web export still builds and the Linux export includes the library

## 2. Backend

- [x] 2.1 Implement `NativeBleBackend` (polling, events to signals, availability) and use it from `TrainerService.platform_backend()` on desktop; verify with a unit test feeding fake events through the same handler (found listed, remembered id auto-connects, unavailable message)
- [x] 2.2 Run a real scan on this Linux machine through the extension; verify the adapter is reported available and a 10 s scan for trainers runs without errors (no device is connected)

## 3. Platforms

- [x] 3.1 Add Windows and macOS export presets (macOS Bluetooth usage description) and the CI workflow building the library on Linux, Windows and macOS; verify the presets parse in a headless Godot run and the workflow is valid YAML with the three jobs

## Workflow follow-up

- Connecting a real trainer on Windows, macOS and Linux needs a person with hardware, so it is left out of the automated run. The CI workflow has not been run (that needs a push to GitHub).
- Sync specs and archive after the tasks pass.
