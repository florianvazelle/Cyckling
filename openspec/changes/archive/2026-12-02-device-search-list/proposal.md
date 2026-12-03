# Proposal

## Why

Pairing works one slot at a time today: the rider presses Connect on the trainer card, the heart rate card or the controller card, and each press starts a separate scan for that one kind. Found devices show as plain names under "Found nearby" with a Connect button each. There is no single place that shows everything nearby, no hint of what each device is or how close it is, and no clear "searching / done searching" state. Bluetooth apps riders already know (phone settings, Garmin Connect, Wahoo, Zwift's pairing screen) all work the same way: a search button with a magnifier icon, one live list of every nearby device with its type and signal, and a tap on a row to pair it. Cyckling should follow that pattern.

## What Changes

- The devices screen gets one **Search** button with a magnifier icon at the top. Search scans for every device kind the app uses at once (trainers and power meters, heart rate straps, ride controllers). On desktop and Android a search starts by itself when the screen opens and stops after 30 seconds; Search starts it again and turns into Stop while it runs.
- A **"Nearby devices"** list shows every found device as one row: a type icon (trainer, heart rate, controller, unknown), the name, the type in words, and signal bars. Rows are sorted once when they appear (remembered devices first, then strongest signal) and do not jump around afterwards.
- **Tapping a row connects it.** The row shows "Connecting…" and the device goes into the right slot from its services: trainer, heart rate strap or controller. A device that replaces one already in that slot disconnects the old one. A device with none of the services is refused with the existing message.
- **Clear states:** "Searching…" with an animated icon while scanning; when a search ends with nothing found, an empty state with three short tips (wake it by turning the pedals, close other apps that hold it, turn on "Show all devices") and a "Search again" button.
- The three device cards stay as a **"My devices"** section above the list, showing what is connected with Disconnect, and Reconnect for a remembered device. Their per-card Connect buttons go away; Search replaces them.
- "Show all devices" now applies to the whole search, not only trainers.
- **Web:** Web Bluetooth cannot list devices inside the page; Search opens the browser's own device chooser filtered on all the kinds at once, and the picked device goes into its slot by its services.
- Backends report what they see in a scan: advertised services and signal strength (RSSI), alongside id and name.

## Capabilities

### New Capabilities
- `device-discovery`: searching for nearby Bluetooth devices, listing them with type and signal, and connecting the one the rider picks into the right slot.

### Modified Capabilities
- `trainer-connection`: "Device cards" becomes the "My devices" summary without per-card Connect, and "Show all devices" applies to every search, not just trainers.

## Impact

- `scenes/devices_screen.gd` (layout rework), `scenes/ui.gd` (icon button helper if needed).
- `scripts/trainer_service.gd`: `search()`, found entries with kind and RSSI, slot chosen from services, search timeout.
- `scripts/ble_backend.gd`, `native_ble_backend.gd`, `android_ble_backend.gd`, `web_ble_backend.gd`: a scan kind `"any"` and richer `found` events.
- `native/ble/src/lib.rs` and `native/android-ble/.../CycklingBlePlugin.kt`: scan filter for all kinds, report advertised services and RSSI. Both native libraries need rebuilding.
- New icons in `assets/ui/` (magnifier, trainer, heart, controller, unknown, signal bars) as small SVGs.
- `assets/i18n/strings.csv`, `tests/test_trainer.gd`, `tests/test_language.gd`.
