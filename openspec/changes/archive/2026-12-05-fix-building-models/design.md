# Design

## Context

Buildings are built from primitives in `tools/make_models.py`, joined, and exported with a `_far` shell. Godot culls
back faces. The world places a building at the terrain height under its centre (`free_ride_world.gd`).

## Goals / Non-Goals

**Goals:** fix each fault in the proposal with the smallest change to the existing builders.

**Non-Goals:** new architecture or detail, rider and bike models (other owners), the shared `mesh()` normal recalc
(rider capsules and bike parts rely on it), placement by footprint.

## Decisions

- **`panel()` instead of changing `mesh()`.** Lone faces are wound away from the model origin. Changing `mesh()` for all
  open meshes would touch rider and bike geometry; buildings' flat ends are the only lone faces that matter here.
- **Footing in the models (2 m), not placement by the lowest corner.** Extending the plinth/ground-floor box and the far
  shell's box downward costs a few triangles and no GDScript; placing by the lowest corner would sink the uphill side
  and need per-kind footprints. 2 m covers the p90 of houses and huts; farmhouse p90 is 4 m, so the steepest spots
  still show a little float (see risks).
- **Gable `drop` = the wall's bevel width**, so the gable covers the bevel slot without overlapping the flat wall face
  (no z-fighting). Far shells have no bevel, so no drop.
- **Building scale:** `basis.orthonormalized()` keeps the existing random yaw and the RNG sequence, so every other
  prop stays where it was.

## Risks / Trade-offs

- On the steepest mountain/forest spots (ground falling more than 2 m across the footprint) a corner can still float.
- Thumbnails from `--thumbs` now include the footing, so buildings look taller there; in game it is underground.
