# Design

## Context

See proposal.md for the why. Today `BleDevice` (`scripts/ble_device.gd`) requests FTMS control once, marks `_control = "refused"` on failure and then drops every command. `BleProtocol.parse_control_response` returns only `{op, success}`. `TrainerService._apply_mode` sends `BleProtocol.trainer_grade(road, difficulty)` clamped to the constant `MAX_TRAINER_GRADE` 20. Scans always filter on services in all three backends (btleplug `ScanFilter` + the `wanted` list in `native/ble/src/lib.rs`, Android `ScanFilter`s in `CycklingBlePlugin.kt`, Web Bluetooth `filters` in the `web_ble_backend.gd` shim). The devices screen (`scenes/devices_screen.gd`) shows a wake hint above the cards and a "Found nearby" card only once something is found. All backends already subscribe to any characteristic by its short id, so the FTMS Fitness Machine Status characteristic (0x2ADA) needs no native change.

## Goals / Non-Goals

**Goals:** the five TODO items with the smallest change in the existing layers (protocol → device → service → screen).

**Non-Goals:** per-trainer settings profiles, ANT+, trainers that refuse a second Bluetooth connection outright (they never show up while another app is connected; nothing to do), the "Calm reconnection" TODO item, measuring or storing spin-down results, crowd-sourced trainer reports.

## Decisions

1. **FTMS protocol additions in `BleProtocol`.** `OP_SPIN_DOWN := 0x13`, `spin_down()` returns `[0x13, 0x01]` (start). `parse_control_response` also returns `result` (byte 2) and `params` (bytes 3..); the spin-down reply's params are target speed low/high as uint16 in 0.01 km/h. New `FITNESS_MACHINE_STATUS := "2ada"` and `parse_machine_status(bytes) -> {op, value}`: op 0x14 Spin Down Status (value 1 requested, 2 success, 3 error, 4 stop pedalling), op 0xFF Control Permission Lost. Pure functions, unit-tested with byte arrays.

2. **Held state lives in `BleDevice`.** `_control` gains `"held"` replacing `"refused"`. On a failed Request Control reply or a 0xFF status, set `held`, emit `state_changed` and a `message`, and store the time; `BleDevice` has no `_process`, so `TrainerService._process` calls `trainer.tick(now)` which re-sends Request Control when 10 s passed. While held, `_command` keeps the latest bytes in `_pending` (already the behaviour for "requested"). On grant after held: start, flush `_pending`, emit "ERG is back". `controllable` stays true so the card and HUD keep their modes. Alternative (one-shot retry button) rejected: the TODO says ERG comes back on its own.

3. **Spin-down in `BleDevice.calibrate()`** writes `spin_down()` and sets `calibration` text through a `calibration_changed(text)` signal; the devices screen shows the text under Calibrate. Reply result 0x02 (not supported) → "This trainer can't be calibrated from the app. Use its maker's app."; other failure → "Calibration failed. Try again."; status 0x14 values map to the spin-down prompts. After success or error, `TrainerService` forces `_apply_mode(true)` so the mode resumes. The 0x2ADA subscription is added next to the control point subscription for every FTMS trainer.

4. **Grade settings in `TrainerService`.** `trainer_mass_kg := 0.0` (0 = unset), `max_grade := 20.0`, saved with the other keys in `settings.json` and clamped on load (40–150, 5–20). `BleProtocol.trainer_grade(road, difficulty, max_grade := MAX_TRAINER_GRADE, mass_ratio := 1.0)` keeps its current callers and tests working. Trainer mass is interpreted as the rider weight the trainer assumes, because FTMS simulation sends no mass, so a 90 kg rider on a trainer assuming 75 kg climbs too easily.

5. **Show all devices = `scan(kind, all := false)`** on `BleBackend` and every backend; only the trainer scan passes `all`. Rust: `scan(kind, all)` starts with an empty `ScanFilter` and a separate `scan_all` flag (an empty `wanted` currently means "not scanning"), reporting only peripherals with a local name. Kotlin: no filters when `all`, and skip results with no name. Web: `{acceptAllDevices: true, optionalServices}`. The existing `WANTED` check in `TrainerService._on_connected` still refuses non-trainers.

6. **Wake hint inside the scan list.** `TrainerService.scanning` is set in `scan()` when `not backend.picks_device`, cleared in `connect_found` and `disconnect_kind`. The screen shows the "Found nearby" card whenever `scanning` is true, with the hint line first. The existing pre-scan hint stays (the main spec already requires it), so web users, whose browser shows its own chooser, still get a hint.

7. **Supported trainers screen.** `data/trainers.json`: `[{brand, model, status, note}]`, status in `tested`, `should_work`, `power_only`, `not_supported`. Loading and filtering are a static `TrainerList.filter(models, search, status) -> Array` plus `TrainerList.counts(models, search) -> Dictionary` in `scripts/trainer_list.gd`, so tests need no scene. `scenes/supported_trainers.{tscn,gd}` builds the UI with the existing `UI.screen`, `LineEdit` search (as in `workouts_screen.gd`), `UI.chip` with "Tested (n)" labels, `UI.section` per brand, and a flat `Button` per model that toggles a `MutedLabel` note. Back goes to `devices_screen`. Notes and status labels get French rows; `tests/test_language.gd` adds the notes to its checked strings.

## Risks / Trade-offs

- [Seed list accuracy] → Ship only well-known models with conservative statuses: FTMS trainers as "Should work", Cycling-Power-only devices as "Power only", ANT+-only trainers as "Not supported"; "Tested" only for models the maintainer confirms during apply (task 6.1). Wrong claims are cheaper to fix in JSON than in code.
- [Show-all floods the list on busy streets] → named devices only; the switch is off by default.
- [Retrying control every 10 s annoys the other app] → FTMS servers answer Request Control with a refusal without disturbing the holder; 10 s keeps traffic tiny.
- [Spin-down during a ride] → Calibrate lives on the devices screen only, never in the ride HUD.
- [Trainer mass interpretation may differ from the source guide] → It defaults to unset, so the feature is inert unless the rider sets it.
- [Rust/Kotlin changes can't be built in the headless test run] → verify with `cargo check` and by diff review, as in the zwift-cog change.

## Assumptions

- "Trainer mass" means the rider weight the trainer assumes; unset by default.
- Max grade range 5–20 %, default 20 % (today's fixed cap); the -10 % floor stays fixed.
- Trainer settings are global, not per trainer model.
- The supported trainers list is static data shipped with the app; no updates over the network (the app is offline).
- Chip counts follow the search text, not the selected chip.
- Retry interval 10 s.
- Spin-down prompt copy: "Speed up to %d–%d km/h", "Stop pedalling", "Calibration done", "Calibration failed. Try again.".
