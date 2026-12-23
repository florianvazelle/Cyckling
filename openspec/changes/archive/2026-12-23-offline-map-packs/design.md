# Design

## Context

See proposal.md for the why. What exists today:

- **`Route`** (`scripts/route.gd`) is the plan's "prototype GDScript" and its `RouteProfile`:
  - parses a GPX;
  - resamples it every 10 m;
  - smooths the elevation over 9 samples and clamps the grade to ±25 %;
  - keeps lat/lon for every sample;
  - when no point has elevation, sets everything to 0 and `has_elevation = false`.
- **`RouteLibrary`** re-parses the GPX on every `load_route`. Imports are summarised in `user://routes/index.json`.
- **`Terrain.height(route, areas, i, offset)`** returns the ground relative to the road:
  - 0 up to the shoulder (3.6 m), then a ditch down to 4.5 m;
  - from 6 m, simplex hills that reach full height at 30 m and grow with distance past 90 m, out to 400 m;
  - clamped below any other part of the route within 20 m.
- **`free_ride_world.gd`** builds terrain chunks on the main thread: some at load behind the loading bar, then one chunk at a time while riding.
- **`FilePicker`** has `open_text` and `open_bytes`. **`ZIPReader`** and `ZIPPacker` are built into Godot 4.
- **`native/ble`** is an existing Rust crate built with `cargo` from the Justfile. The flake's devShell has no Rust toolchain.

## Goals / Non-Goals

**Goals:**
- A pack format that stage 3 (random route) can use without changing it: the roads and towns are already in it.
- A GPX, imported or bundled, rides on real terrain with smooth grades and no floating road.
- Know the real size of the France pack.

**Non-Goals:**
- Moving `Route`, `Terrain` or `RouteLibrary` into an `addons/` folder, or renaming them after the plan's modules (`RouteProfile`, `TerrainStreamer`, `RideLibrary`, `RideSession`). That waits for stage 3, when `RoutePlanner` gives the addon a real boundary. Today it would only move code.
- Streaming heights while riding (stage 3, where the route grows as you ride).
- Reading roads or towns in the game.

## Decisions

### Pack layout: one ZIP entry per heights tile
```
manifest.json
heights/N45E006.bin   one per 1°x1° tile within 500 m of the pack's roads, when it has land
roads.bin
towns.bin
```
The plan names a single `hauteurs.bin`. `ZIPReader.read_file` returns a whole entry in memory, so a single 50–150 MB entry would load all of France to ride 40 km. With one entry per tile, a ride reads only the 1 to 4 tiles it crosses. Names are in English, like the code; the mapping is hauteurs → heights, villes → towns. ZIP deflate does the compression. Alternative: zstd per tile in a stored ZIP. It compresses better, but adds a decoder path for little gain; we measure first (task 2.6).

### Heights tile encoding
- **Header (little-endian):** magic `RPH1`, `u16` width, `u16` height. The rows then follow, north to south.
- **Values:** each value is an `i16` delta from the previous value in its row, which makes them cheap to deflate. The first value of each row is a delta from the first value of the row above.
- **Grid:** GLO-90 is 1200×1200 per tile at the equator, with fewer columns at high latitudes (600 from 50°N to 60°N in France's north). The width is stored in the header, so no table is needed.
- **Sampling:** bilinear.
- **Sea and no-data** are stored as 0 m.

### roads.bin and towns.bin
Written by the builder, versioned by `manifest.format`, and read only by tests and stage 3.
- **roads.bin:**
  - nodes are `i32` microdegrees, delta-coded;
  - each way has a `u8` class (primary, secondary, tertiary, unclassified, residential, service, track, path, cycleway) and `u8` flags (oneway, bridge, tunnel, paved), then its node indices.
  - Only junctions and simplified shape points are kept, using Douglas–Peucker with a 5 m tolerance.
- **towns.bin:** name, lat, lon and population for `place=city|town|village`.
- The exact byte layout lives in `native/ridepack/FORMAT.md`, the single source for both sides.

### manifest.json
```json
{"format": 1, "name": "Haute-Savoie", "bounds": [45.68, 5.80, 46.42, 7.05],
 "tiles": ["N45E005", "N45E006", "N46E006"],
 "credits": ["© OpenStreetMap contributors (ODbL)", "Copernicus DEM GLO-90 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA"],
 "built": "2026-12-23"}
```
The game supports `format <= 1`.

### Builder: `native/ridepack`, a Rust binary
- **Usage:** `ridepack build --osm <file.osm.pbf | url> --name <name> --out <file.ridepack>`, plus `--departement 74` or `--france` as shortcuts for the extract URLs (openstreetmap.fr extracts per département, Geofabrik for France).
- **Bounds** come from the PBF header. The GLO-90 tiles are fetched from the public AWS bucket (`copernicus-dem-90m`, COG GeoTIFF, float32).
- **Downloads** are cached under `~/.cache/ridepack`.
- **Crates:** `osmpbf`, `tiff`, `zip`, `ureq`, `serde_json`.
- **Toolchain:** Rust is added to the flake devShell (`rustc`, `cargo`). A `just ridepack *args` recipe runs it.
- **Alternative:** a Python script with GDAL and osmium. It was rejected because the plan names Rust for people building other countries: one static binary, no GDAL install.

### Game side: `RidePacks` (`scripts/ride_packs.gd`, static, like `RouteLibrary`)
- `list()`, `import(path) -> {ok, message}`, `delete(id)`, `credits() -> Array`.
- `height_at(lat, lon) -> float` (NAN when no pack has the tile) and `load_tiles(route) -> bool`.
- **Import:**
  1. open the source with `ZIPReader`;
  2. run all the checks: manifest, format, names of the form `heights/[NS]\d\d[EW]\d\d\d.bin`, and each tile's header against its size;
  3. only then copy the file with `DirAccess.copy_absolute` into `user://packs/<id>.ridepack`.
  - A ZIP is never extracted, so names in it never become paths.
  - On desktop the picker gives a path, so the copy streams. `open_bytes` is not used, since it would hold the whole pack in memory.
- **Tile lookup:** tiles are named by lat/lon, so whichever installed pack holds a tile serves it. Two neighbouring département packs cover a route across their border.
- **Cache:** decoded tiles are cached as `PackedInt32Array` absolute heights, keyed by tile name. The cache is cleared when packs change.

### Elevation fill at load, not at import
- `RouteLibrary.load_route` calls `RidePacks.load_tiles(route_bbox)`. Then `Route.from_points` is given a height source (a Callable), used when `_fill_elevation` finds no elevation.
- A route filled from the pack gets `elevation_source = "pack"` and a wider smoothing window (`SMOOTH_HALF_WINDOW_PACK = 20`, about 410 m: on the Lac d'Annecy loop this keeps grade changes between 10 m samples under 3 %, against 4.8 % at 210 m, with 499 m of climbing against 543 m from SRTM), because 90 m grid heights sampled along a road on a valley side are noisy.
- The import message and the list summary use the same path, so the summary's `ascent` is right at import.
- The summary also stores `start: [lat, lon]` and `real_terrain` (whether a pack covers the start). `list()` recomputes `real_terrain` live from `start`, so installing or deleting a pack updates the list. Old index entries without `start` show no tag until the route is imported again.

### Real ground in `Terrain.height`
When the route has pack heights (`route.ground_offset` is not empty):
- `real(i, offset) = height_at(point(i, offset)) - route.ele[i] - ground_offset[i]`.
- `ground_offset[i]` is `height_at(road i) - ele[i]`, smoothed along the route over about ±500 m with a box filter, then forced so the ground meets the road. This is the "terrain fitted to the road".
- The result is `lerp(procedural, real + detail, smoothstep(HILLS, FULL, reach))`:
  - `detail` is the existing noise scaled to ±3 m;
  - the shoulder and the ditch are untouched;
  - the other-road clamp still applies after the blend.
- Where `height_at` returns NAN (no tile), the procedural value is used. Coverage is blended per sample over 200 m, so leaving a pack has no step.
- The point's lat/lon comes from `Scenery.point` (local metres) converted back with the route's own `metres_per_degree` and `cos_lat`.
- Area choice (`Areas`) keeps using the route's elevation, so it already sees real climbs.

### No threads in this stage
All tiles a route touches are decoded while the ride loads, behind the existing loading bar: a tile is a 2.9 MB inflate plus a delta pass. The ride itself only does bilinear lookups. The plan's "separate thread" is needed only when the route grows while riding (stage 3).

### UI
- **Routes screen:** an "Import map pack" button beside "Import GPX", hidden on web (`OS.has_feature("web")`).
- **"Map packs" section:** each pack's name and size, with a delete button that asks first.
- **Route rows:** a route on real terrain gets "real terrain" in its detail line.
- **Credits:** pack credits go after the bundled routes credit, at the end of the routes list rather than fixed below it (four lines left room for one row at 800×480), and in a "Maps" section on the credits screen.
- **Canvas:** the design canvas routes board gets the new button, section and tag.

### Built during apply
- **Tiles:** a pack holds the tiles within 500 m of its roads, not every tile in its bounds. The bounds of France reach into England, Germany and Italy.
- **Copernicus grid:** tiles are pixel-is-point (`GTRasterTypeGeoKey` = 2), so the first pixel's centre is the tile's north-west corner, as FORMAT.md expects. The builder reads the raster type and refuses a tile that doesn't line up.
- **Départements:** `--departement` takes the openstreetmap.fr extract name (`haute_savoie`) and finds its region folder by reading the listing, so there is no table of 96 numbers to keep up to date.
- **Bench:** `--packs=<dir>` rides with the packs in that folder (none by default, so runs compare), and `--route` also takes the path of a `.gpx` file (`RouteLibrary.load_file`).

### Measured (23 Dec 2026, Intel HD 530 machine)
| Pack | Size | Heights | Roads | Towns | Build |
|---|---|---|---|---|---|
| Haute-Savoie | 11.8 MB | 7.6 MB (6 tiles) | 4.1 MB | 0.01 MB | 16 s, 195 MB of memory |
| France | 340.2 MB | 78.4 MB | 261.1 MB (32.4 M nodes, 9.8 M ways) | 0.64 MB | 13 min 44 s, 7.6 GB of memory |
| France without tracks and paths | 233.7 MB | 76.9 MB | 156.1 MB | 0.64 MB | |

- France sits inside the plan's 150–450 MB estimate, but roads, not heights, are three quarters of it.
- For Android (stage 4), leaving out tracks and paths saves 106 MB. A smaller road encoding would save more: nodes are fixed 4-byte deltas, which varints would roughly halve before deflate. A regional split is not needed for size alone. Stage 4 decides.
- In the game:
  - importing the France pack takes 1.3 s, including the 98 tile header checks;
  - loading Mont Ventoux on it takes 0.24 s, tiles included;
  - Lac d'Annecy with the Haute-Savoie pack loads 0.3–0.6 s slower (of about 4.6 s) and rides at the same frame rate and draw calls (`just bench low`).

## Risks / Trade-offs

- **[France too heavy for Android]** Measured above: 340 MB, or 234 MB without tracks. The format already allows a pack per region or département, and tracks can be left out with a builder flag. Bundling France is not part of this change.
- **[90 m relief too smooth near the road]** The procedural banks and cuts stay within 30 m, plus ±3 m of detail beyond.
- **[Wrong grade from pack heights]** Wider smoothing (about 410 m) and the existing ±25 % clamp. On hairpins a 90 m grid can't follow the road. Lac d'Annecy's climb above Veyrier reads 40–48 % from the pack and from the bundled GPX's own SRTM alike, and both hit the 25 % clamp there. A slope limit on the elevation profile would fix both; it is left for later.
- **[Bridges and tunnels for a GPX without elevation]** The pack heights follow the valley floor or the mountain. This is accepted in this stage: GPX files from routers almost always carry elevation, which is used as is. It is fixed in stage 3 by matching the trace to `roads.bin` bridge and tunnel ways and drawing a straight line across them.
- **[GPX elevation off from the pack]** `ground_offset` fits the ground to the road; the road itself always follows the GPX.
- **[Damaged or trapped pack]** The ZIP is never extracted. Names are matched against a fixed pattern, and each tile is checked against its header before decoding.
- **[`tiff` crate and COG predictor 3 (floating point)]** If decoding fails, fall back to reading the COG through GDAL in the builder. The builder only, never the game.
- **[Copernicus licence]** GLO-90 allows free redistribution with the credit, which every manifest carries. Paid DLC still needs a lawyer's check (the plan's open question). That does not block this change.

## Migration Plan

Nothing to migrate: with no pack installed, everything behaves as today. Old `index.json` entries keep working and only miss the "real terrain" tag.

## Open Questions

- Free or paid DLC, and which small area for web: both are still open in the plan. They don't change this change.

### Far ground (added after the first review)

The 400 m strip alone left the real mountains out of sight: beside Lac d'Annecy the rider saw flat land and one procedural peak. `FarGround` fills the rest of the view up to the camera's far plane with world-aligned square tiles (1.5 km, a vertex every 60 m) of pack heights, built with the terrain material so fog and the far-plane fade apply.

- **Meeting the strip**: tiles sink 40 m below the real ground within 50 m of any part of the route and rise back to it by 90 m (`Terrain.NEAR`), using the distance to route samples splatted onto the tile's vertices. Past 90 m the strip itself dives 40 m under the tiles. The strip's columns grow 50–180 m apart past 90 m, and on stacked hairpins (Veyrier, 33.8 km) a quad fanned from one leg spanned the next leg with real hillside at both corners, passing 3–6 m over its road and the rider. The tiles sink near every leg, not only the one they were built from, so they don't have that problem. A 35° bank cap was tried first and changed nothing.
- **Height base**: a pack height becomes local y through the same per-sample shift as the strip (`Terrain.real_base`), taken at the nearest route sample to points on a 500 m lattice and blended between them, so neighbouring tiles share edges with no crack.
- **Edge fade**: the strip's fade into the horizon colour is scaled by `1 − cover`, so it is off where the far ground carries on and unchanged elsewhere.
- **Measured** (Haute-Savoie pack, Lac d'Annecy): Low bench 110 draw calls against 107 and 156 fps against 163; a tile builds in 9 ms (median), 39 ms at worst, once every 1.5 km of riding.
- **Not done**: the lake is real ground at its surface height, not water; the scene's fog (density 0.0012) washes the mountains out beyond about 1 km, as it did the procedural peaks.
