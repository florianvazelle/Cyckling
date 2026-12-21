# Proposal

## Why

The player already rides a workout's free ride block on the road and the gears, but only Zwift imports can contain one. The library templates can't declare it, and the HUD, graph and block list show it as an ordinary easy block ("recovery · on feel", "Next: 10:00 easy at 100 W"), which tells the rider to hold a target that doesn't exist.

## What Changes

- Library templates in `data/workouts.json` can declare a free ride block: `{"duration": …, "free": true}`, with a fixed duration (a number or a parameter expression), like every other block. There are no open-ended blocks, so total time and TSS stay known.
- A free ride block counts as 50 % FTP for duration, IF and TSS, as imported ones already do. It is left out of the peak target.
- A new bundled workout uses it: "Free Ride + Sweet Spot" (warm-up, a free ride of adjustable length, sweet spot intervals, cool-down).
- The HUD names a free ride block for what it is:
  - the banner reads "… · free ride · 9:58 left", with no target and no "on feel";
  - the next line reads "Next: 10:00 free ride";
  - no status chip shows ("On feel" stays for short sprints);
  - the ERG switch shows off and is locked for the block, then shows the rider's choice again.
- The workout graph (library, mini charts, ride chart) draws a free ride block as a wave around 50 % in its own neutral colour, not as a flat bar in the recovery grey. The block list reads "10:00 free ride", with a dot of the same colour.
- Imported Zwift `FreeRide` blocks get the same display, with no change to how they are parsed or stored.
- Non-goal: the grade readout stays off in workouts, free ride blocks included (hud-grade-readout).
- Non-goal: the workout HUD's bottom chart is cut off at 1280×720 whenever the gear card shows. This was already true with ERG off and is left to a separate change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `workout-library`: templates may contain free ride blocks, which count as 50 % in the metrics and read "free ride" in the block list. A bundled workout uses one.
- `workout-player`: the free ride block requirement also covers how the HUD and the graph present the block.

## Impact

- `data/workouts.json`: a new template. `assets/i18n/strings.csv`: its name, its parameter labels and the new strings, each with a French row.
- `scripts/workout_library.gd` (`_expand_blocks`, `metrics`), `scripts/hud_format.gd` (`workout_banner`, `block_text`), `scenes/workout_graph.gd`, `scenes/workouts_screen.gd` (block dots, peak), `scenes/ride_screen.gd` (status chip).
- Tests: `tests/test_workouts.gd`.
- The "Trainer Ride HUD" design canvas: the workout ride mockup during a free ride block.
