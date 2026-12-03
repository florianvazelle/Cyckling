# Design

## Context

`FreeRideWorld` (`scenes/free_ride_world.gd`) already builds a chunked low-poly world from any `Route`: road strip, ground following `_hill`, seeded scenery per 500 m chunk, chase camera, and the ride HUD (`ride_screen.tscn`) in a `CanvasLayer`. It assumes a real route: it forces `Mode.SIMULATION`, sends `route.grade_at`, records lat/lon/alt, shows the route panel and finishes at the route's end.

Home "Ride" and workouts open `ride_screen.tscn` alone, which paints an opaque `UI.C.bg` rect when `RouteLibrary.selected` is null. Speed there comes from the trainer's flat-road estimate.

## Goals / Non-Goals

**Goals:**
- Reuse `FreeRideWorld` and its chunk builder unchanged for the generated road.
- Keep trainer control (ERG workouts, ERG/level card) exactly as it is today.

**Non-Goals:**
- Hills or grade on the generated road (would fight ERG and change indoor-ride feel).
- Picking or saving a seed, biomes, time of day, camera views (TODO.md items).
- Infinite streaming generation; a long fixed road is enough.

## Decisions

**1. The generated road is a `Route`.** Add `static func generated(seed: int) -> Route` to `scripts/route.gd` that fills `pos`, `ele` (all 0), `grade` (all 0), `step` (10 m) and `distance`, leaves `lat`/`lon` empty and sets a fixed `name`. Every `Route` accessor the world uses (`position_at`, `direction_at`, `index_at`, `grade_at`, `ele_at`) then works unchanged, and so does `_build_chunk`.
Alternative: a separate road generator feeding the world. Rejected: duplicates the chunk/strip code for no gain.

**2. Heading as a bounded sum of sines.** Heading relative to a base direction is `h(d) = A1·sin(d/λ1 + φ1) + A2·sin(d/λ2 + φ2)` with `A1 + A2 ≤ 70°` and phases from the seeded RNG. Since `|h| < 90°`, the road always advances along the base direction, so it cannot cross itself or loop back; curvature stays gentle when λ is hundreds of metres. Positions integrate `step · (sin h, 0, -cos h)`.
Alternative: random-walk heading or noise curves. Rejected: they can drift into loops and crossings that need a check.

**3. Length 200 km.** 20 001 samples (≈ 320 KB of arrays) is built once in a few ms, and no indoor ride reaches it. The world only builds the chunks near the rider, so length costs nothing at render time. `shortcut: fixed 200 km road; generate further chunks on demand if anyone rides that far.`

**4. One flag in the world.** `FreeRideWorld` sets `var generated := RouteLibrary.selected == null` and builds `Route.generated(randi())` in that case. When `generated`:
- skip `Trainer.set_mode(SIMULATION)` and `Trainer.set_road_grade`;
- push only `speed` to the recorder (no lat/lon/alt);
- skip `_update_route_panel` and the end-of-route finish;
- leave `RouteLibrary.selected` null, so the HUD still sees "no route" (keeps the ERG/level card, the free-ride banner and no elevation profile).
Speed always uses `RidePhysics.step` with grade 0 (the route's grade) — the same code path, so the spec's "same as a flat route section" holds by construction. The scenery seed `hash([route.name, c])` is already deterministic per road name; the generated name includes the seed so different rides get different scenery.

**5. Entry points.** `main_menu.gd` "Ride" and `workouts_screen.gd` `_ride()` call `UI.go(tree, "free_ride")`. `WorkoutLibrary.selected` is already read by the HUD the world instantiates, so workouts need nothing else.

**6. HUD background.** Remove the opaque `ColorRect` from `ride_screen.gd` since the HUD now always sits over the world. `ride_screen.tscn` stays as the HUD scene the world instantiates and the layout tests load.

## Risks / Trade-offs

- [Lower-end Android/web devices now render 3D in workouts that were 2D] → Same cost as route rides, which already ship on those platforms; the graphics presets in TODO.md are the follow-up.
- [Recorder speed now comes from world physics, not the trainer's own speed field] → Same as route rides today; the trainer service's flat-road model and `RidePhysics` agree on the flat. A trainer that reports wheel speed is overridden, matching route rides.
- [Layout tests load `ride_screen.tscn` alone and may have relied on the opaque background] → Run `tests/run_tests.gd` and `tests/layout_check.gd`; fix only if they assert on the background.

## Migration Plan

None. No saved data changes; old rides keep their positions. Rollback is reverting the entry points to `ride_screen`.
