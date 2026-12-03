# Proposal

## Why

The ride world uses six very light models (40 to 680 triangles each: a rock is 40, a pine tree 56, the house 154). Up close they look like placeholders, and only six shapes repeat across every route, so the countryside soon looks the same. Moving to a "mid-poly" look, with more triangles for clearer shapes but still flat-shaded and stylized, and adding more kinds of scenery makes rides look better without needing textures or a new art pipeline.

## What Changes

- Rebuild the six current models in `tools/make_models.py` at mid-poly detail: `tree_pine`, `tree_round`, `house`, `rock`, `fence` and `cyclist`. Each keeps its name, size, footprint and facing, so placement in the world doesn't change.
  - Trees: layered, uneven foliage clumps and a tapered trunk with branches, instead of 3 cones or 3 icospheres.
  - House: bevelled walls, framed windows and door, roof with overhang and visible ridge, and a chimney cap.
  - Rock: a subdivided, noise-displaced boulder with a few small stones around it.
  - Fence: rounded posts and rails with some irregularity.
  - Cyclist: smoother body, head and limbs, a wheel with rim and tyre, spokes as a disc, crank and pedals, and shoes.
- Add 7 new scenery models made by the same script: `bush`, `tree_birch`, `hay_bale`, `barn`, `stone_wall`, `grass_tuft` and `km_marker` (a French-style kilometre stone at the roadside).
- Place the new models in the world with their own counts and distance ranges from the road (the `PROPS` table in `scenes/free_ride_world.gd`).
- Set a triangle budget for each model and for each chunk, so the world stays smooth on Android, and add a test that fails when a model goes over its budget.
- Keep the look: flat shading, plain coloured materials, no textures.

Out of scope: textures and UV maps, LODs, animated models (the cyclist pedalling), new biomes and time of day, graphics presets.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `free-ride`: the "Stylized world and route display" requirement changes from "scattered low-poly scenery" to mid-poly scenery with a minimum variety of kinds and a performance budget.

## Impact

- `tools/make_models.py`: the 6 model builds are reworked and 7 are added. It needs Blender to run (`blender --background --factory-startup --python tools/make_models.py -- assets/models`).
- `assets/models/*.glb` (+ `.import`): 6 files regenerated and 7 new.
- `scenes/free_ride_world.gd`: new entries in `PROPS`, plus placement rules for `km_marker` (along the road edge, facing the road) and `stone_wall` (runs along the road, like `fence`).
- `tests/`: a new `test_models.gd` with the triangle budgets.
- Overlap: the in-progress change `procedural-road-for-every-ride` (no artifacts yet) may also touch `free_ride_world.gd`. Whichever lands second has to merge the `PROPS` edits.
