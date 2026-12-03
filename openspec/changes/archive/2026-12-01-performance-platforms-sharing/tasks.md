# Tasks

Run tests with `godot --headless -s tests/run_tests.gd`. Every task that adds user text adds its French row to `assets/i18n/strings.csv` in the same task; verify with the language test (no new string listed as missing).

## 1. Graphics settings core

- [x] 1.1 Add `scripts/graphics.gd` (autoload `Graphics` in `project.godot`): `user://graphics.json` load/save (`preset`, `fps_counter`, `fullscreen`, `install_hint_shown`), the preset table from design D1, static `pick(features, adapter)` (D2), first-launch pick when `preset` is absent, and `set_preset()` applying `scaling_3d_scale` to the root viewport. Add `tests/test_graphics.gd`: pick returns low for `web`/`mobile`, medium for "Intel(R) UHD" and "llvmpipe", high for "NVIDIA GeForce"; settings survive a reload; a corrupt file falls back to a pick. Verify the tests pass.
- [x] 1.2 Frame measurement and dynamic resolution in `Graphics._process` (only while `in_ride` and `Recorder.state == RECORDING`): last-second FPS, 30 s average, ride-long average reset on ride start; static `next_scale()` and `should_offer()` (D3). Tests: `next_scale` steps down after 3 s under 45, never below half the preset scale, steps up after 10 s over 55, never above the preset scale; `should_offer` false on Low, false once offered, true at 38 fps on High. Verify the tests pass.
- [x] 1.3 Paused idling (D5): `Engine.max_fps = 10` while `in_ride` and not RECORDING, 0 otherwise, driven by `Recorder.state_changed`. Test: with `in_ride` set, pausing a started recorder sets `max_fps` 10 and resuming sets 0; outside a ride it stays 0. Verify the test passes.

## 2. World, HUD and settings screen use the presets

- [x] 2.1 `scenes/free_ride_world.gd`: set `Graphics.in_ride` in `_ready`/`_exit_tree`; take camera `far`, chunks ahead and the scenery multiplier from the current preset (`maxi(1, roundi(count × multiplier))`, grass tufts skipped on Low). Add a test in `tests/test_graphics.gd` that the per-chunk prop counts for Low are lower than High and High equals `Scenery.PROPS`. Verify tests pass, then run the desktop build on Low and High once and confirm the world is lighter on Low; note in this task whether `scaling_3d_scale` changes the picture in the web build.
  - Note: desktop (GL Compatibility, Intel HD 530) checked: Low builds 91 scenery instances vs 533 on High, far 1200 m, root `scaling_3d_scale` 0.6. The web build was not run here, so whether `scaling_3d_scale` changes the picture on the web is still unchecked; Low still lightens the scenery and view distance there.
- [x] 2.2 `scenes/profile_screen.gd`: "Graphics & display" card with Low/Medium/High chips (`UI.chip`), "Pick for this computer" button, FPS counter switch, and full screen switch (hidden on Android; re-reads the window mode on `size_changed`; desktop applies the stored value at launch from `Graphics._ready`) (D6). Verify the profile screen passes the layout check at 1280×720 and 800×480 (`tests/test_layout.gd`) and the full suite passes.
- [x] 2.3 `scenes/ride_screen.gd`: FPS label (D4) when the counter is on, and the low-FPS offer card with "Drop to <level>" (primary) and "Keep", at most once per ride (D3). Verify the ride screen layout test still passes and, in the desktop build with `Graphics` forced to report 30 fps, the offer appears once and "Drop to Medium" changes the preset.
- [x] 2.4 `scenes/main_menu.gd`: web install hint line with "×" (D6), counting launches up to 3. Test the decision as a static `Graphics.show_install_hint(is_web, standalone, shown)` (false off the web, when standalone, and at 3). Verify tests pass.

## 3. Keys

- [x] 3.1 Add `scripts/ride_keys.gd` (`RideKeys.KEYS` table and `action_for(event)`, D7). In `scenes/ride_screen.gd` replace `_unhandled_input` with `_input` routing harder/easier (gears → `Trainer.shift`, simulated trainer → `_effort(±10)`, else `_on_control("plus"/"minus")`), allowing key repeat. Remove `SimulatedTrainer._input` and move its test in `tests/test_trainer.gd` to the routing: Up and Page Up give the same result in an ERG ride with a mocked real trainer (+10 W), on the simulated trainer (+10 W effort), and both shift when gears are active. Verify tests pass and `ride-controllers` tests are unchanged.
- [x] 3.2 Key list card: "?" key and a "?" HUD button toggle a card listing `RideKeys.KEYS` (Esc and Close close it); on touch screens hide the "?" button and use the key-free hint "− +: your effort" (D8). Test that every `KEYS` entry has text and that each action has a HUD button (harder/easier map to visible − + buttons in free ride, ERG, workout and gear rows). Verify tests and the ride screen layout check pass.

## 4. Rewards

- [x] 4.1 Add `scripts/ride_rewards.gd` (`count`, `is_hard`, D11). Tests: 23.4 km → 4, 4.99 km → 0; `is_hard` true at 130 % FTP average over the last 10 samples, false at 105 %, ignores nulls. Verify tests pass.
- [x] 4.2 HUD note in `scenes/ride_screen.gd` on `Recorder.ticked`: "+1 cookie · %d this ride" for 4 s, held while hard. Report line in `scenes/ride_report.gd` under the numbers when the count is ≥ 1 ("1 cookie earned" / "%d cookies earned"). Verify by a test that drives a recorder past 10 km at 130 % FTP then at 60 % and checks the note waits, and the report layout check passes.

## 5. Ride card

- [x] 5.1 `scripts/activity_export.gd`: extract `deliver_bytes(bytes, name, mime, filter, parent, on_error)` from `deliver` and keep `deliver` calling it. Verify existing FIT/GPX export tests pass and `file_name(…, "png")` gives `ride-YYYY-MM-DD-HHMM.png` (new test).
- [x] 5.2 Add `scenes/ride_card.gd` (`RideCard`): `numbers(ride)` (absent values not offered), `toggle(selected, key)` (no 5th), `build(ride, keys, look)` for Dark, Light and Chart (D10). Add `tests/test_sharing.gd`: default selection is the report's 4 numbers, a 5th toggle is refused, a ride without heart rate does not offer it. Verify tests pass.
- [x] 5.3 Report "Share" (secondary) action opening the share card (preview, number chips, look chips, primary "Save image") that renders the 1080×1080 SubViewport to PNG and calls `deliver_bytes`. Verify the report and share card pass the layout check, and on the desktop build a saved PNG opens at 1080×1080 in each look.

## 6. Demo mode

- [x] 6.1 Add `scripts/demo.gd` (`Demo.active`, `start(tree, choice)` for free ride / Sweet Spot 3x12 / Alpe d'Huez, D9) and Home's "Try the demo" entry with the choice card (rows, "Start demo", "Cancel", "Nothing is saved."). Test that each choice sets the expected `WorkoutLibrary.selected` / `RouteLibrary.selected` and switches to the simulated trainer. Verify tests and the Home layout check pass.
- [x] 6.2 `scenes/ride_screen.gd`: in a demo, start at once with simulated effort 70 % FTP and finish at 900 s moving time with the demo note (average FPS and preset from `Graphics`). `scenes/ride_report.gd` mode `"demo"`: only "Done", which discards and goes Home; clear `Demo.active` there and in `FreeRideWorld._exit_tree`. Test: a demo report has no Save button and Done leaves `RideHistory.list()` unchanged. Verify the full suite passes and a demo run in the desktop build ends on its own (shorten the limit temporarily to check).

## 7. Wrap-up

- [x] 7.1 Tick the six "Performance and platforms" items and the reward loop item in `TODO.md`. Verify the full suite passes with no script errors and `openspec validate performance-platforms-sharing --strict` passes.

## Workflow follow-up

- Archive the change and check the main specs gained `graphics-and-display`, `ride-keys`, `demo-mode`, `ride-card`, `ride-rewards`, and that `trainer-connection` "Simulated trainer" was updated.
