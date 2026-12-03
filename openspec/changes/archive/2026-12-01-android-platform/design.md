# Design

## Context

Bluetooth goes through `BleBackend` (raw bytes); web and desktop backends exist. Godot's Android build loads Java/Kotlin plugins (plugin API v2) packaged as an AAR and registered by an editor export plugin. See proposal.md for motivation and the spec deltas for behavior.

## Goals / Non-Goals

**Goals:**
- A Kotlin plugin that is only a byte pipe (scan, connect, subscribe, write) plus a Downloads writer.
- A reproducible toolchain (Android SDK from nix, JDK 17, Gradle wrapper).

**Non-Goals:**
- Background riding with the screen off (foreground service), Play Store publishing, release signing.

## Decisions

### Kotlin GodotPlugin, not btleplug's Android backend
btleplug's Android support needs JNI class loading set up from Java anyway. A small Kotlin plugin calling `BluetoothLeScanner`/`BluetoothGatt` is simpler and is the documented Godot plugin path.

### Plugin shape (`native/android-ble`, singleton `CycklingBle`)
- Methods: `isAvailable`, `unavailableReason`, `scan(kind)`, `stopScan`, `connectDevice(id)`, `subscribe(id, characteristic)`, `write(id, characteristic, bytes)`, `disconnectDevice(id)`, `poll()`, `saveToDownloads(name, mime, bytes)`.
- Events are queued from Android's Binder threads and drained by `poll()` as `type|id|hex|text` strings (the text comes last so device names may contain `|`). Like desktop, nothing calls into Godot from another thread.
- Android allows one GATT operation in flight per device, so subscribe and write go through a per-device queue advanced by `onDescriptorWrite` / `onCharacteristicWrite`.
- Subscribing writes the CCC descriptor (0x2902) with notify or indicate depending on the characteristic (FTMS control point indicates).
- `saveToDownloads` uses MediaStore on Android 10+, and the public Downloads directory below that (with WRITE_EXTERNAL_STORAGE limited to SDK ≤ 28).

### Manifest and permissions
The plugin's library manifest declares BLUETOOTH_SCAN (neverForLocation), BLUETOOTH_CONNECT, legacy BLUETOOTH/BLUETOOTH_ADMIN/ACCESS_FINE_LOCATION (maxSdk 30), and the plugin's v2 meta-data. At runtime `TrainerService` calls `OS.request_permissions()` before the first scan on Android and listens to `on_request_permissions_result`. A refusal sets the unavailable reason.

### Godot side
- `AndroidBleBackend extends BleBackend` (like the native one, `picks_device = false`), used when the `CycklingBle` singleton exists.
- `addons/cyckling_ble_android` holds the editor export plugin that adds the AAR for Android exports.
- The Android export preset uses the Gradle build, landscape orientation (screens are designed for landscape), and the debug keystore.
- `ActivityExport` on Android calls `saveToDownloads`, and success shows "Saved to Downloads/<name>".
- `DisplayServer.screen_set_keep_on` follows the recorder state on all platforms.

### Toolchain
`tools/android-sdk.nix` (platform 36, build-tools 36.1.0) plus JDK 17. Godot's editor settings for SDK/JDK paths are provided through a separate config home during automated exports, so the user's editor settings are untouched.

## Risks / Trade-offs

- [No Android device or emulator in the automated run] → Verified: the plugin compiles, the APK builds, the manifest has the permissions and plugin entry, and the classes are in the APK. Pairing a trainer on a real tablet needs a person with hardware.
- [Vendor Bluetooth stacks differ (GATT 133 errors)] → Errors are reported as messages, and Reconnect retries. Tuning needs real devices.
- [Android SDK license] → Accepted only when building `tools/android-sdk.nix` with the explicit environment variable.
