# Tasks

## 1. Remove the area name

- [x] 1.1 Delete `show_area`, `_area_card` and `_area_text` in `scenes/ride_screen.gd`, and `_update_area`, `_shown_area` and their call in `scenes/free_ride_world.gd`. Verify that `grep -rn show_area scenes scripts tests` finds nothing.
- [x] 1.2 Delete `HudFormat.AREA_NAMES` and `area_name` (`scripts/hud_format.gd`), `test_area_name` (`tests/test_layout.gd`), the area-name case in `tests/hud_fit_check.gd`, and the Fields/Forest/Vineyards/Mountains rows in `assets/i18n/strings.csv`. Run `godot --headless --import`, then the full suite (`timeout 500 godot --headless -s tests/run_tests.gd > log 2>&1`). Verify that grepping the log for `FAIL|failure` finds no failures, including `test_language.gd`.

## 2. Climb inside the route banner

- [x] 2.1 Move `_climb_profile` into `_banner_column` beside `_route_profile`, with the same size per mode (420×54, or 300×30 compact, set in `_fit`). Delete `_climb_card` and `_climb_text`, and keep the summit and sprint cards in the climb row. Verify in `tests/run_tests.gd` that the HUD builds for a climb demo with no climb card node.
- [x] 2.2 `show_climb` sets `_climbing`, writes the climb line to the banner text (unless `_prompt()` has a prompt), and shows the climb profile in place of the route profile. `update_route` skips the banner text while `_climbing`. Verify with a test that calls `show_climb({...})`, then `update_route(...)`, and checks the banner text is the climb line. Then `show_climb({})` brings back the route text and profile.
- [x] 2.3 Add a "riding on a climb" state to `tests/hud_fit_check.gd`: call `show_climb` on the climb demo at 593×356 and 1280×720, check the measures, and check no other card is visible between the top row and the bottom row. Verify that `godot --headless -s tests/hud_fit_check.gd` exits 0.

## 3. Top row: metrics alone and centred

- [x] 3.1 Remove the `_info` card. Move `_trainer_name` (name, kind or "Not connected") to a muted first row of the controls card, next to `_reconnect`. Move `_effort_keys` and the effort hint into `_effort_row`. Delete the info-card branches in `_fit` and `_update_buttons`. Verify with a test that `_top` holds only the metrics card between its two spacers, and that the status line reads "Not connected" with no trainer.
- [x] 3.2 Hide the Finish gap together with `_finish` in `_update_buttons`. Verify in the pre-ride HUD-fit state that Back's left edge equals the card's content left edge.
- [x] 3.3 Add to `tests/hud_fit_check.gd`, at 1280×720 with and without heart rate: the metrics card's centre is within 2 px of the window centre. Verify that the check exits 0.

## 4. Bottom-left action card in large windows

- [x] 4.1 In `_relayout(false)`, put `_controls_holder` into `_bottom_row` right after the lap card, aligned to the bottom (`SIZE_SHRINK_END`). Reparent the view buttons (Camera, Settings, "?") to the end of the Pause/Lap/Finish row after an expanding spacer. Keep `_relayout(true)` unchanged: floating controls, view buttons in `_compact_row`, "More" card. Verify that toggling between 1280×720 and 593×356 in `hud_fit_check.gd` passes both ways.
- [x] 4.2 In a workout, put Skip and +1 min on the same row as the intensity pair. Verify that the workout action card is at most 4 rows tall, and that `hud_fit_check.gd` passes for the workout at 1280×720 in the waiting, riding and with-heart-rate states.
- [x] 4.3 Check that auto-hide still covers the moved buttons: with the ride recording and no input for 5 s, the whole action card is hidden and the lap card and chart keep their places. With the ride paused, it stays. Verify with a `hud_fit_check.gd`-style frame test, or with the existing auto-hide test updated for the merged card.

## 5. Integration checks

- [x] 5.1 Run `just test` and verify that all three runners pass.
- [x] 5.2 Take screenshots of the HUD over the world (`world-screenshots`, `--hud=1`) for free ride, Chianti at a climb (about 3000 m) and the workout, plus HUD-alone captures at 1280×720 and 593×356 in English and French. Verify by looking at them: the metrics are centred, there is one card in the middle on the climb, the actions are bottom-left, there is no area name, and the rider is not covered by the banner.
- [ ] 5.3 Re-run `/impeccable critique` on `scenes/ride_screen.gd` and verify that the route-clutter and top-row issues are gone from its priority list.

## Workflow follow-up

- Archive the change once it is reviewed, which syncs the `ride-hud`, `route-climbs` and `route-areas` deltas into the main specs.
