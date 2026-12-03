# Tasks

## 1. Backends report services and signal

- [x] 1.1 `scripts/ble_backend.gd`: `device_found(id, name, rssi := 0, services := PackedStringArray())`; document scan kind `"any"`.
- [x] 1.2 `native/ble/src/lib.rs`: scan kind `"any"` uses the union of all wanted services; the `found` event text is `"<rssi>|<services>|<name>"` with short service ids as the rest of the library uses. `cargo check`, then rebuild `bin/libcyckling_ble.so`.
- [x] 1.3 `native/android-ble/.../CycklingBlePlugin.kt`: same scan kind and `found` text from `result.rssi` and `scanRecord.serviceUuids`.
- [x] 1.4 `scripts/native_ble_backend.gd` and `scripts/android_ble_backend.gd`: parse the new `found` text (split limit 2) and emit the richer signal.
- [x] 1.5 `scripts/web_ble_backend.gd`: `scan("any", all)` asks the chooser with every wanted service as filters (or all devices).

## 2. Search in TrainerService

- [x] 2.1 `search()` and `stop_search()`: scan kind `"any"`, `scanning` flag, 30 s timeout checked against `clock`, `found_changed` on start and stop.
- [x] 2.2 `found` entries become `{name, kind, rssi, order}`; `kind_for(services)` maps services to trainer / hr / controller / unknown; order fixed on first sight (remembered first, then RSSI). Already-connected ids are skipped.
- [x] 2.3 `connect_found(id)` stops the search and marks the entry connecting; `_on_connected` picks the slot from services when the scan kind is `"any"`, disconnects an occupied slot through `disconnect_kind`, and refuses a device with no wanted service with "%s is not a trainer, heart rate strap or controller."
- [x] 2.4 Update every caller of `found` (devices screen, reconnection path) for the new entry shape.

## 3. Icons

- [x] 3.1 Add SVG icons to `assets/ui/icons/`: search, trainer, heart, controller, unknown, signal-1 to signal-4.
- [x] 3.2 `scenes/ui.gd`: `icon(parent, name)` returning a tinted `TextureRect` sized for the row, and an icon option on the button helper if needed.

## 4. Devices screen

- [x] 4.1 Search button with icon at the top (Stop while searching, primary when nothing is connected); auto-search on open when Bluetooth is available and the backend lists devices.
- [x] 4.2 "My devices": the three cards without Connect; empty slot reads "Not connected"; Reconnect and Disconnect as today.
- [x] 4.3 "Nearby devices": header "Searching…" with the rotating icon; rows as full-width flat buttons (icon, name, type text, signal bars), "Connecting…" state; wake hint while empty and searching; "No devices found" with three tips and "Search again" after an empty search.
- [x] 4.4 Static `signal_bars(rssi)` (0 hides bars, thresholds −60 / −70 / −80).
- [x] 4.5 Keep Show all devices, Supported trainers and Trainer details on the trainer card; Show all devices applies to the search.

## 5. Text and tests

- [x] 5.1 French rows in `assets/i18n/strings.csv` for every new string; update the word lists in `tests/test_language.gd`.
- [x] 5.2 `tests/test_trainer.gd`: one search lists a trainer, a strap and a controller with their kinds; order is stable when a stronger device arrives; tapping a strap fills the hr slot; a power meter replaces a connected trainer; an unknown device is refused; the search stops after 30 s on the fake clock; old two-argument `device_found` still works.
- [x] 5.3 `signal_bars` test; `test_layout` glyph and layout checks pass on the devices screen at 800×480 and in French.
- [x] 5.4 Run the full suite headless and a driven check of the devices screen with the fake backend (searching, list, connecting, empty state screenshots).
