# Tasks

## 1. Budget test

- [x] 1.1 Add `tests/test_models.gd` with the `BUDGETS` table from design.md (13 models), a triangle counter for a loaded `.glb`, a per-model check that names the model and count when over budget, a per-chunk total check (`PROPS` counts × tris + one `km_marker` ≤ 40,000), and a check that every `PROPS` name has a budget; verify `godot --headless -s tests/run_tests.gd` runs it, and that the per-model checks pass on today's models while the checks for models that don't exist yet fail with a clear message

## 2. Script helpers

- [x] 2.1 Add `bevel(obj, width, segments=1)` and `jitter(obj, amount, rng)` to `tools/make_models.py`, and switch the rock's inline jitter to `jitter`; verify the script still exports all 6 models with `blender --background --factory-startup --python tools/make_models.py -- assets/models`

## 3. Rework the six existing models

- [x] 3.1 Rebuild `tree_pine` (tapered trunk, 4–5 jagged tiers) and `tree_round` (trunk with branches, jittered subdivided clumps, same `fit`) within budget; verify the model test passes for both and a viewport render (`mcp__blender__render_thumbnail_to_path` or a Blender render) shows the new silhouettes at the same size
- [x] 3.2 Rebuild `house` (bevelled walls, eaves overhang, ridge, framed windows and door, chimney cap) and `fence` (rounded posts, bevelled rails, slight lean) at the same size; verify the model test passes and a render shows them
- [x] 3.3 Rebuild `rock` (subdivided, jittered boulder and small stones, same `fit`) and `cyclist` (rims and tyres, spoke discs, crank and pedals, shaped torso, arms, legs, shoes and helmet; still facing −Y with the wheels on z = 0); verify the model test passes and a render shows the cyclist from the side and from behind

## 4. Seven new models

- [x] 4.1 Add `tree_birch`, `bush` and `grass_tuft` (new `birch_bark` white and `dry_grass` materials as needed); verify the model test passes for each
- [x] 4.2 Add `hay_bale` (round bale), `barn` (wood walls, large door, metal-grey roof) and `stone_wall` (jittered bevelled stones along X, like the fence); verify the model test passes for each
- [x] 4.3 Add `km_marker` (a French-style kilometre stone: white body with a red top cap); verify the model test passes, then run `godot --headless --import` so the 7 new `.glb.import` files exist

## 5. Place the new scenery

- [x] 5.1 Add `tree_birch`, `bush`, `grass_tuft`, `hay_bale`, `barn` and `stone_wall` to `PROPS` in `scenes/free_ride_world.gd` with the counts and distances from design.md, and replace `name == "fence"` with an `ALONG_ROAD` list; verify the per-chunk total check in `test_models.gd` passes
- [x] 5.2 Place a `km_marker` at each whole km inside a chunk, on the right-hand road edge, facing the road; verify with a test that builds the world for a bundled route and finds one marker per whole km of the built chunks, none closer than `ROAD_HALF_WIDTH` to the centre line

## 6. Integration

- [ ] 6.1 Run the full test suite headless and check there are 0 failures, then ride a bundled route on desktop with the simulated trainer: take screenshots of a stretch with houses, a farm (barn and bales) and a km marker; check the 12 scenery kinds appear within 2 km, the scenery is the same on a second ride, and the frame rate is not lower than before the change
- [ ] 6.2 Ride the same route on an Android device (or the Android export on the slowest test device available), check it holds 60 fps, or 30 fps on devices that are already capped, and record the result; if it doesn't, lower the `grass_tuft` and `bush` counts and repeat 6.1
