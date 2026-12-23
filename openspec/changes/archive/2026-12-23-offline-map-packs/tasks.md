# Tasks

## 1. Pack format and builder

- [x] 1.1 Write `native/ridepack/FORMAT.md`: the manifest, the heights tile header and its delta rows, the roads.bin and towns.bin byte layout, and `format: 1`. Verify: it lists every field the builder writes and the game reads.
- [x] 1.2 Add `rustc` and `cargo` to the flake devShell, and a `just ridepack *args` recipe. Verify: `nix develop -c cargo --version` works and `just ridepack --help` prints usage.
- [x] 1.3 Create the `native/ridepack` crate. Its heights module reads a GLO-90 COG tile (float32), rounds to whole metres and writes the `RPH1` delta tile. Verify: `cargo test` round-trips a synthetic tile exactly, and a real tile read back matches the source within 1 m at 100 random grid points.
- [x] 1.4 Add the roads module. It reads an `.osm.pbf` and keeps bike-rideable ways: no motorway or motorway_link, no access=private; track and path kept and marked. It keeps class, oneway, bridge, tunnel and paved, simplifies to 5 m with Douglas–Peucker, keeps junctions, and writes roads.bin. Verify: `cargo test` on a hand-made small PBF or OSM fixture: the motorway is dropped, a junction node is kept, the flags are right.
- [x] 1.5 Add the towns module (`place=city|town|village`) and write towns.bin. Verify: `cargo test` reads back the fixture's towns.
- [x] 1.6 Add the `build` command:
  - download and cache the OSM extract (`--departement NN`, `--france` or `--osm <file|url>`) and the GLO-90 tiles for its bounds;
  - skip tiles with no land;
  - write the ZIP with exactly `manifest.json` (with both credits), `heights/*.bin`, `roads.bin` and `towns.bin`;
  - print the size per part.
  Verify: `cargo test` builds a pack from fixtures and lists exactly those entries.
- [x] 1.7 Write `tests/fixtures/tiny.ridepack` from the builder's synthetic test data (a known height ramp in one tile), for the Godot tests. Verify: the file is committed and under 100 KB.

## 2. Build real packs

- [x] 2.1 Build Haute-Savoie (`just ridepack build --departement haute_savoie`). Verify: the pack is written. Record its size per part in design.md.
- [x] 2.2 Build France (`--france`). Verify: the pack is written. Record its real size per part in design.md, against the plan's 150–450 MB estimate, and whether tracks or a regional split are needed for Android.

## 3. Packs in the game

- [x] 3.1 Add `scripts/ride_packs.gd` (`RidePacks`): `list`, `import`, `delete` and `credits`.
  - `import` does all the checks before copying into `user://packs/`, and refuses bad packs with the spec's messages.
  - Packs are never extracted.
  - Run `godot --headless --import` afterwards.
  Verify: in `tests/test_ride_packs.gd`, the fixture imports and lists; a non-ZIP, a ZIP without manifest, `format: 2`, a `../x` tile name, a missing tile and a short tile are each refused and leave nothing in `user://test/packs`; a stray `../evil.txt` entry is ignored and never written out.
- [x] 3.2 Add `RidePacks.load_tiles(lat/lon box)` and `height_at(lat, lon)`, which decodes tiles into a cache and samples bilinearly, NAN when no pack has the tile. Clear the cache on import or delete. Verify: a test reads the fixture's ramp at grid points and between them, and gets NAN outside it.
- [x] 3.3 In `Route.from_points`, take an optional height source used when no point has elevation, set `elevation_source = "pack"` and smooth over `SMOOTH_HALF_WINDOW_PACK`. In `RouteLibrary.load_route` and `import_gpx`, load the tiles for the route's box and pass the source. Store `start` in the summary, and recompute `real_terrain` in `list()`. Verify, in `tests/test_routes.gd`:
  - a GPX without elevation inside the fixture gets the ramp's climbing, and its import message names the map pack, with no flat warning;
  - outside the fixture it stays flat with the warning;
  - after deleting the pack it loads flat;
  - the existing route tests still pass.
- [x] 3.4 In `Terrain`, when the route has pack heights, compute `ground_offset` (smoothed over about ±500 m) and blend the real ground past the ditch, as design.md describes. Coverage is blended over 200 m, and the other-road clamp still applies. Verify, in a test with a synthetic route over the fixture:
  - the height at 0–4.5 m equals the procedural value;
  - at 100 m out it follows the ramp within the ±3 m of detail;
  - a GPX shifted by +15 m still gives 0 at the shoulder;
  - where coverage ends, the ground never steps more than 1 m beyond what procedural ground already steps between samples (procedural ground alone steps about 2.6 m at 140 m out).
- [x] 3.5 Routes screen:
  - an "Import map pack" button, not on web;
  - a "Map packs" section with name, size, and a delete that asks first;
  - "real terrain" in a covered route's detail line;
  - pack credits under the bundled credit.
  Credits screen: a "Maps" section with the pack credits. Add French rows for every new string. Verify:
  - `test_language` passes;
  - menu-screenshots of the routes screen at 1280×720 and 800×480, in en and fr, with the fixture installed, show 0 LAYOUT problems;
  - a scratch check imports the fixture, deletes it and confirms the list.

- [x] 3.6 Add `scripts/far_ground.gd` (`FarGround`): 1.5 km tiles of pack heights every 60 m around the camera, out to its far plane, built all at once while loading and then one a frame. Within 50–90 m of any part of the route they sink 40 m under the strip; past 90 m the strip dives 40 m under them, so its wide columns can't span another leg of a hairpin climb. The strip loses its edge fade where the pack covers it, and procedural peaks are skipped there. Verify: a test over the fixture (far points on the pack within 0.5 m, sunk under the strip); Lac d'Annecy screenshots show the real mountains, and the Veyrier hairpins (33.8 km) no longer put ground over the rider; Low bench stays within 10 %.

## 4. Checks

- [x] 4.1 Ride a real GPX on the Haute-Savoie pack: the bundled Lac d'Annecy route, and the same route with its elevation stripped. Verify with world-screenshots at a few distances: the ground follows the real lake shore and mountains, the road neither floats nor sinks, and the grade readout stays smooth (no jump over 3 % between 10 m samples on the stripped route).
- [x] 4.2 With no pack installed, rides look as before. Verify: world-screenshots of Chianti at the same distances match the main branch's.
- [x] 4.3 Run `godot --headless --import`, then `run_tests`, `hud_fit_check`, `ui_check` and `world_load_check`. Verify: 0 failures in each. `just bench low` on Lac d'Annecy with the pack stays within 10 % of no pack on load time and frame time.
- [x] 4.4 Design canvas "Trainer Ride HUD": the routes board gets the import button, the map packs section, the "real terrain" tag and the credits. Verify: the canvas is updated. The live Routes board had been rebuilt outside gen.py (absolute layout, no `dc-import`), so it was edited in place to keep that work; gen.py was not changed.

## Workflow follow-up

- Stage 3, as its own change: the random route on `roads.bin` (`RoutePlanner`), towns, streaming the heights on a thread, and bridges and tunnels.
- Stages 4 (Android, airplane mode) and 5 (web, with a small area), each as its own change.
- Archive this change after review.
