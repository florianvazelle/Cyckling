# Tasks

## 1. Toolchain and plugin

- [x] 1.1 Add `tools/android-sdk.nix` and build the SDK; verify platform 36 and build-tools 36.1.0 are present
- [x] 1.2 Write the Kotlin plugin `native/android-ble` (scan, connect, GATT queue, notifications, writes, poll, saveToDownloads, manifest permissions and v2 meta-data) and build the AAR into `addons/cyckling_ble_android/bin`; verify `./gradlew assembleRelease` succeeds
- [x] 1.3 Add the editor export plugin and enable it; verify the project loads with the plugin enabled without errors

## 2. Godot side

- [x] 2.1 Implement `AndroidBleBackend`, permission requests and refusal message, Android export via `saveToDownloads`, and keep-screen-on following the recorder; verify with unit tests using a fake plugin (event parsing, permission refusal reason, export message) and a keep-on test

## 3. Build

- [x] 3.1 Add the Android export preset (Gradle build, landscape, debug keystore), install the Android build template and export a debug APK; verify the APK builds and contains the plugin class, the Bluetooth permissions and the plugin meta-data

## Workflow follow-up

- Installing and riding on a real Android device needs a person with hardware, so it is left out of the automated run.
- Sync specs and archive after the tasks pass.
