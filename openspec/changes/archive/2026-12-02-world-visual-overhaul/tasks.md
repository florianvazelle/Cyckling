# Tasks

## 1. Measure first

- [x] 1.1 Add `tests/bench_world.gd`: a scripted ride on a fixed generated route that crosses all four areas, at fixed simulated power, run once per preset with a window. Print JSON with the peak draw calls, the peak primitives, the texture memory and the average fps, and exit non-zero over the `graphics-and-display` budgets. Add `just bench`. Verify by running it on today's world and saving the baseline JSON next to the change.
- [ ] 1.2 Add the `?bench=<preset>` query flag to the web build, which starts the same ride. Verify with `just export Web`, serving `build/web`, and opening it in Chrome with `?bench=low`, which prints the JSON to the console.

## 2. Sky and atmosphere

- [x] 2.1 Add `scripts/sky_palette.gd` (`SkyPalette.LOOKS` for morning, golden and night, with the fields from design §1), and move `FreeRideWorld.LIGHTING` into it. Verify with a test in `tests/test_graphics.gd` that every look has every field and that the fog colour equals the horizon colour.
- [x] 2.2 Write `assets/shaders/sky.gdshaderinc` with `sky_high.gdshader` (2 cloud layers) and `sky_low.gdshader` (1 layer): the gradient, scattering glow, sun and moon discs, plane-projected clouds with lit tops, and the horizon fade. Paint the 256² cloud noise in `tools/make_textures.py` (2.3 can start with only this). Verify with far-view screenshots at morning, golden and night on High and Low, and check that the sun disc lines up with the shadow direction.
- [x] 2.3 Rewrite `_build_environment` and `apply_time_of_day`: the sky shader picked by preset at ride start, ambient COLOR from the palette, reflections off, radiance 32, fog colour and sun scatter from the palette, and a filmic tonemap. Answer the design's open question on `adjustment_*` here. Verify with `bench_world` on Low (sky cost: frame time with clouds on and off differs by at most 1 ms, or apply the stepped-uniform fallback), and with screenshots of the helicopter view with no terrain edge visible.

## 3. Textures and shared materials

- [x] 3.1 Add `tools/make_textures.py` (Blender + numpy) to paint the 1024² atlas cells listed in design §4 with 8 px padding, the terrain `Texture2DArray` layers (grass, dirt, rock, 256²), the asphalt grain and wear mask, and the macro and ridge noise into `assets/textures/`. Enable `import_s3tc_bptc` and `import_etc2_astc` in `project.godot`. Verify by importing headless and checking that the texture memory in `bench_world` stays ≤ 64 MB.
- [x] 3.2 In `Scenery`, create the shared `solid` material and `foliage.gdshader` (alpha scissor, two-sided, wind from `COLOR.a`, and grass shrink by distance), and make `mesh_of` swap surface materials by slot name. Verify with a test that two loaded models share the same material instances.

## 4. Terrain

- [x] 4.1 Add `scripts/terrain.gd` (`Terrain.height`, `Terrain.clearance`, with noise seeded by the route name and the rise capped per area, using the caps from the design's Risks section). Add `tests/test_terrain.gd` with these checks: heights are the same on two calls, the 3.0–3.6 m shoulder is at road level, a synthetic hairpin keeps the ground ≥ 0.5 m below the other leg's road, and a mountain stretch has some height above the road. Verify that the tests pass.
- [x] 4.2 Replace the ground grid in `_build_chunk` with the 14 columns per side from design §2, using `Terrain.height`, area tint in RGB and dirt in alpha. Remove `_hill`. Write `terrain.gdshader` (full and `LOW` variants). Verify that `test_road_edge_never_folds` still passes, and take screenshots of a forest bank, a mountain cut and an open field (no visible tiling) on High and Low.

## 5. Road

- [x] 5.1 Write `road.gdshader` (grain, patch and crack mask at incommensurate repeats, and edge and centre lines with `fwidth`), and remove the line grid and `_asphalt_texture`. Update `ROAD_TRIANGLES` in `test_models.gd`. Verify with screenshots of a straight in the far view (continuous lines, no repeat of patches), the close-up view (steady grain), and night (lines lit by the headlight), as the `free-ride` road scenarios describe.

## 6. Models

- [x] 6.1 Rework `make_models.py`: `finish()` sets smooth shading with weighted normals and assigns the `solid` or `foliage` slot. Add atlas UV helpers, the AO bake to `COLOR_0` RGB with the wind weight in alpha, and `_far` export. Verify by rebuilding one tree (`tree_round` and `tree_round_far`) and checking its thumbnail render.
- [x] 6.2 Rebuild every existing scenery model (including the `french-areas` ones) with branch geometry and leaf cards for trees and bushes, textured walls, roofs, windows and shutters for buildings, and impostor cells for tree `_far`. Replace `BUDGETS` with the near and far budgets from design §4. Add tests: every tree, bush and building has a `_far` within budget, and every UV is in [0, 1]. Verify that `test_models_within_budget` passes and render one thumbnail per model.
- [x] 6.3 Add the new kinds (`farmhouse`, `village_house` ×2, `church`, `lamp_post`, `bench`, `planter`, `signpost`, `field_gate`, `power_pole`, `flower_patch`, `bollard`, `bush_flowering`) with budgets, and add the roadside ones to `Areas.DEFS` props. Verify that `test_every_prop_has_a_budget` and `test_scenery_variety` pass, and that a new test confirms no prop of any area lies between the road edges.

## 7. Level of detail and grass

- [x] 7.1 Mark chunks near (`current-1 … current+1`) or far. Far chunks use `_far` meshes, skip kinds without one, and have shadows off. On entering a chunk, swap the next chunk's `MultiMesh.mesh` without a rebuild. Verify with a test on a pure helper that returns the near or far state per chunk index, and with `bench_world` primitives lower than without LOD.
- [x] 7.2 Add near-chunk grass clumps (`foliage` material), with the count and radius from the preset (none on Low). Update `CHUNK_BUDGET` to the near-chunk value and check it per area. Verify with `test_chunk_within_budget`, and with a Medium screenshot of grass on the verge that thins with distance and has no hard edge.

## 8. Village crossings

- [x] 8.1 Add `Areas.villages(route)` (lowland only, 30–50 samples, at most one per 500 samples, seeded by the route name). Add tests in `tests/test_routes.gd`: the same route gives the same villages, a flat 30 km route has ≥ 1 village, villages are ≥ 5 km apart, and there are none on mountain. Verify that the tests pass.
- [x] 8.2 Build villages in `_build_chunk`: house rows facing the road, a church, the kerb and sidewalk strip, lamp posts, benches and planters, with other props and grass suppressed within 30 m. Verify with a screenshot sequence riding through a village in the far and close-up views, and that `test_road_edge_never_folds` still passes with kerbs.

## 9. Distant backdrop

- [x] 9.1 Add the backdrop ring and `backdrop.gdshader` (3 ridge layers from the ridge noise, haze tint per layer, `fog_disabled`, alpha scissor), which follows the camera, with `ridge_shape` easing between lowland and mountain on an area change. Verify with screenshots at golden hour on a lowland and a mountain stretch (layered horizon, no seam with the sky), and that `bench_world` adds at most 1 draw call.

## 10. Lighting, shadows and presets

- [x] 10.1 Add `shadows`, `shadow_distance`, `shadow_atlas`, `grass`, `clouds` and `detail` to `GraphicsService.PRESETS` with the values in design §8. Apply them at ride start, with `cast_shadow` off on terrain, road, grass and far chunks. Add the rider blob shadow on Low. Extend `tests/test_graphics.gd` so that Low has no shadows or grass and one cloud layer, and High has a longer shadow distance than Medium. Verify that the tests pass, and with a screenshot pair on Low and High of the same spot (the `graphics-and-display` "Shadows by preset" scenario).
- [x] 10.2 Update the text of the `graphics-and-display` presets card if it describes the presets. Verify that `test_language.gd` passes with French rows for any new string.

## 11. Integration checks

- [x] 11.1 Run `just test` and verify that all suites pass.
- [ ] 11.2 Run `just bench` on every preset, and the web `?bench=low` in Chrome on an Iris Xe-class laptop at 1080p. Verify that every budget in the `graphics-and-display` spec holds (Low web ≥ 55 fps, High desktop ≥ 60 fps on a GTX 1060-class card), tuning prop counts and leaf cards until they do. Save the final JSON next to the baseline.
- [x] 11.3 Take a reference screenshot set: the Zwift-style far view in each area, a village, golden hour and night, each on Low and High. Compare it against `~/Downloads/cycle-refs/hud` for density and colour. Verify that the set is saved in `openspec/changes/world-visual-overhaul/shots/` for review.

## Workflow follow-up

- Apply after `french-areas` is complete.
- Ride the alpine demo climb and a flat route on a trainer to judge banks, haze and village frequency before archiving.
- Sync specs and archive after the tasks pass.
