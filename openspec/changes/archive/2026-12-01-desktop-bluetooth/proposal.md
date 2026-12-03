# Proposal

## Why

Desktop is the second platform tier. Godot has no Bluetooth support, so Windows, macOS and Linux builds can only use the simulated trainer until a native backend exists.

## What Changes

- A native Bluetooth backend for Windows, macOS and Linux, packaged as a Godot extension. It only scans, connects and exchanges raw bytes, so the existing protocol layer from `trainer-connection` is reused unchanged.
- Candidates to evaluate in a spike: SimpleBLE (C++) or btleplug (Rust, via godot-rust). The design picks one.
- Release export presets for Windows, macOS and Linux, plus CI builds of the native library for all three.
- Platform permission handling: Bluetooth usage description on macOS, BlueZ on Linux.
- Out of scope: ANT+, code signing and notarization (possible later change).

## Capabilities

### New Capabilities
- None.

### Modified Capabilities
- `trainer-connection`: real trainers can be connected on Windows, macOS and Linux builds, not just on the web. Requires `trainer-connection` to be archived first.

## Dependencies

- **Depends on:** `trainer-connection` (service interface and protocol layer).
- **Independent of:** `structured-workouts`, `free-ride`, `android-platform`. Can start as soon as `trainer-connection` is done. A spike can even start earlier, since it carries the most technical risk.

## Impact

- Adds a compiled native dependency and a CI matrix (Windows, macOS, Linux).
- Desktop packaging and per-OS Bluetooth permissions.
