# Tasks

## 1. Clamped road edge

- [x] 1.1 Add `Scenery.edge(route, i, offset)` in `scripts/scenery.gd`: like `point`, but on the inner side of a turn the offset is limited to `max(0.3, r - 0.5)` with `r ≈ step / heading change` over samples i-1..i+1. Verify with a test in `tests/test_models.gd`: on a route with an artificial 2 m-radius hairpin, every inner-edge point stays on its own side of the centre line and the edge points never cross. On a straight route, `edge` equals `point`.

## 2. Road and ground mesh

- [x] 2.1 Rebuild road and ground in `_build_chunk` (`scenes/free_ride_world.gd`) as indexed grids (one vertex per sample and column, quad indices, then `generate_normals()`). The road and the ±3 m ground columns use `Scenery.edge`. Verify with a screenshot of a long bend on a sunny morning, which shows no 10 m stripes, and with the hairpin test route, which shows no fold.
- [x] 2.2 Give the road UVs (U across, V = distance / 4 m from the sample index) and an asphalt material: `ROAD_COLOR` tint, `NoiseTexture2D` grain, mipmaps and anisotropic filtering. Verify with a close-up screenshot where the grain moves with the road, and on a web export that it does not shimmer.
- [x] 2.3 Add the marking strips: edge lines 0.12 m wide at the clamped edges minus 0.2 m, a dashed centre line (every other sample pair), 1 cm above the asphalt, in one white lit material. Verify with screenshots in the far view at morning and at night (lines lit near the rider by the headlight), and on the generated road.
- [x] 2.4 Add the road and marking triangles to `test_chunk_within_budget` in `tests/test_models.gd`. Verify that it still passes on all presets.

## 3. Checks

- [x] 3.1 Verify that the route data is untouched: the change makes no edits to `scripts/route.gd`, `ride_physics.gd` or the recorder, and the existing `test_gpx_export` passes unchanged.
- [ ] 3.2 Run `godot --headless -s tests/run_tests.gd`, and verify that all suites pass and the ride holds 60 fps on Low in the demo ride on a laptop-class GPU.

## Workflow follow-up

- Apply before `french-areas`, which builds the ground on the indexed grid from task 2.1.
- Sync specs and archive after the tasks pass.
