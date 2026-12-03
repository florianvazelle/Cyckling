# Tasks

## 1. Generated road

- [x] 1.1 Add `Route.generated(seed: int) -> Route` to `scripts/route.gd`: 200 km at 10 m steps, flat (`ele`/`grade` all 0), heading as a bounded sum of two seeded sines (|heading| < 90°), empty `lat`/`lon`, a name that includes the seed. Verify with 1.2.
- [x] 1.2 Add tests to `tests/test_routes.gd`: same seed gives identical `pos`, different seeds differ, `grade_at` is 0 everywhere, distance ≥ 150 km, and the road always advances along its base direction (no sample is behind the previous one) and no two samples more than 200 m apart along the road are within 20 m. Verify `godot --headless -s tests/run_tests.gd` reports 0 failures.

## 2. World on the generated road

- [x] 2.1 In `scenes/free_ride_world.gd`, when `RouteLibrary.selected` is null build `Route.generated(randi())` instead of loading the first bundled route, and keep `RouteLibrary.selected` null so the HUD keeps its no-route behaviour. Verify a workout HUD still shows the workout graph and the indoor ride still shows the ERG/level card.
- [x] 2.2 For the generated road, skip `Trainer.set_mode(SIMULATION)`, `Trainer.set_road_grade`, lat/lon/alt in `Recorder.set_values`, `_update_route_panel` and the end-of-route finish; keep `RidePhysics.step` for speed. Verify by riding a workout with the simulated trainer: the mode stays ERG, the banner shows the workout block, and the saved ride's samples have null lat/lon.

## 3. Entry points and HUD

- [x] 3.1 Point Home "Ride" (`scenes/main_menu.gd`) and `_ride()` in `scenes/workouts_screen.gd` at `free_ride` instead of `ride_screen`. Verify both open the 3D world.
- [x] 3.2 Remove the opaque background `ColorRect` from `scenes/ride_screen.gd` and update its header comment. Verify the world shows between HUD panels and `godot --headless -s tests/run_tests.gd` plus `tests/layout_check.gd` still pass.

## 4. Integration check

- [x] 4.1 Run the app (desktop) and ride: an indoor ride, a short workout to completion, and a bundled route. Verify each shows the world, the workout finishes with "Workout complete.", the route still finishes at its end with the grade sent to the trainer, and a FIT export of the workout has no positions.
