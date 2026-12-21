# Tasks

## 1. Climbed amount on the route

- [x] 1.1 In `scripts/route.gd`, fill a cumulative `ascent_to` array (first entry 0) in both loops that sum `ascent` (`from_points` and `generated`), and add `climbed_at(d) -> float` reading it at `index_at(d)`. Give `generated` a 200 m elevation base (`GENERATED_BASE`). Verify: task 1.2.
- [x] 1.2 In `tests/test_routes.gd`, extend `test_steady_climb`: `climbed_at(0) == 0`, about 50 m halfway up the 100 m climb, `climbed_at(distance)` equals `ascent`, and it never decreases along the route; in `test_generated_road`, the lowest elevation is above 0 and `climbed_at(distance)` equals `ascent`. Verify: `timeout 500 godot --headless -s tests/run_tests.gd > log 2>&1`, then no `FAIL|failure` in the log.

## 2. Grade readout

- [x] 2.1 Add `assets/ui/icons/triangle.svg`: a filled up-pointing triangle, 24×24, white like the other icons; run `godot --headless --import`. Verify: the `.import` file exists and the icon loads in 2.3.
- [x] 2.2 In `scripts/hud_format.gd` (pure helpers the tests can compile, per the UI rules), add `static func grade_text_colour(grade)`: under −1 % zone blue, under 3/6/9 % the `grade_colour` green, yellow and orange, from 9 % the theme's error red `#EF5B4C`. Add `static func grade_mode(grade)` (`"up"`/`"down"`/`"flat"` from `snappedf(grade, 0.1)`). Test both in `tests/test_routes.gd`: colours for −6, −0.1, 4, 8.9 and 12 %, each colour's contrast against the HUD panel colour at least 4.5:1, and modes for 8.9, 0.04, -0.04, -0.1 and -6 (up, flat, flat, down, down). Verify: suite passes.
- [x] 2.3 Add `scenes/grade_readout.gd` (`class_name GradeReadout`, then `godot --headless --import`), a left-aligned `VBoxContainer`:
  - first row: the arrow (`TextureRect` of `triangle.svg`, `flip_v` for down, hidden when flat) and the number;
  - second row: the altitude, "·", `mountain.svg` and the climbed metres.
  It has `show_grade(grade, ele, climbed)` (not `show`, which every Control already has), which uses `HudFormat.grade_mode` and `HudFormat.grade_text_colour` and sets the absolute grade to 0.1 and `roundi` metres. It also has `set_compact(compact)`: in small windows the number uses `HudLineLabel` and the arrow 14 px, like the metric cells. The altitude line uses a new `SmallLabel` theme variation (MutedLabel's size and weight in the text colour). Verify: task 2.6 builds it on the ride screen without errors.
- [x] 2.4 In `scenes/ride_screen.gd`, remove the banner's `_grade` label (the profile keeps the row), and add one `GradeReadout` at the bottom of the lap column with 6 px above it, only when `_workout` is empty (free and route rides). Add `update_grade(grade, ele, climbed)` that calls its `show_grade`; `update_route` becomes `update_route(text, distance)`. Verify: a Chianti ride shows a red ▲ on its steep ramps, a blue ▼ on descents and no arrow on the flat, laid out in the lap card like the canvas `UiLapCard` and the board "Grade readout: 3 modes and colours", and the climbed value never drops.
- [x] 2.5 In `scenes/free_ride_world.gd`, call `_hud.update_grade(route.grade_at(distance), route.ele_at(distance), route.climbed_at(distance))` every frame, before the `generated` early return (the HUD builds no readout in workouts, so it ignores the call there), and `update_route(tr("%s · %s done") % [...], distance)`. In `assets/i18n/strings.csv`, replace the `%s · %s done · %d m` row with `%s · %s done,%s · %s parcourus`. Verify: the banner reads "Chianti · 3.20 km done" in English and "… parcourus" in French.
- [x] 2.6 Update `tests/hud_fit_check.gd` to the new `update_route` and `update_grade`, and assert the readout (with its altitude line) lies inside the lap card, and the lap card inside the window without overlapping the chart or the controls, at 1280×720, 800×480 and 593×356. Assert the banner has no grade label, a workout ride has no readout, and a free ride without a route has one. Verify: `just test` passes; the first run overflowed by 7 px on a route at 593×356, fixed by the compact number size in 2.3 rather than by hiding the altitude line, which the spec keeps.
- [x] 2.7 Take `world-screenshots` captures of a route ride on a climb, on a descent and on the flat, in `en` and `fr`. Verify: the readout matches the canvas mockup and the reference pictures (arrow, colour, "159 m · ⛰ 5 m" line).

## 3. Design canvas

- [x] 3.1 Mockup already on the "Trainer Ride HUD" canvas (version 1797876408-7cbf):
  - a shared `UiGrade` component (all three modes, left-aligned, colour and arrow worked out from `grade`), imported by `UiLapCard` under the distance left (card 122 → 172 px, moved up 50 px on the ride screens);
  - the banner in `UiHudMetrics` without a grade;
  - a Components board "Grade readout: 3 modes and colours";
  - one mode per ride screen: `Main` flat, `InRide` uphill, `RidePaused` downhill, `RideWorkout` a gentle climb.
  Done: the generator diff is applied to `.claude/skills/design-canvas-sync/scripts/gen.py` (patch file removed); the workout mockup has no readout (canvas version 1797876991-7028). `canvas.json` (new boards, lap card height, notes) lives only on the canvas. Verify: running `gen.py` gives the same `UiGrade`, `UiGradeModes`, `UiLapCard`, `UiHudMetrics`, `InRide`, `Main`, `RidePaused` and `RideWorkout` files as the live canvas.
- [x] 3.2 After implementation: retake `ride_climb` and `ride_flat` with the design-canvas-sync probe, upload them, update `SHOTS` and republish the screenshot artboards. Verify: the Screenshots page shows the new readout.
