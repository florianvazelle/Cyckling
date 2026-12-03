# Proposal

## Why

The road is what the rider looks at for the whole ride, and today it is one flat grey strip with no markings. It shows a facet every 10 m on turns and slopes, and on tight GPX corners its inner edge can fold over itself. Making it read as a real road is cheap, and it doesn't touch the route data, the physics or the recording.

## What Changes

- **Road markings**: a white line along each edge and a dashed white centre line, drawn as thin strips just above the asphalt.
- **Asphalt look**: the road gets UVs (across the width, and along it by distance) and a light asphalt tint with a little grain, in place of the flat `ROAD_COLOR`.
- **Smooth shading**: road and ground share their vertices between samples, so their normals are smooth. There are no visible creases every 10 m on bends and grade changes.
- **No folded corners**: on a corner tighter than the road's half-width, the inner edge stops at the turn's centre instead of crossing over to the other side. Markings follow the same clamped edge.
- **Readable at night**: lines stay visible in the headlight and do not glow.
- Out of scope: smoothing the route line itself, banking, kerbs, road wear or potholes, different road types, and anything outside the road edges (covered by the separate `french-areas` change).

## Capabilities

### New Capabilities
- None.

### Modified Capabilities
- `free-ride`: adds requirements for how the road surface looks (markings, asphalt, smooth shading, no folded corners). The existing "Stylized world and route display" requirement is unchanged.

## Impact

- `scenes/free_ride_world.gd`: `_build_chunk`, `_strip`, `_vertex` and `_mesh_instance` build the road with UVs, shared vertices and the marking strips. `ROAD_COLOR` becomes the asphalt material.
- `scripts/scenery.gd`: `Scenery.point` gets a clamped variant for the road edge, so tests can check it without a scene.
- One small asphalt texture in `assets/` (or a procedural `NoiseTexture2D`, no file).
- Tests in `tests/test_models.gd` (or `tests/test_routes.gd`): the inner edge never crosses the centre line on a hairpin route.
- No change to `Route`, recording, export, the trainer or the HUD. `french-areas` will touch the same `_build_chunk` for the ground, so apply this change first.
