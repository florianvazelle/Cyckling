# Design

## Context

- All world models come from one Blender script, `tools/make_models.py`. It has small helpers (`cylinder`, `cone`, `strut`, `mesh`, `ico`, `cube`, `torus`), joins each model into one mesh, and can stretch it to a fixed box (`export(name, fit=...)`) so the footprint the world was tuned for stays the same.
- `scenes/free_ride_world.gd` loads every model listed in `PROPS` once, and scatters it per 500 m chunk with one `MultiMesh` per model, using a seeded RNG (`hash([route.name, c])`). Up to 5 chunks are alive at once (1 behind, the current one, 3 ahead). `fence` is the only model turned to run along the road.
- Current triangle counts, measured from the `.glb` files: cyclist 680, house 154, tree_round 96, fence 78, tree_pine 56, rock 40. At today's counts, one chunk is about 3.6k triangles.
- Android is a supported platform (archived change `android-platform`), so the budget is set for a mid-range phone, not for a desktop.

## Goals / Non-Goals

**Goals:**
- About 5 to 10 times the current detail per model, with the extra triangles spent on the silhouette (uneven foliage, bevelled edges, overhangs), not on flat areas.
- 13 models in total, all made by the same script, so they can be rebuilt with one command.
- A budget enforced by a test, not just written down.

**Non-Goals:**
- LODs or impostors. With the budget below they aren't needed. Add them only if a device can't keep up.
- Different colours per instance (MultiMesh instance colours). It would be a nice extra, but it isn't needed for variety.
- Changing the ground, road or sky.

## Decisions

### 1. Keep flat shading, plain materials and the single-script pipeline
Mid-poly here means more facets, not smooth surfaces. Flat shading keeps the current art direction and needs no UVs. The alternatives were smooth shading with auto-smooth, or textured assets. Both change the look and add a texturing step for little gain.

### 2. Add detail with two reusable helpers, written with the existing ones
- `bevel(obj, width, segments=1)`: adds a Bevel modifier, which `export_apply=True` already applies on export. Used for walls, posts, rails, wall stones, bales and the marker.
- `jitter(obj, amount, rng)`: moves each vertex by a seeded random amount, as the rock already does inline. Used for foliage clumps, rocks and bush blobs.
Foliage uses `ico(subdivisions=2)` clumps (80 faces each) instead of single `subdivisions=1` spheres. Pines get 4 to 5 jagged cone tiers with 9 to 10 sides. Each model keeps a fixed seed, so the output is the same on every build, as now.

### 3. Triangle budgets (maximum per model) and counts per chunk

| Model | Budget (tris) | Per chunk | Distance from road (m) | Placement |
|---|---|---|---|---|
| tree_pine | 600 | 16 | 14–85 | scattered (unchanged) |
| tree_round | 600 | 12 | 12–85 | scattered (unchanged) |
| tree_birch | 500 | 8 | 12–60 | scattered |
| bush | 250 | 16 | 8–70 | scattered |
| grass_tuft | 60 | 60 | 4–40 | scattered |
| rock | 300 | 6 | 9–80 | scattered (unchanged) |
| fence | 400 | 5 | 6.5–7.5 | along the road (unchanged) |
| stone_wall | 400 | 4 | 8–9.5 | along the road |
| hay_bale | 200 | 4 | 20–60 | scattered |
| house | 1500 | 1 | 22–45 | scattered (unchanged) |
| barn | 1800 | 1 | 28–55 | scattered |
| km_marker | 200 | at each whole km | 3.6 | road edge, facing the road |
| cyclist | 3500 | – | – | the rider |

At the budget maximum, one chunk is 38.1k triangles, under the 40k limit in the spec. With 5 chunks that is about 190k triangles, plus about 13 materials-by-kind draw calls per chunk. Expected real counts are about 20% under budget.

### 4. Placement changes stay in `PROPS` plus two small rules
- Turning along the road becomes a check against a list, `ALONG_ROAD := ["fence", "stone_wall"]`, instead of `name == "fence"`.
- `km_marker` is not a `PROPS` entry, because it isn't random. For each whole km inside the chunk, `_build_chunk` puts one marker at `route.index_at(km * 1000)` on the right-hand edge, facing the road. It uses its own small MultiMesh, or a MeshInstance when there is only one.
- Grass tufts are kept out of the road and verge by their minimum distance (4 m, outside `ROAD_HALF_WIDTH` 3.0).
An alternative was a data file (JSON) for scenery rules. It was rejected: `PROPS` is already that table, and it is small.

### 5. The test reads the shipped `.glb` files
`tests/test_models.gd` loads each `res://assets/models/*.glb`, counts the triangles of its mesh surfaces (index count / 3, or vertex count / 3 when there is no index), and checks:
- each model is at or under its budget (a `BUDGETS` dictionary in the test), and the failure message names the model and its count;
- the sum of `PROPS[name][0] × tris` plus one `km_marker` is 40,000 or less, so a `PROPS` count increase is caught too;
- every name in `PROPS` has a budget, so a new model can't skip the check.

### 6. Same names, sizes and facings
The six existing names stay, so `free_ride_world.gd` doesn't need to change for them. `tree_round` and `rock` keep their `fit` boxes. The pine stays about 8 m tall, the house 8 × 6 m, and the cyclist faces −Y in Blender (forward in Godot) with the wheels on z = 0.

## Risks / Trade-offs

- [Draw calls and fill rate on phones are a bigger cost than triangles] → Models stay one joined mesh. Models placed many times per chunk use 1 to 3 materials. The few models placed once per chunk (house, barn, km stone) and the rider use up to 5, because each material is one extra draw call for only one instance. The budget is checked per chunk. If an Android device drops frames, lower the `grass_tuft` and `bush` counts first: they are the cheapest to cut.
- [Flat-shaded mid-poly foliage can look noisy, and denser facets flicker in the distance] → Clumps are jittered gently (≤ 10 % of the radius), and the fog already hides far geometry.
- [A new silhouette can change how much space a model takes, so trees could poke into the road] → `fit` boxes stay for the irregular models, and minimum distances stay as they are.
- [Merge conflict with `procedural-road-for-every-ride`, which may rewrite chunk building] → The world changes here are small (a few `PROPS` lines, the `ALONG_ROAD` check, the km marker). Re-apply them to whichever version of `_build_chunk` lands first.
- [Godot must re-import the new `.glb` files, otherwise tests and builds see the old meshes] → After running the script, run `godot --headless --import` and commit the `.import` files for the 7 new models.

## Migration Plan

Regenerate the models with Blender, re-import them in Godot, run the tests, and check a ride. To roll back, revert the commit: the model names didn't change, so old `.glb` files work with the old world script.
