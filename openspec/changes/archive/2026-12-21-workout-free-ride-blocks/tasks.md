# Tasks

## 1. Free ride blocks in templates

- [x] 1.1 In `scripts/workout_library.gd` `_expand_blocks`, expand a block with `"free": true` to `{duration, from: 50.0, to: 50.0, free: true}`, its duration evaluated like any other. In `tests/test_workouts.gd`, add a test: a template with `{"duration": "free_min * 60", "free": true}` expands to that shape, and `metrics` counts it as 50 %.
- [x] 1.2 Add the `free-ride-sweet-spot` template ("Free Ride + Sweet Spot", goal Sweet Spot, parameters `free_min`, `sets` and `pct` as in design.md, decision 6) to `data/workouts.json`. Add French rows for its name and parameter labels to `assets/i18n/strings.csv`. Verify: `test_all_templates_expand` passes, and a new test checks that setting `free_min` to 30 gives a 1800 s free block after the warm-up.

## 2. Text

- [x] 2.1 In `scripts/hud_format.gd`:
  - `block_text` returns "%d:%02d free ride" for a free block;
  - `workout_banner` uses "free ride" as the block word, with no "· target"/"on feel" tail, and its "%d of %d" count matches on `free` too;
  - the next line reads "Next: %s free ride" when the next block is free.
  Add the French rows ("sortie libre", "Suivant : %s sortie libre", …) and run `godot --headless --import`. Tests:
  - the spec scenarios: "free ride · 9:58 left" with no watts, "Next: 10:00 free ride", "20:00 free ride" in the block list;
  - a 15 s sprint still reads "on feel".
- [x] 2.2 In `scenes/ride_screen.gd`, show no status chip in a free block ("On feel" stays for short sprints). Lock the ERG switch for the block: disabled and shown off, then back to `_player.erg` (design.md, decision 5). Test the same rule through a pure helper, or check it in the ride capture of 4.3.

## 3. Colour

- [x] 3.1 In `scenes/workout_graph.gd`, add `FREE_COLOUR` and `static func block_colour(block)`, and draw each bar with it. The ride HUD's block progress bar uses it too. In `scenes/workouts_screen.gd`, colour the block list dots with `block_colour`, and leave free blocks out of the peak target ("–" when every block is free). Test that `block_colour` of a free block is not equal to any colour in `ZONES`.

- [x] 3.2 Draw a free block as a wave in `WorkoutGraph._draw` (design.md, decision 7).

## 4. Verification

- [x] 4.1 Run `just test` (run_tests, hud_fit_check, ui_check, world_load_check) and confirm 0 failures.
- [x] 4.2 Use `menu-screenshots` to capture the workouts screen with "Free Ride + Sweet Spot" selected, at 1280×720 and 800×480, in English and French. Check the chart, the block list and that nothing overflows.
- [x] 4.3 Capture a workout ride inside the free ride block (design-canvas-sync probe `PROBE=ride_workout_free`), in English and French. Check the banner, that there is no chip, that the ERG switch is locked and off, and the wave on the chart.
- [x] 4.4 Design canvas "Trainer Ride HUD": add a free ride block variant of the workout ride mockup (banner, chip, chart) through `.claude/skills/design-canvas-sync/scripts/gen.py`. Check that the live boards have no hand edits, then update the canvas.

## Workflow follow-up

- Archive the change after review (`/openspec-archive-change workout-free-ride-blocks`).
