# Tasks

## 1. Bluetooth layers learn the Zwift controller ids

- [x] 1.1 In `native/ble/src/lib.rs`, add scan kind "controller" (services fc82 and the Zwift 128-bit 0001), report "fc82"/"0001" in `connected`, map short ids "0001"–"0004" to the Zwift base, and write without response when the characteristic has no WRITE property. Verify with `cargo check` (passed via a nix shell).
- [x] 1.2 Same in `native/android-ble/.../CycklingBlePlugin.kt` (scan filters, service list, uuid mapping, write type). Verify by reading the diff against the Rust change (no Android build here).
- [x] 1.3 Same in the `scripts/web_ble_backend.gd` JS shim (filters, optionalServices, service lookup, characteristic uuid, write type). Verify the existing trainer tests still pass headless.

## 2. Controller decoding and slot

- [x] 2.1 Add `scripts/zwift_controller.gd` (`ZwiftController extends BleDevice`): handshake on connect, Click v2 start command, Click/Ride/Play decoding to edge-triggered actions, `pressed(action)` signal. Add tests in `tests/test_trainer.gd` for Click, Ride and Play decoding, held buttons counting once, and the handshake bytes. Verify the tests pass.
- [x] 2.2 In `scripts/trainer_service.gd`, add the "controller" slot (scan wants fc82/0001, remember, drop, disconnect, `control_pressed` signal). Add a test that a connected controller's Click notification emits `control_pressed("shift_up")` and that a non-controller is refused. Verify the tests pass.

## 3. Virtual gears

- [x] 3.1 In `scripts/trainer_service.gd`, add the gear table, `gear`, `shift()`, `virtual_shifting` setting (saved with grade difficulty), `gears_active()`, and send the gear ERG target in SIMULATION mode when active. Add tests for the ratio table, gear clamping, target rising with gear and grade, cadence-less fallback to grade, and the setting surviving a reload. Verify the tests pass.
- [x] 3.2 Add `HudFormat.gear_label(gear, count)` with a test. Verify it passes.

## 4. Screens

- [x] 4.1 `scenes/devices_screen.gd`: controller card and virtual shifting switch. Verify the devices screen opens headless without script errors (layout test).
- [x] 4.2 `scenes/ride_screen.gd`: gear row with − + on route rides when gears are active, Page Up/Down, and the controller action handler routing to workout intensity, mode card, simulated effort or gears. Verify the full test suite shows no new failures.
- [x] 4.3 Add French rows for the new strings to `assets/i18n/strings.csv` and tick the Controllers item in `TODO.md`. Verify the language test lists none of the new strings as missing.

## Workflow follow-up

- Archive the change and check the main specs gained `ride-controllers` and `virtual-shifting`.
