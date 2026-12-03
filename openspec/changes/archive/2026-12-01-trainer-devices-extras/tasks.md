# Tasks

All tests run with `godot --headless -s tests/run_tests.gd`.

## 1. FTMS protocol

- [x] 1.1 In `scripts/ble_protocol.gd`, add `OP_SPIN_DOWN`, `FITNESS_MACHINE_STATUS := "2ada"`, `spin_down()`, `parse_machine_status()`, and `result`/`params` in `parse_control_response()`. Add tests in `tests/test_trainer.gd` for the spin-down bytes, a spin-down reply with 32.00–36.00 km/h, status 0x14 values 1–4, status 0xFF, and a "not supported" reply. Verify they pass.
- [x] 1.2 Extend `BleProtocol.trainer_grade()` with `max_grade` and `mass_ratio` defaults; add tests for 6 % × 90/75 = 7.2 % and an 18 % road capped at 12 %, keeping the three existing grade checks unchanged. Verify they pass.

## 2. Another app holds the trainer

- [x] 2.1 In `scripts/ble_device.gd`, replace `refused` with `held`: subscribe to 0x2ADA for FTMS trainers, enter `held` on a refused Request Control or a 0xFF status, keep the latest command, add `tick(now)` that re-requests control after 10 s, and on grant send start plus the pending command and emit "ERG is back". Call `trainer.tick()` from `TrainerService._process`. Rewrite `test_control_refused` and add tests: retry after 10 s (using the service `clock`), start + 200 W after grant, and 0xFF moving a granted trainer to held. Verify they pass.
- [x] 2.2 In `scenes/devices_screen.gd`, show "Another app holds the trainer. You ride on its power; ERG comes back when it lets go." as a warn status on the trainer card and hide the ready banner while held; refresh on the device's `state_changed`. Verify the layout test still opens the devices screen without errors.

## 3. Trainer details

- [x] 3.1 In `scripts/trainer_service.gd`, add `trainer_mass_kg` (0 = unset, 40–150) and `max_grade` (5–20, default 20) with setters, saved and clamped in `settings.json`, and pass them to `trainer_grade()` in `_apply_mode`. Add a test that both survive a reload and that an old settings file loads defaults. Verify it passes.
- [x] 3.2 In `scripts/ble_device.gd`, add `calibrate()` and the `calibration_changed(text)` signal mapping the spin-down reply and status values to the prompts in design.md, and have `TrainerService` re-apply the mode after success or error. Add tests feeding the reply and status bytes and checking the texts and the resent mode command. Verify they pass.
- [x] 3.3 In `scenes/devices_screen.gd`, add a "Trainer details" fold on the trainer card (collapsed by default) with Calibrate (only for a connected controllable BLE trainer) and its status text, a Trainer mass slider with an "Off" first step, and a Max grade slider, each with a one-line muted explanation. Verify the devices screen opens headless without errors.

## 4. Show all devices

- [x] 4.1 Add `all` to `BleBackend.scan()` and the GDScript wrappers (`native_ble_backend.gd`, `android_ble_backend.gd` including the pending-permission scan, `web_ble_backend.gd`). Verify existing backend tests pass.
- [x] 4.2 In `native/ble/src/lib.rs`, accept `all`: empty `ScanFilter`, a `scan_all` flag, report only named peripherals. Verify with `cargo check` in `native/ble`.
- [x] 4.3 In `CycklingBlePlugin.kt`, accept `all`: no filters, skip nameless results. In the web shim, use `acceptAllDevices` with `optionalServices`. Verify by reading the diff against 4.2 (no Android build here).
- [x] 4.4 In `TrainerService`, add the saved `show_all_devices` setting passed for trainer scans only, and the switch on the devices screen with "For trainers that don't show up, for example on a Chromebook." Add tests that the trainer scan receives `all` when on, the hr scan never does, and the setting survives a reload. Verify they pass.

## 5. Wake hint

- [x] 5.1 Add `TrainerService.scanning` (set in `scan()` for listing backends, cleared on connect and disconnect, `found_changed` emitted), and show the "Found nearby" card while scanning with "Wake it by turning the pedals, then pick it from the list." first. Add a test that a listing scan sets `scanning` and `connect_found` clears it. Verify it passes.

## 6. Supported trainers list

- [x] 6.1 Add `data/trainers.json` with well-known models (Wahoo, Tacx, Elite, Saris, JetBlack, Zwift, Wattbike and a few power meters), statuses per design.md risk note, one short note each; mark "Tested" only for models the maintainer confirms. Verify the file parses and every status is one of the four values (test in 6.2).
- [x] 6.2 Add `scripts/trainer_list.gd` with `load()`, `filter(models, search, status)` and `counts(models, search)`, sorted by brand then model. Add `tests/test_trainer_list.gd` covering case-insensitive search, counts following the search, a status filter, empty results, and the data file check. Verify they pass.
- [x] 6.3 Add `scenes/supported_trainers.tscn` and `.gd`: search, chips "Tested (n)" etc. toggling one status, a section per brand, model rows that expand a note, the no-match line, and Back to the devices screen; add a "Supported trainers" button on the devices screen. Verify the screen opens headless without errors and passes the layout check.

## 7. Strings and wrap-up

- [x] 7.1 Add French rows to `assets/i18n/strings.csv` for every new string, including status labels and model notes, and add the notes to `tests/test_language.gd`'s checked strings. Verify the language test reports none missing.
- [x] 7.2 Run the full suite and confirm no new failures; tick the five Devices items in `TODO.md`.

## Workflow follow-up

- Archive the change and check `openspec/specs/supported-trainers/` exists and `trainer-connection`/`trainer-control` gained the new requirements.
