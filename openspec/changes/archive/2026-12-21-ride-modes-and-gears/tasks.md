# Tasks

## 1. Trainer control: two modes, gears on by default

- [x] 1.1 In `scripts/trainer_service.gd`, reduce `Mode` to `ERG` and `SIMULATION`, and remove `level`, `set_level` and the level branches of `_apply_mode` and `_send`. Remove `set_level` from `simulated_trainer.gd` and `ble_device.gd`, along with the FTMS level command if nothing else sends it. Verify `grep -rn "Mode.LEVEL\|set_level" scripts scenes` finds nothing and the suite compiles.
- [x] 1.2 Make `gears_active()` true when `virtual_shifting` is on and the trainer is controllable, connected and in `SIMULATION`. Default `virtual_shifting` to true, load and save it under a new `gears` key, and ignore the old `virtual_shifting` key. Add `gears_off_reason()` ("" when in use, else no controllable trainer / ERG on / switch off). Verify in `tests/test_trainer.gd`: a fresh service in `SIMULATION` with cadence sends gear watts, a settings file holding only `virtual_shifting: false` still loads gears on, turning the switch off sends the scaled grade, a power-only source never has gears active, `ERG` sends the target, and each off reason.
- [x] 1.3 Add `bike_kg := 9.0` to `TrainerService` and use `weight_kg + bike_kg` in `_process`. Verify with a test that a 60 kg and a 90 kg rider at the same gear and cadence on 6 % get different gear watts (the higher for 90 kg).
- [x] 1.4 Update the trainer-control tests that used level mode or the virtual shifting setting, and run `timeout 500 godot --headless -s tests/run_tests.gd > log 2>&1`. Verify `grep -E "FAIL|failure" log` is empty.

## 2. Bike weight from the chosen bike

- [x] 2.1 Add `BikeCatalog.weight(id)`: 9.0 for the generic bike, else `weight_kg` from the record when it is a number in 3–30, else 9.0. Verify with cases in `tests/test_bikes.gd`: generic, a valid weight, a missing weight and an out-of-range weight.
- [x] 2.2 In `scenes/free_ride_world.gd`, where the look is loaded (`RiderLook.load_look()`), set `Trainer.bike_kg` from `BikeCatalog.weight(look.bike)`. Verify a scripted check (per the demo-mode rule: `Demo.active = false`, test paths) shows `Trainer.rider_mass_kg` equal to profile weight + 9 on the generic bike.
- [x] 2.3 Remove `bike_kg` from `RiderProfile.DEFAULTS`, `RANGES` and `LABELS`, and remove the bike weight field from `scenes/profile_screen.gd` (pair rider weight with the next field so the grid stays even). Update `tests/test_profile.gd`: defaults without `bike_kg`, and a stored profile holding `bike_kg: 12` loads its other values. Verify the suite passes.
- [x] 2.4 In `scenes/my_rider.gd`, show each bike's weight beside its name (kg or lb from the profile) only when the offered bikes' weights differ. Verify with `menu-screenshots` that My rider with only the generic bike shows no weight.
- [x] 2.5 Remove the now-unused "Bike weight" row from `assets/i18n/strings.csv`, add French rows for any new weight text, run `godot --headless --import`, and verify `test_language.gd` passes.

## 3. Workouts: ERG switch, free ride blocks, sprints on gears

- [x] 3.1 In `scripts/workout_import.gd`, import `.zwo` FreeRide as `{duration, from: 50, to: 50, free: true}`. Keep `free` when `WorkoutLibrary` saves and loads imports (`save_import`, the import loader around line 124). Verify in `tests/test_workout_import.gd` that a FreeRide of 600 s gives a free 600 s block, and in `tests/test_workouts.gd` that TSS/IF still count it at 50 % and the flag survives save and reload.
- [x] 3.2 In `scripts/workout_player.gd`, add `erg := true` (on for every new player) with a setter, and make `is_on_feel` true for `free` blocks as well as the short sprint rule. In `_apply`, send ERG with the target only when `erg` is on and the block is not on feel, else set `SIMULATION` once. Remove the `LEVEL` path. Verify with workout player tests: ERG off gives `SIMULATION` with gears active, a free block and a 15 s 200 % block give `SIMULATION`, the next target block restores ERG, and an offset of -10 % gives 180 W when ERG returns on a 200 W block.
- [x] 3.3 In `scenes/ride_screen.gd`, move the ERG `CheckButton` from the free ride branch to workouts: shown in workouts only, starting on, toggling `_player`'s setter. Keep the target on the power tile while ERG is off, and show "On feel" on free blocks. Verify with `tests/ui_check.gd`: a free ride has no ERG switch, a workout has one, and turning it off shows "Gear 12/24".
- [x] 3.4 Add a workout with ERG off (gear card beside Skip and +1 min) to `tests/hud_fit_check.gd`, fix any compact-layout overflow, and verify the check passes at 593×356.

## 4. Simulated trainer: effort is cadence

- [x] 4.1 In `scripts/simulated_trainer.gd`, make `effort` the cadence (0–150 rpm): `cadence = effort`, and `power = _erg` while pedalling, else 0. Update the file's doc comment. Verify with tests: at 90 rpm in gear 12 on the flat, power equals `gear_watts(12, 90, mass, 0)`; shifting to 13 raises it; in ERG at 200 W and 70 rpm, power is 200 W.
- [x] 4.2 Change the effort steps to 5 rpm in `RideKeys.apply` and `ride_screen.gd` (`_effort`, the "Your effort" pair and its unit), keeping the order gear, then simulated effort, then workout intensity in `RideKeys.target`. Verify the ride-keys tests: Up shifts with gears active, Page Up in an ERG workout on the simulated trainer adds 5 rpm, and Page Down in an ERG workout on a real trainer lowers intensity by 5 %.
- [x] 4.3 In `scripts/demo.gd`, start the simulated rider at 85 rpm in the gear whose flat `gear_watts` at 85 rpm is closest to 70 % of FTP. Verify with a scripted demo check (test paths, `Demo.active` handled as in `scripts/bench.gd`) that power on the flat is within 10 % of 70 % FTP.
- [x] 4.4 Update the effort strings ("Simulated: the Up/Down keys or − + set your effort" in `devices_screen.gd`, the effort unit) with French rows in `strings.csv`, run `godot --headless --import`, and verify `test_language.gd` passes.

## 5. Devices screen and texts

- [x] 5.1 In `scenes/devices_screen.gd`, show the Virtual shifting switch only while a controllable trainer is connected, on by default. Change the Zwift Cog note in `data/trainers.json` (three entries) to "Bluetooth FTMS. Virtual shifting is on by default for the Zwift Cog.", with matching French rows. Verify `test_language.gd`, `test_trainer_list.gd` and `ui_check.gd` pass, and that `menu-screenshots` of Devices shows the switch on with the simulated trainer and no switch with none.
- [x] 5.2 Update README's Workouts and Devices bullets: ERG in workouts with an on/off switch, and virtual gears on free rides, real roads and workouts with ERG off, on by default (Devices switch to turn off), and F3 for the debug view. Verify the README renders.

## 6. Home indicator and debug view

- [x] 6.1 In `scenes/main_menu.gd` `_device_row`, add a cassette icon before the › when `Trainer.virtual_shifting` is on and the trainer is controllable and connected, in small windows too. Verify with `menu-screenshots` of the home screen with the simulated trainer (pill shows it) and with none (it doesn't), at 800×480 and in French.
- [x] 6.2 In `scenes/ride_screen.gd`, build the debug card in every build (drop the `OS.is_debug_build()` gate), hidden at start, toggled by F3 in `_input`, updated in `_on_tick` only while visible. Show the virtual shifting state with `gears_off_reason()`, the gear and its watts target while gears are in use, and the existing `HudFormat.trainer_command` line. Add F3 to the Keys card. Verify in `tests/ui_check.gd`: hidden at start, F3 shows it, F3 again hides it, and its text says virtual shifting is on with the simulated trainer on a free ride.
- [x] 6.3 Add French rows to `assets/i18n/strings.csv` for the pill text, the debug view labels and the Keys card line, run `godot --headless --import`, and verify `test_language.gd` passes and `tests/hud_fit_check.gd` passes with the debug view shown at 593×356.

## 7. Integration

- [x] 7.1 Run `just test` and verify all three runners pass (`tests/run_tests.gd`, `tests/hud_fit_check.gd`, `tests/ui_check.gd`).
- [x] 7.2 Ride each mode once on the simulated trainer with `world-screenshots`/the run skill: a free ride (gear card, no ERG switch), a real road (gear card), and a workout (ERG on: intensity; ERG off: gear card; a sprint block: "On feel" with gears). Verify each with a screenshot.
- [x] 7.3 Run `openspec validate ride-modes-and-gears --strict` and verify it passes.

## Workflow follow-up

- Test the gear feel on a real FTMS trainer and a Zwift Click before release.
- Archive the change once reviewed.
