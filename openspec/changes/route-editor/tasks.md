# Tasks

## 1. Spikes (decide before freezing format 2)

- [x] 1.1 In a scratch builder run on the France extract, write a draft coarse graph and the Paris (N48E002) fine tile as junction graphs. Record their sizes and junction counts in design.md, and verify the coarse graph is under ~30 MB and the Paris tile under ~15 MB, or switch to ½° tiles.
- [ ] 1.2 Build `native/router` for `aarch64-linux-android` with `cargo ndk` (the CI `router` job does it), install an Android export with it, and verify `ClassDB.class_exists("RoadRouter")` on a device or emulator. Not doable on the dev machine: it has no NDK.

## 2. Pack format 2 in the builder

- [x] 2.1 Add the junction-graph encoder and decoder (nodes delta-coded within the file, edges with class, flags, length, shape) to `native/ridepack/src/graph.rs`. Verify with a round-trip unit test.
- [x] 2.2 Cut ways at 1° tile edges and write `roads/<tile>.bin` per tile plus `roads/coarse.bin` (classes 0–1). Verify with unit tests that a road over 46° N gives the same cut point in both tiles, and that a primary road appears in the coarse and the fine graph along the same points.
- [x] 2.3 Write `shade/<tile>.bin` (`RPS1`, 256² grey hillshade) from each heights tile, and `road_tiles` in the manifest with format 2. Remove `roads.bin`. Verify that a Haute-Savoie build lists exactly the expected entries (test on the entry names).
- [x] 2.4 Update `native/ridepack/FORMAT.md` to version 2 and the builder's size report (heights, shading, roads, towns). Verify that `cargo test` passes and the documented layout matches a built pack's `unzip -l`.
- [x] 2.5 Compact graph encoding (`RPG2`): varints, zigzag deltas, one class | flags byte, headers before shapes, lengths recomputed on decode instead of stored. Verify that decoded lengths equal the built ones (unit test), the router tests pass, and the fixture and a Haute-Savoie build shrink.

## 3. Router GDExtension (`native/router`)

- [x] 3.1 Add the `RoadRouter` class (`load_coarse`, `load_tile`, `drop_tile`, `snap`, `lines`) in its own crate `native/router` with `bin/roulibrr_router.gdextension`, decoding the format 2 graphs and joining tile nodes by coordinate. Verify with Rust unit tests for snapping and cross-tile joins.
- [x] 3.2 Implement `route(from, to, fine, max_m)` as A* with the design's class weights, the one-way rule and the cap. Verify with unit tests: it prefers the paved road over a shorter track, refuses a one-way street backwards, returns empty when no path exists or the path is over the cap, and finds a 300 km coarse leg on the France graph in under 2 s on the dev machine.
- [ ] 3.3 Add the `router` job to `.github/workflows/native.yml` (Linux, Windows, macOS, Android arm64 and x86_64), download it in `build.yml`, ship it in the Nix package and the AppImage, and stop excluding `bin/` from the Android export. Verify that the workflow builds all the libraries and the APK contains `libroulibrr_router.android.arm64.so`. Written; needs a CI run.

## 4. Game: reading format 2

- [x] 4.1 In `scripts/ride_packs.gd`, accept format 2 (FORMAT = 2) and check `roads/coarse.bin` and each `road_tiles` entry header. Add `roads_format(pack)`, `towns()` (decoded `towns.bin`), `road_entry(name)` and `shade(tile)` readers. Verify with `tests/run_tests.gd` cases: a format 1 pack still imports and gives heights, a format 2 pack missing a road tile is refused, and towns decode with kind and population.
- [x] 4.2 Show "rebuild to draw routes" on format 1 packs in `scenes/routes_screen.gd`. Verify with a test or `menu-screenshots` capture of the routes screen with a format 1 pack.

## 5. Route editor

- [x] 5.1 Add the map control: projection, zoom and pan (pinch, wheel around the pointer, keys, controller), shading textures, road lines from `RoadRouter.lines`, city labels and town labels in fine mode. Verify with a `menu-screenshots` capture zoomed out on France and zoomed in on Annecy.
- [x] 5.2 Implement the level of detail (area in view, loading and dropping fine tiles) and points with legs (snap, route, coarse bridge from a fine point, caps and their messages). Verify with a `-s` test script that drives the editor: valley leg Annecy → Thônes follows roads, a zoom change keeps the legs, Lille → Nice zoomed out is refused.
- [x] 5.3 Add undo, clear (with confirmation), and live distance, climbing and `ElevationProfile` from `Route.from_points` with `RidePacks.height_at`. Verify in the same test script that undo restores the previous distance.
- [x] 5.4 Build the editor screen (name field, Back with confirmation, Save, Ride), laid out like `scenes/workout_editor.gd`, with all strings in `assets/i18n/strings.csv` and the 7 translations. Verify that `just test` passes, including `tests/hud_fit_check.gd` / `tests/ui_check.gd` at 593×356, and with a French `menu-screenshots` capture.

## 6. Library integration

- [x] 6.1 In `scripts/route_library.gd`, save drawn routes as GPX with no elevation plus the `drawn` index entry (points and leg counts, `drawn-` id), list them marked as drawn, and reopen them in the editor. Verify with `tests/run_tests.gd` cases: save then reload keeps name, distance and points, and deleting the pack makes it flat with the warning.
- [x] 6.2 Add "New route" (disabled with the rebuild note when only format 1 packs exist, hidden on web) and "Edit" on drawn routes in `scenes/routes_screen.gd`. Ride starts a free ride. Verify by drawing three points, pressing Ride, and confirming that the free ride starts on real terrain (scripted with `Demo.active = false` and `Recorder.current_path`/`ClimbBests.dir` under `user://tests/`).

## 7. Release and integration checks

- [ ] 7.1 Make sure the `ridepack` job in `.github/workflows/build.yml` builds the format 2 France pack. Verify that the CI artifact imports in the game and draws a Lyon → Grenoble route.
- [ ] 7.2 On the Android phone, import the France pack and draw a 5-point route mixing zoomed-out and zoomed-in legs. Verify that each leg appears within 2 s and the ride starts.
- [ ] 7.3 Update the routes screen part of the design canvas and the screenshots (`design-canvas-sync`), and verify that the canvas shows the editor.

## Workflow follow-up

- Archive the change after review. `openspec archive route-editor` merges the four deltas into the main specs.
