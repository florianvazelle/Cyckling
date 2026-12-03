# Design

## Context

`trainer-connection` provides simulation mode and grade difficulty, and `app-foundation` records positions and exports FIT. See proposal.md for motivation and the specs for behavior. The renderer is GL Compatibility, so the world must stay light for the web and Android.

## Goals / Non-Goals

**Goals:**
- Route maths (parse, resample, smooth, grade, project) is pure and unit-tested.
- The world streams in chunks, so route length doesn't matter.
- The free ride reuses the ride screen for Start/Pause/Finish/Save/Export instead of duplicating it.

**Non-Goals:**
- Real terrain or buildings from elevation/OSM data, other riders, video.

## Decisions

### Route model
`Route` (RefCounted) holds arrays sampled every 10 m: `lat`, `lon`, `ele` (smoothed), `grade`, `pos` (Vector3 in local metres), plus `name`, `distance`, `ascent`, `has_elevation`. Building it:
1. Parse `trkpt`/`rtept` with `XMLParser` (lat, lon, optional `ele`).
2. Fill missing elevation from the nearest point that has one; if none has it, flat and `has_elevation = false`.
3. Cumulative haversine distance, resample every 10 m by linear interpolation.
4. Smooth elevation with a centred moving average over 9 samples (90 m), grade from consecutive samples, clamp ±25 %.
5. Project to metres with an equirectangular projection around the start (x east, -z north, y = elevation minus start elevation).
Ascent is the sum of positive smoothed elevation steps.

### Route library
Bundled routes are `res://data/routes/*.gpx`, made with BRouter (fastbike profile), names set in the file, with an OpenStreetMap/SRTM credit comment. Imported routes are copied to `user://routes/<id>.gpx`, with `user://routes/index.json` caching name, distance, ascent and the elevation flag. Import comes from a native file dialog on desktop, or from a hidden `<input type=file>` through JavaScriptBridge on the web.

### Physics
`RidePhysics.step(v, power, mass, grade, dt)` integrates `m·dv/dt = P/max(v, 1) − F_resistance`, with an extra 1.5 kg of rotating-mass equivalent. The 1 m/s floor stops the drive force exploding from a standstill. Clamped to 0..25 m/s. The flat steady-speed function stays for power-only speed on the ride screen.

### World
`FreeRideWorld` (Node3D scene) owns the route, the rider distance and the physics:
- Each frame: `power` from `Trainer.live_values()`, `step` the speed, advance distance, `Trainer.set_road_grade(grade at distance)`, push `{speed, lat, lon, alt}` to the recorder after the trainer service (its `_process` runs later in the tree, so its speed wins).
- Road chunks of 50 samples (500 m): an `ArrayMesh` road strip (6 m wide) and a ground strip (±80 m) following the road height. Props from `assets/models/*.glb` (built by `tools/make_models.py` in Blender) are placed with a `MultiMeshInstance3D` per model per chunk, seeded by chunk index so they don't move between visits. Chunks within −1 to +3 of the rider's chunk are kept.
- Camera behind and above the rider, looking along the road. Procedural sky, directional light, distance fog.
- The HUD is the existing ride screen (Start/Pause/Lap/Finish/summary) plus a route panel (distance done/left, grade, altitude) and an `ElevationProfile` control.
- At the end of the route the world calls `finish_ride("Route complete.")` on the ride screen.

### GPX export
`GpxWriter.encode(ride)` writes GPX 1.1 with `trkpt` lat/lon, `ele`, ISO `time`, and a Garmin TrackPointExtension (`hr`, `cad`) plus `power`. `ActivityExport.deliver` gains a format argument. Rides with any non-null `lat` get an "Export .gpx" button.

## Risks / Trade-offs

- [Web performance of the 3D world] → Few chunks, MultiMesh props, no shadows, fog to hide chunk edges. Checked by loading the web build in Chromium (software GL, so only a lower bound).
- [Simplified world height (ground strip only)] → It matches the stylized option chosen during exploration; real terrain is a later change.
- [Grade noise from GPS elevation] → 90 m smoothing plus clamp. BRouter elevation is SRTM-based and already filtered.
