# Proposal

## Why

`world-visual-overhaul` rebuilt the scenery as smooth, textured models with baked AO, but it left the rider and bike out of scope. They are still flat-shaded primitives: ico-sphere heads, stick limbs, a helmet whose vents read as a propeller, glasses made of one slab. In the far view the rider is the focus of the screen, so the mismatch with the new world is now the most visible flaw. Product shots in `~/Downloads/cycle-refs` (classic and aero helmets, shield sunglasses, road shoes) and the Zwift HUD shots give the target.

## What Changes

- **BREAKING (visual)**: The flat-shaded look of the rider, items and generic bike is dropped. They are rebuilt smooth-shaded, with weighted normals, baked vertex AO and grey detail textures (fabric weave, carbon weave, vent mesh, rubber), in the same finish as the world.
- **Items from the references**: `helmet_road` takes the classic helmet's long teardrop shell with deep front-to-back vent channels; `helmet_aero` takes the closed aero shell with side vent ports and a colour band; `glasses_sport` becomes a single shield lens with a mirrored tint and black arms; `shoes` gets a full shoe (upper, carbon sole, heel pad). References give shape, proportions and finish only: no logos, wordmarks or brand graphics are reproduced.
- **Items without references**: `helmet_urban`, `cap`, `beanie` and `glasses_round` are refreshed in the same finish so no faceted item remains.
- **Fixed helmet colourways** taken from the references: the road helmet matt black, the aero helmet white with a blue band. There is no helmet colour choice.
- **Rider body**: a smooth, slimmer, anatomical body with real hands, built on the same mesh2motion joint positions, so the existing rig and cycling clips still fit. It is re-rigged and re-animated with the existing scripts.
- **Generic bike**: a modern road bike (aero tubes, deep rims, integrated bars) with the same `Saddle`, `Bars`, `Crank`, `WheelFront` and `WheelRear` nodes, so the rider fit and spinning parts work unchanged.
- **Recolouring keeps working**: every recolourable surface stays a named material that `RiderRig.set_color` tints. Jersey patterns (hoops, stripe) become grey detail cells instead of replacing the albedo texture.
- Out of scope: a helmet colour picker, new item kinds, catalogue bikes, a rider LOD, and new My rider UI.

## Capabilities

### New Capabilities
<!-- none -->

### Modified Capabilities
- `rider-customisation`: adds a requirement that the rider, items and bike have the detailed, smooth finish of the world, that recolouring keeps that finish, and that helmets show fixed colourways.

## Impact

- `tools/make_models.py`: the rider, items and bike sections, and `finish()` and `group()` for the rider and bike path (smooth shading, detail UVs, AO bake). `tools/make_textures.py`: a small rider detail texture.
- `tools/rig_rider.py` and `tools/make_rider_anims.py` are re-run. `assets/source/rider_body.glb`, `assets/source/rider_rigged.glb`, `assets/models/rider.glb`, `assets/models/bike_generic.glb` and `assets/rider/*.glb` are regenerated.
- `scenes/rider_rig.gd`: `set_color` and `_pattern` keep the detail texture.
- `tests/test_models.gd`: triangle budgets for the rider, items and bike. `tests/test_rider.gd` and `tests/test_bikes.gd` must still pass unchanged.
- The rival and the My rider preview use the same `RiderRig`, so they change too.
- Draw calls: about one per material surface per rider, as today.
