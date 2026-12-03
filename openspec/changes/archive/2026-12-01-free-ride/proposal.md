# Proposal

## Why

Riders want to ride real roads, such as a famous climb or their usual loop, and feel the gradient through the trainer. Without accounts or a network, the route has to come from a GPX file: shipped with the app, or brought in by the rider.

## What Changes

- Route library: 3–5 bundled routes (flat loop, rolling, a famous climb) made from OpenStreetMap data with elevation (BRouter export, ODbL credited), and GPX import from a local file.
- Route processing: resample along distance, smooth elevation, compute grade (clamped), project coordinates to a local 3D space. Routes without elevation are imported as flat with a warning.
- Riding: speed computed from power, total weight (rider + bike), grade, drag and rolling resistance. The trainer receives the grade in simulation mode, scaled by the grade difficulty setting. Power-only devices still move the rider at the right speed.
- Stylized low-poly world: road built in chunks around the rider, ground strip following the road height, scattered props (trees, houses, fences) made in Blender. Route progress and elevation profile in the HUD.
- Recording uses real coordinates and altitude, so the FIT file has a map. Free rides can also be exported as `.gpx`.
- Out of scope: real terrain from elevation data or OSM buildings (option B, possible later change), other riders or ghosts, filmed video.

## Capabilities

### New Capabilities
- `route-library`: bundled routes, GPX import, elevation handling and the processed route (distance, grade, coordinates).
- `free-ride`: riding a route: speed physics, simulation commands to the trainer, rider position, the rendered world and the route HUD.

### Modified Capabilities
- `activity-export`: add GPX export for rides that have positions. Requires `app-foundation` to be archived first so this spec exists.

## Dependencies

- **Depends on:** `app-foundation` (profile weights, recorder positions, `activity-export`), `trainer-connection` (simulation mode, simulated trainer for testing).
- **Unlocks:** `audio-music` (ambient and ride sound hook into the world).
- **Independent of:** `structured-workouts`.

## Impact

- 3D scenes, road mesh generation and chunk streaming. The most demanding part for the web and Android renderers.
- Asset pipeline from Blender (needs the Blender MCP connected), with the low-poly models exported to glTF.
- Bundled GPX files and their attribution in the app's credits.
