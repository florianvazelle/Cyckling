# Proposal

## Why

The building models (house, barn, chalet, farmhouse, village houses, church, stone hut) have geometry faults that show
in the ride: see-through gables, slits under the eaves, floating chimneys, a roof gap on the hut, far models that jump
when a chunk turns near, and buildings floating over slopes. Evidence below was gathered with in-game shots of the
Chianti village at 26 416 m (High and Low), Blender checks of every `.glb` and a terrain sample of footprints.

## What Changes

Each issue, its evidence and the fix (all in `tools/make_models.py` unless noted):

1. **Flipped gables (back-face culled, see-through).** A ray check found inward-facing gable faces in house (−X end),
   farmhouse (−X), village_house (−X), village_house_2 (both ends), church (back, +Y) and in barn/house/farmhouse/
   village/church `_far`. `recalc_face_normals` cannot orient a lone triangle. Fix: a `panel()` helper winds flat
   polygons away from the model origin; all gables use it. After: 0 flipped faces in all 16 models.
2. **Slit at the eaves.** A dark line runs across every gable end at eaves height (shot `vil_high_v0`, `v2`): the
   wall's bevel cuts its top edge back, leaving a slot under the gable. Fix: near gables start the bevel width lower.
3. **Floating chimneys.** Chimney feet sat above the roof on its low side: house 0.25 m, farmhouse 0.27 m,
   village_house 0.7 m. Fix: chimneys extend down into the roof space (same top).
4. **Stone hut roof gap.** The flat-topped walls left a 0.3 m gap under the front of the single-pitch roof and poked
   through it at the back; the far roof was one one-sided quad. Fix: walls slope with the roof; near and far share it.
5. **Far model pops.** farmhouse_far was centred 1 m off the near model (x −8.3..8.3 vs −7.3..9.3); chalet_far lost
   the deep 1 m eaves. Fix: `shell()` takes an X offset and an overhang.
6. **Buildings float on slopes.** Placed by the ground height at their centre; footprint corners float by a median
   0.6 m (house) to 1.2 m (farmhouse), p90 2.4–4 m. Fix: walls/plinths and far shells reach 2 m below their origin.
7. **Doors float or z-fight.** Doors started 0.3 m up (chalet, farmhouse, church have no plinth under them), and on the
   village houses the door face was coplanar with the plinth face. Fix: doors start at the ground and stand 1 cm
   proud of 0.05 m plinths.
8. **Balconies detached.** village_house_2's balcony stood 0.1 m off the wall and cut through the first-floor windows;
   the chalet's 0.05 m off. Fix: moved against the wall, below the sills.
9. **Scale against the rider.** Scattered buildings got the props' random 0.8–1.3 scale (doors 1.8–3.0 m). Fix:
   `Scenery.BUILDINGS` keep their modelled size (`scenes/free_ride_world.gd`).

Checked and fine: UVs inside the atlas (existing test), no shadow acne visible in the shots, Low draw calls unchanged.

## Capabilities

### New Capabilities

### Modified Capabilities
- `world-scenery`: the Buildings requirement gains closed, grounded geometry and far models that match.

## Impact

`tools/make_models.py`, the 16 building `.glb` files, `scripts/scenery.gd`, `scenes/free_ride_world.gd`,
`tests/test_models.gd`. No draw-call or budget change.
