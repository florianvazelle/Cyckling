# Tasks

## 1. Pure logic

- [x] 1.1 Add `Route.sprints(seed)` in `scripts/route.gd` (one per full 5 km, max 5, lengths 200/300/500 m, start ≥ 1 km, end ≤ distance − 500 m, clear of `climbs()`, ≥ 1 km apart, bounded tries, sorted); verify with tests in `tests/test_routes.gd`: a flat 23 km route gives 4 sprints obeying every rule for 50 seeds, the same seed gives the same sprints, two seeds usually differ, a 4 km route gives none (the generated road is left out by the world, which never asks it for sprints), and a route with a 6–9 km climb never gets a sprint overlapping it
- [x] 1.2 Add an optional `file` argument to `ClimbBests.best`/`record`; verify with a test that sprint bests in `sprints.json` (keys "200", "300", "500") don't touch `climbs.json` and the existing climb-best tests still pass
- [x] 1.3 Add `HudFormat.sprint_line(...)` (announce and in-sprint text with gap to the rival) and `HudFormat.sprint_result(...)` (time, average and peak W, winner and margin to 0.1 s, best / new best); verify with tests in `tests/test_layout.gd` for the spec scenarios (rival 6 m ahead, won by 0.8 s, rival won by 3.2 s, new best, "best 0:14")
- [x] 1.4 Rival physics: a test that a rider and a rival both stepped with `RidePhysics.step` at 375 W (FTP 250) on the flat stay within 3 m over 300 m, and a rider at 150 W loses

## 2. Sprints in the world

- [x] 2.1 `FreeRideWorld` (route rides only): note or read `sprint_seed` once the ride starts, track the upcoming/current sprint, sprint clock on recording frames, start sample index, timed-for-best flag (joined within 20 m), rival distance and speed, and at the line compute time, average/peak power, winner and margin and record the best; verify by a driven simulated ride on a short test route with one forced sprint: the announce shows 500 m before, the card counts down, the result card appears, a second ride shows "best"
- [x] 2.2 Rival model: second `cyclist.glb` instance with a see-through material, 1 m to the side, visible only during a sprint and still while paused; verify by a screenshot mid-sprint in the far and side camera views, and that it is hidden after the line
- [x] 2.3 HUD: `show_sprint` (announce, then the sprint line, in one card in the climb-cards row) and `show_sprint_result` (10 s card) in `scenes/ride_screen.gd`; verify by screenshots at 1280×720 and 800×480 with `tests/layout_check.gd` reporting no problems, and that an indoor free ride and a workout never show a sprint
- [x] 2.4 Continued ride: verify by recovering a ride saved 8 km into a route that the next sprint is in the same place, and that a sprint joined mid-way gives a result without changing the stored best

## 3. Text and checks

- [x] 3.1 French rows in `assets/i18n/strings.csv` for every new string (sprint announce, to go, rival ahead / you lead, sprint result lines, you won / rival won, new best, best); verify `test_language.gd` and `test_ui_text_glyphs` pass
- [x] 3.2 Run `godot --headless -s tests/run_tests.gd`; verify all suites pass

## Workflow follow-up

- Apply after (or together with) `riding-hud-extras`, whose climb code this builds on.
- Whether 150 % FTP feels like a fair rival needs a real ride on a trainer before archiving.
- Sync specs and archive after the tasks pass.
