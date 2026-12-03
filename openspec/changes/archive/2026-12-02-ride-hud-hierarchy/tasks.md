# Tasks

Run tests with `godot --headless -s tests/run_tests.gd`. Capture the HUD for visual checks in the free, workout and climb demos (Demo.prepare + `free_ride.tscn`) at a wide window (≥ 1280×720), a short-wide window (about 1900×513) and 800×480.

## 1. Theme: readable numbers

- [x] 1.1 Add the `HudLineLabel` variation (20 px, text colour) to `UI.theme()` in `scenes/ui.gd`. Verify: tests pass, and a label using it renders at 20 px in the text colour.
- [x] 1.2 Put the unit on the value's baseline in `UI.metric`, using a bottom offset from the descent difference of the two fonts. Expose a way to recompute it when the value's variation changes. Verify: a capture at focal size shows the bottom of "W" level with the bottom of the digits, and the same holds at metric size on the history and report screens that use `UI.metric`.

## 2. Metrics card

- [x] 2.1 In `scenes/ride_screen.gd` `_fit()`, use `FocalLabel` for power when the width is ≥ `UI.COMPACT_WIDTH`, whatever the height, and recompute the unit offset. Keep `UI.is_compact` for the info card and chart height. Verify: in the 1407×380 logical capture (a 1900×513 window) power is visibly the largest number, and under 900 px wide it uses metric size. Fitting a real 800×480 window is left to the follow-up change `ride-hud-small-windows`: the HUD overflowed it before this change too.
- [x] 2.2 Show elapsed time and distance with `HudLineLabel` instead of `MutedLabel`. Verify: a capture shows "0:00:05 · 0.02 km" at 20 px in the text colour.
- [x] 2.3 Add the "/ 180 W" target label in the power row: shown during a workout block with a watt target, hidden on feel and in free rides. Verify: workout demo capture shows it, the free ride capture does not, and on-feel hides it (a check in `tests/test_layout.gd` on the visibility rule, or a capture on the on-feel block).
- [x] 2.4 Hide the heart rate tile until the first non-null `hr` value of the ride, then keep it shown. Verify: the demo capture (no HR) has no heart rate tile, and setting the simulated trainer's HR shows it.

## 3. One harder/easier rule

- [x] 3.1 Add `RideKeys.target(service, in_workout) -> String` with the order gear → effort → intensity → erg/level, and make `RideKeys.apply` and `ride_screen._on_control` both dispatch on it. Verify: new cases in `tests/test_trainer.gd`: a controller + on the simulated trainer during a workout raises effort by 10 W, and with gears active it shifts. The existing `RideKeys.apply` tests still pass.
- [x] 3.2 Add `HudFormat.adjust_label(kind, ...)` returning "Gear 12/24", "Intensity +5 %", "ERG 180 W" or "Level 30 %". Verify: a test in `tests/test_layout.gd` for each kind.
- [x] 3.3 In `_build_controls`, replace the intensity row, the ERG −/+ row with its target line, and the gear row with one trainer-side −/+ pair. Its label is updated in `_process` from `adjust_label` on the trainer-side kind. Keep the ERG/level switch outside workouts and routes. Rename the simulated pair's label to "Your effort". Verify: free, workout and controllable-trainer captures each show at most one trainer-side pair, with the right label, and + changes the value shown.
- [x] 3.4 Add French rows for the new strings ("Your effort", "Intensity %+d %%", "ERG %d W", "Level %d %%") in `assets/i18n/strings.csv`. Verify: `tests/test_language.gd` passes and a French capture shows the translated labels.

## 4. Keys

- [x] 4.1 Add Space (pause/resume) and L (lap) entries to `RideKeys.KEYS` with plain-words text, handled in `ride_screen._input`. They do nothing while idle. Verify: new `tests/test_trainer.gd` (or `test_recording.gd`) cases for Space pausing and resuming and L adding a lap only while recording. The "?" card lists Up / Page Up, Down / Page Down, Space, L, V and "?".
- [x] 4.2 Add the French rows for the two key texts. Verify: `tests/test_language.gd` passes.

## 5. Finish hold

- [x] 5.1 Move Finish to the end of the controls row after a 24 px spacer. Replace its `pressed` handler with a hold:
  - `button_down` starts a 1 s timer and a fill tween on a child `ColorRect` (accent at 35 %).
  - `button_up` cancels both and calls `flash("Hold to finish")`.

  `finish_ride(note)` stays the path for workout completion, the ramp test and the demo. Verify: in a run, a quick tap keeps recording and shows "Hold to finish", a 1 s hold opens the report, and the demo still ends by itself after 5 s.
- [x] 5.2 Add the French row for "Hold to finish". Verify: `tests/test_language.gd` passes.

## 6. Controls hide while riding

- [x] 6.1 Group Camera and "?" into a bottom-row container. Add the auto-hide in `ride_screen.gd`:
  - A 4 s countdown, reset by mouse motion, touch, mouse button, any ride key, and `_on_control`.
  - Fade `modulate.a` over 0.2 s, then `visible = false`.
  - Runs only while recording with no overlay card open.
  - `_update_buttons` shows the controls when idle or paused.

  Verify: a capture 6 s into the demo with no input shows no controls card, Camera or "?", and the metrics, banner, lap card and chart are still shown.
- [x] 6.2 Swallow the reveal tap or click only when the controls were hidden. A controller press both reveals and takes effect. Verify: in a run, with controls hidden, a click where Lap would be reveals the controls without adding a lap. A controller + reveals and changes the pair's value.
- [x] 6.3 Run `LayoutCheck` on the HUD with the controls shown at 1280×720 and at the narrow and short-wide sizes. Verify: no overlaps, nothing under 44 px, nothing outside the window at 1152×1261, 800×480 and 1407×380 logical. At a real 800×480 window (593×356 logical) Camera and "?" fall outside the window exactly as they did before this change. That is left to `ride-hud-small-windows`.

## 7. Banner shows now first

- [x] 7.1 Change `HudFormat.workout_banner` to return `{now, next}`:
  - `now`: "Sweet Spot · tempo 1 of 2 · 9:58 left · target 180 W", or "on feel" in place of the target.
  - `next`: "Next: 4:00 recovery at 138 W", or "Last block".

  Update the callers in `ride_screen.gd`, `tests/test_layout.gd::test_banner_text` and `tests/test_language.gd`. Verify: the updated `test_banner_text` checks both lines, the on-feel last block and the offset on the next target, and all tests pass.
- [x] 7.2 Add the second, muted line to the banner card, hidden when empty. Verify: the workout capture shows the current block on line 1 and "Next: …" smaller on line 2.
- [x] 7.3 In `free_ride_world._update_route_panel`, drop "left" from the route text and pass the grade separately (`update_route(text, distance, grade)`). Show it as a `MetricLabel` "7.5 %" to the left of the profile. Verify: climb demo capture shows the grade as a large number, and the banner text no longer repeats the distance left the lap card shows. Update the French row for the changed route string.

## 8. Integration check

- [x] 8.1 Re-capture all three demos at the window sizes above. Verify: every scenario in `specs/ride-hud`, `specs/ride-keys` and `specs/app-theme` is visible in the captures or covered by a passing test or the scripted HUD run, and `godot --headless -s tests/run_tests.gd` reports 0 failures.

## Workflow follow-up

- Re-run `/impeccable critique HUD` and compare with the first score (25/40).
- Make the HUD fit a real 800×480 window in the change `ride-hud-small-windows`.

- Archive the change once reviewed, and check that the merged `ride-hud`, `ride-keys` and `app-theme` specs read correctly.
