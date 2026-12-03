# Design

## Context

`trainer-connection` defined `BleBackend` (a raw-bytes interface) and decodes everything in GDScript. Godot has no Bluetooth support, so desktop needs a native library. See proposal.md for motivation and the spec delta for behavior.

## Goals / Non-Goals

**Goals:**
- A native layer that only scans, connects, subscribes, writes and reports events. No protocol knowledge.
- Same event vocabulary as the web shim (`found`, `connected`, `notified`, `disconnected`, `failed`), so the GDScript wrappers stay small.

**Non-Goals:**
- Code signing and notarization, ANT+, background scanning.

## Decisions

### btleplug through godot-rust (gdext), not SimpleBLE
btleplug is one async Rust API over BlueZ (Linux), WinRT (Windows) and CoreBluetooth (macOS). godot-rust builds it as a GDExtension with no C++ glue or build system to maintain. SimpleBLE would need a godot-cpp binding and CMake for three platforms. Trade-off: a Rust toolchain in the build, which CI provides.

### Threading
`NativeBle` (RefCounted, exposed to GDScript) starts one background thread running a Tokio runtime. GDScript calls send commands over a channel. The worker sends events over another channel, and `poll()` drains them into an Array of `[type, id, text, bytes]`. Nothing calls back into Godot from the worker thread, which keeps it safe with Godot's main-thread rules.

### Worker behavior
- On start: take the first adapter. If none, mark unavailable and emit `unavailable` with the reason.
- `scan(kind)` starts a scan filtered on the service UUIDs for the kind (FTMS + Cycling Power, or Heart Rate) and reports each matching device once (`found`, id, name).
- `connect` connects, discovers services and reports `connected` with the 16-bit service ids found, then starts one notification task per device.
- `subscribe` and `write` look the characteristic up by UUID. Writes use write-with-response, like the FTMS control point needs.
- Adapter disconnect events become `disconnected`.

### GDScript side
`NativeBleBackend extends BleBackend` polls each frame and re-emits the base signals. `picks_device = false`, so `TrainerService` lists found devices, and already auto-connects a remembered id. `BleBackend` gains `availability_changed`, which the service forwards as `devices_changed` so the screen updates once the adapter is ready. `TrainerService.platform_backend()` returns it on desktop when the `NativeBle` class exists. If the library is missing, there's no backend and the screen shows the no-Bluetooth message.

### Packaging
- `native/ble` (Cargo crate, cdylib) builds into `bin/`, and `bin/cyckling_ble.gdextension` lists the library per platform.
- The web preset excludes `bin/*` (the single-threaded web build has no extension support).
- Export presets for Windows, macOS and Linux. On macOS, the export's Bluetooth usage description is set.
- `.github/workflows/native.yml` builds the library on ubuntu, windows and macos runners and uploads the binaries.

## Risks / Trade-offs

- [Windows and macOS builds can't be run on this Linux machine] → The CI workflow builds them. Running them with a trainer needs a person with hardware on each OS.
- [BlueZ needs the user to be allowed to use Bluetooth (usually the default desktop session)] → The `unavailable` reason from BlueZ is shown as-is.
- [Linux library links to libdbus] → Present on every desktop with BlueZ. Packaging into Flatpak/AppImage is out of scope.
