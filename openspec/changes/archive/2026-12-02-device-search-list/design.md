# Design

## Context

- `TrainerService.scan(kind)` scans for one slot's services (`WANTED[kind]`), fills `found` (id → name) and auto-connects a remembered id. `_on_connected` checks the services against `WANTED[_scan_kind]` and refuses a mismatch.
- Backends emit `found(id, name)` only. The Rust library (`native/ble/src/lib.rs`) has the advertised services and RSSI in `props` but drops them; Android's `onScanResult` has `result.rssi` and `scanRecord.serviceUuids`. Both report a device once per scan (`reported` set / `found.putIfAbsent`).
- Web (`picks_device = true`) uses `navigator.bluetooth.requestDevice`, so the browser shows its own chooser and the page never sees a list.
- `devices_screen.gd` builds three `_device_card`s with Connect buttons and a "Found nearby" card; it rebuilds everything on `found_changed`.
- The project has no icon assets yet, and `test_ui_text_glyphs` rejects characters the bundled font lacks (▾ ▸ failed before), so icons cannot be Unicode symbols.

## Goals / Non-Goals

**Goals:**
- One Search button and one live list for every kind, tap a row to connect, the slot picked from services.
- Type icon, name, type text and signal bars per row; stable order; clear searching / empty states.
- Keep the existing reconnect, remembered devices, Show all devices, held trainer and calibration behaviour.

**Non-Goals:**
- Live RSSI updates after a device is first listed (bars show the signal at discovery).
- Connecting several devices from one tap, or multi-select.
- An in-page list on the web (Web Bluetooth's `requestLEScan` is behind a flag).
- Battery level, firmware or other per-device details in the list.

## Decisions

1. **Scan kind `"any"`.** Backends take `scan("any", all)`; the service filter is the union of `WANTED` values. `scan(kind)` stays for Reconnect of a remembered device. Alternative: three scans in a row — slower and the backends support one scan at a time.
2. **Slot from services at connect time.** `_on_connected` picks the slot from the services read: Fitness Machine or Cycling Power → trainer, Heart Rate → hr, Zwift services → controller, in that order (a trainer that also exposes Heart Rate stays a trainer). When the scan kind is a single slot (Reconnect), the old check stays. The type shown in the list uses the same rule on advertised services, with "unknown" when none match.
3. **Richer `found` event, name last.** Native and Android `found` text becomes `"<rssi>|<services comma-separated>|<name>"`, split with a limit of 2 so a name may contain `|`. RSSI is `0` when unknown. Web emits RSSI 0 and no services (the chooser already filtered). `device_found` gains `rssi: int` and `services: PackedStringArray`; `TrainerService.found` becomes id → `{name, kind, rssi, order}`. Existing tests that emit `device_found(id, name)` keep working through default arguments.
4. **Stable order.** Each entry gets an `order` key when it is first seen: remembered ids first, then by RSSI against the rows already listed at that moment, and never re-sorted later. Simpler than tracking live RSSI and fixes the "row jumps under the finger" problem every scanning app has.
5. **Signal bars.** 4 bars: ≥ −60 dBm 4, ≥ −70 3, ≥ −80 2, else 1; RSSI 0 (unknown) hides the bars. A pure static function in `devices_screen.gd`, tested.
6. **30-second timeout** in `TrainerService` with a `SceneTreeTimer`-free clock check in `_process` (the service already has an injectable `clock` for tests). Auto-search on screen open only when Bluetooth is available and the backend lists devices (not web, where opening the chooser needs a click).
7. **Icons as SVG files** in `assets/ui/icons/` (search, trainer, heart, controller, unknown, signal-1..4), drawn as simple single-colour strokes and tinted with `modulate` from the theme's text colour. Godot imports SVG natively. The "Searching…" animation is a `Tween` on the search icon's rotation, stopped when the search ends.
8. **Layout.** Top: title row with the Search button (primary style when nothing is connected). Then "My devices" (the three cards, without Connect), then "Nearby devices" (header with state, rows or empty state), then the trainer extras (Show all devices, Supported trainers, Trainer details) and Riding as today. Each row is a flat `Button` the full width with an `HBoxContainer` inside, at least `UI.MIN_TOUCH` tall, so the whole row is the tap target and keyboard focus works.
9. **Replace in slot.** Connecting a device into an occupied slot calls the existing `disconnect_kind(kind)` first, so remembered device and reconnection handling stay in one place.

## Risks / Trade-offs

- [Native library rebuild] The Rust and Kotlin changes need `bin/libcyckling_ble.so` and the Android AAR rebuilt; the CI workflow builds both. Locally only `cargo check` and a Linux rebuild are possible.
- [Advertised services missing] Some trainers advertise only a name; they list as "unknown" (with Show all devices on) and still connect correctly because the slot is decided after connecting.
- [Trainer with HR] A trainer exposing Heart Rate goes to the trainer slot; its heart rate is not used as the strap. Same as today.
- [Web] Riders on the web still see the browser's chooser, not the in-app list; the spec says so explicitly.
- [Auto-search] Starting a scan on screen open uses the radio for 30 s; acceptable and what other apps do.
