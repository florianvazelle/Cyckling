# Proposal

## Why

Only the NativeBle desktop libraries are built in CI. The Android BLE plugin, the tests and the Godot exports are built by hand, so a broken test or a preset that no longer exports goes unnoticed until someone tries to ship.

## What Changes

- A `build` workflow runs on every push, pull request and by hand, and builds everything:
  - the NativeBle GDExtension for Linux, Windows and macOS (the existing `native.yml`, now called as a reusable workflow),
  - the CycklingBle Android plugin AAR (`native/android-ble`),
  - the headless test suite (`tests/run_tests.gd`),
  - a Godot export of every preset in `export_presets.cfg` (Web, Linux, Windows, macOS, Android), with the native libraries and the AAR from the jobs above.
- The exported builds are uploaded as workflow artifacts.
- `native.yml` no longer runs on its own pushes (the `build` workflow covers them); it can still be started by hand.
- Out of scope: code signing and notarization (macOS, Windows), a release-signed Android build, publishing releases.

## Capabilities

### New Capabilities
- `ci-build`: what the continuous integration builds and checks on every change, and what it hands back.

### Modified Capabilities
- None.

## Impact

- `.github/workflows/build.yml` (new), `.github/workflows/native.yml` (triggers only).
- No app code changes. Uses the Godot version the project is pinned to (4.7.2, as in `native/android-ble/build.gradle`).
