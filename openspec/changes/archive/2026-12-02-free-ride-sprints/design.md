# Design

## Context

`FreeRideWorld` already moves the rider along a route with `RidePhysics.step`, finds climbs with `Route.climbs()`, times them on recorded ticks, stores bests with `ClimbBests` and asks the HUD (`ride_screen.gd`) to show a climb card and a summit card in a row under the banner. Sprints follow the same shape: a list of stretches on the route, a card while on one, a result card at the end, a best kept on the device. The indoor road (`generated`) and workouts already skip the route-only path in `_process`.

## Goals / Non-Goals

**Goals:**
- Reuse the climb pattern and code paths; no new autoload, scene or file format.
- Sprints and the rival are pure functions of route, seed and inputs where possible, so placement and the rival can be tested headless.

**Non-Goals:**
- Tenths of a second in stored bests (bests stay whole seconds like climbs).
- A rival that adapts to the rider, drafting, or several rivals.

## Decisions

**Placement: `Route.sprints(seed) -> [{start, end, length}]`.** A `RandomNumberGenerator` seeded with `seed` picks, for each wanted sprint, a length from `[200, 300, 500]` and a start in the allowed range; a candidate is kept if it is clear of every climb and 1 km from the sprints already kept, with a bounded number of tries (e.g. 20 per sprint) so a hilly route just gets fewer. The result is sorted by start. Not cached on the route, because the seed is per ride. Alternative: fixed sprint spots per route — rejected, the user asked for random.

**Seed kept with the ride.** On the first `_process` after the recorder leaves IDLE, the world reads `Recorder.ride.sprint_seed` or, if missing, notes a new `randi()` with `Recorder.note("sprint_seed", …)`. `note` already persists for crash recovery, so a continued ride rebuilds the same sprints. Until the ride starts, sprints are computed from a provisional seed only for the announce if the rider is already near one (practically never: the first sprint is after 1 km).

**Sprint clock and numbers.** At the sprint start the world stores the recorded sample index and resets a float clock that advances by `delta` only while `RECORDING`. At the line: time = clock (rounded to whole seconds for display and best), average and peak power from `Recorder.ride.samples.power` sliced from the stored index (nulls skipped). Using recorded samples means pauses never count, as for climbs. A sprint is timed for a best only if the rider was within 20 m of its start when it began (joined part way otherwise), mirroring `_climb_timed`.

**Rival: a second physics body.** `_rival_distance` and `_rival_speed` start at the rider's distance and speed; each recording frame `RidePhysics.step(_rival_speed, 1.5 * ftp, Trainer.rider_mass_kg, route.grade_at(_rival_distance), delta)`. The rival's crossing time is the clock when its distance passes the line; if the rider crosses first, the rival's time is extrapolated as `clock + (line − rival_distance) / max(rival_speed, 1)`. Margin = difference, shown to 0.1 s. Alternative: a ghost of the rider's best — rejected, the user asked for a rival at a target power; a ghost needs a stored trace.

**Rival in the world.** A second instance of `cyclist.glb` with a semi-transparent `material_override` on its meshes, offset 1 m to the side, placed with the same transform code as `_place` at `_rival_distance`, visible only during a sprint. If `rider-avatar-and-feel` lands first, use whatever rider scene it instantiates.

**Bests: `ClimbBests` with a file.** Add a `file := "climbs.json"` argument to `best` and `record` (and `_all`); sprints call them with key `"%d" % length` and `"sprints.json"`. Alternative: a `SprintBests` copy — rejected as duplicate code; storing sprint keys in `climbs.json` — rejected, a route name could collide with the key.

**HUD.** `ride_screen.gd` gets `show_sprint(text)` (one card for the announce and then the sprint line; "" hides; the banner keeps the route line) and `show_sprint_result(result)`, placed in the existing `climb_cards` row. Sprints never overlap climbs, so the cards never compete for that row; the summit and sprint result cards could, briefly, and both just show. Text helpers `HudFormat.sprint_line` and `HudFormat.sprint_result` keep the strings testable and translatable.

## Risks / Trade-offs

- [Whole-second bests make 200 m sprints coarse] → Accepted for now; the margin to the rival is shown in tenths.
- [A trainer in simulation mode with a high grade factor can make 150 % FTP feel impossible on a rise] → Sprints avoid climbs; the rival uses the real grade, so it slows on the same rise.
- [`riding-hud-extras` is not archived yet] → This change depends on its climb code being present (it is in the working tree); apply after or alongside it and merge `ride_screen.gd` by hand if needed.
- [Low-FTP default (profile default) makes the rival easy] → Fine: the FTP nudge exists to fix that.
