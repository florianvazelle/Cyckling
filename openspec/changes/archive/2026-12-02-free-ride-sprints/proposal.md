# Proposal

## Why

A long free ride on a route has climbs to aim for but nothing on the flat. Intermediate sprints, like the ones in a road race, give the rider a short, hard target every few kilometres: a line to reach, a rival to beat and a time to improve. They are placed at random so each ride of a route is a bit different, and the rider can ignore any of them.

## What Changes

- **Random sprints on routes**: when a free ride on a route starts, a few sprints of 200, 300 or 500 m are placed at random along it, away from climbs, the start and the finish. A ride continued after a crash keeps the same sprints.
- **Sprint announce and sprint card**: from 500 m before a sprint the HUD says it is coming; during it a sprint card shows the metres to the line, the sprint time and the gap to the rival.
- **Rival**: at the sprint start a rival appears level with the rider, at the rider's speed, and rides the sprint at 150 % of the rider's FTP with the same road physics. It is drawn in the world as a see-through rider.
- **Result card at the line**: sprint time, average and peak power, who won and by how much, and the rider's best time for that sprint length, with "new best!" when it is beaten. Bests are kept on the device per length.
- **Always on, never required**: sprints appear on every route ride; a rider who doesn't sprint just gets a slow result and loses to the rival. Nothing changes in recording or the trainer.
- Out of scope: sprints on the indoor generated road and in workouts, an on/off setting, sprint results in the ride report or the export, sounds, points or a classification.

## Capabilities

### New Capabilities
- `route-sprints`: placing sprints on a route ride, the sprint card, the rival, the result card and the best time per sprint length.

### Modified Capabilities
- None. `free-ride` requirements are unchanged; the new behaviour lives in `route-sprints`.

## Impact

- `scripts/route.gd`: `Route.sprints(seed)` picks the sprints, avoiding `climbs()`.
- `scripts/climb_bests.gd`: an optional file argument so sprint bests go to `user://sprints.json`.
- `scripts/hud_format.gd`: sprint card and result text.
- `scenes/free_ride_world.gd`: tracks the current sprint, the rival's distance and speed, draws the rival, notes the sprint seed with `Recorder.note`.
- `scenes/ride_screen.gd`: sprint card and result card beside the climb and summit cards.
- French rows in `assets/i18n/strings.csv`; tests in `tests/test_routes.gd` and `tests/test_layout.gd`.
- Builds on the climb code of `riding-hud-extras` (`Route.climbs()`, `ClimbBests`, the climb card row); `rider-avatar-and-feel` may replace `cyclist.glb`, which the rival reuses.
