# Design

## Context

- Packs (`native/ridepack/FORMAT.md`, format 1) hold one `roads.bin` for the whole area: nodes delta-coded from the previous node, so nothing can be read without reading from byte 0. France's is about 500 MB unzipped. The game reads only `manifest.json` and heights (`scripts/ride_packs.gd`). `towns.bin` already holds place kind and population.
- `Route.from_points(points, name, heights)` builds a rideable route from lat/lon points. `Route.from_gpx` with `RidePacks.height_at` already fills a GPX with no elevation from the pack, each time it loads (`route-library` "Missing elevation").
- `native/ble` is a godot-rust GDExtension (`NativeBle`), built for Linux, Windows and macOS only (`.github/workflows/native.yml`, `bin/roulibrr_ble.gdextension`). Android BLE goes through the Java plugin in `native/android-ble`, so no Rust ran on Android before this change.
- The workout editor (`scenes/workout_editor.gd`) sets the editor patterns: open from the list screen, Save always visible, ask before Back discards changes, and fit 593×356.

## Goals / Non-Goals

**Goals:**
- Read only what the current view needs: the big-road graph once, at most four road tiles at a time.
- Keep routing in Rust, not GDScript, so a leg is found in under 2 s on a phone.
- Keep the Bluetooth crate untouched: routing gets its own crate.
- Store a drawn route the way imported GPX routes are stored, so the ride, history and export paths stay unchanged.

**Non-Goals:**
- Turn-by-turn directions, or route import/export other than through the library.
- Showing the road network in the 3D world (the world still renders only the route's road).
- Routing on web, or on format 1 packs.

## Decisions

### Pack format 2: big-road graph plus tiled graphs
Entries: `roads/coarse.bin` (classes 0–1 of the whole area), `roads/<tile>.bin` (all classes in one 1°×1° tile), and `shade/<tile>.bin` (`RPS1`: 256×256 raw grey levels per heights tile, deflated by the ZIP like every entry, so no PNG encoder is needed on either side). `roads.bin` is removed. The manifest gains `road_tiles` (the names) beside `tiles`. The encoder and decoder live in `native/ridepack/src/graph.rs`, which has no dependencies; the router crate includes that file with `#[path]`, so the two sides can't drift apart.

Each graph file is self-contained: a node table with coordinates delta-coded from the previous node *within the file*, then edges between junction nodes only (`from`, `to`, class, flags, shape points). Intermediate shape points are not graph nodes, which shrinks the search several times.

The graph files (magic `RPG2`) are compact: LEB128 varints, signed values zigzag-coded. Nodes are (lat, lon) deltas in microdegrees; each edge header is `from` as a delta from the previous edge's `from`, `to` as a delta from `from`, one byte class | flags << 4, and the shape point count; all headers come first, then all shapes as deltas starting from the `from` node. Headers-then-shapes deflates about 2–3% smaller than interleaving them (Paris tile 5.95 against 6.06 MB). Edge lengths are not stored: the decoder recomputes them from the from node, shape and to node with the same haversine sum the builder used, so routing results are unchanged and no bytes go to a value the points already give. Microdegrees stay; rounding to 1e-5° (1.1 m) was measured but not chosen. Measured against the first layout (fixed `i32` deltas, `u32` indices, stored `f32` length): the Paris tile went from 20.3 to 7.7 MB raw and 11.4 to 6.0 MB deflated, about 45% less in the pack.

Roads are cut at tile edges, with the cut point written to both tiles at identical microdegree coordinates. When the router loads several tiles, it joins nodes by exact `(lat, lon)` key. Coarse and fine graphs share the junction coordinates of big roads, so legs from either layer join exactly.

*Alternatives:* convert format 1 at import in GDScript (minutes on 500 MB, and doubles storage); stream format 1 in Rust (still reads 500 MB for any query). Shading built on device from heights: decoding 100 tiles of 1200² samples costs about 580 MB. Shipping it pre-made costs about 3 MB in the pack.

### Routing in Rust, in its own GDExtension
`RoadRouter` (RefCounted) is the only class of a new crate, `native/router` (library `roulibrr_router`, `bin/roulibrr_router.gdextension`). It depends on `godot` alone, so it builds for Android without the Bluetooth crate's btleplug and tokio, and `native/ble` stays as it was. GDScript reads entry bytes with `ZIPReader` and hands them over, so the crate needs no ZIP dependency. API:
- `load_coarse(bytes)`, `load_tile(name, bytes)`, `drop_tile(name)`, `loaded_tiles()`; loaded tiles are merged into one graph (nodes joined by position) the first time they're searched;
- `snap(lat, lon, fine) -> PackedFloat64Array [lat, lon]`, empty when there's no road;
- `route(lat1, lon1, lat2, lon2, fine, max_m) -> {points: PackedFloat64Array [lat, lon, ...], error: "" | "no_road" | "too_far"}`; both ends are snapped, and a point in the middle of an edge is a start or end like a node;
- `lines(s, w, n, e, tol, fine, max_class) -> Array[PackedVector2Array]` per class, for drawing.

The search is A* over junctions with a haversine heuristic. Cost is length × class weight: trunk/primary 1.3, secondary and tertiary 1.0, unclassified and residential 1.1, cycleway 0.9, service 1.5, track 3, path 4, unpaved ×1.5. One-way roads only go forward. Heuristic weight 0.9 keeps it admissible against the cheapest class.

*Alternatives:* A* in GDScript (rejected by the user; it would also take seconds for a 300 km coarse leg). `RoadRouter` inside `native/ble` (first try): it meant gating btleplug off Android and a "BLE" library doing routing, so it moved to its own crate.

### Builds of the router crate
`native.yml` gets a `router` job: Linux, Windows, universal macOS, and Android (`cargo ndk -t arm64-v8a -t x86_64`, giving `libroulibrr_router.android.{arm64,x86_64}.so`). `build.yml` downloads `*roulibrr_router.*` into `bin/` beside the BLE libraries; the Nix package builds it with `rustPlatform` (source `native/`, since it includes `ridepack/src/graph.rs`); the AppImage copies it next to the binary. The Android preset stops excluding `bin/*`, so the `.gdextension` is exported.

### Level of detail
`RouteDraft` (scripts/route_draft.gd, tested without the screen) holds points and legs. When the view settles, a view of 3 square degrees or less (about a département) is fine mode: the road tiles it touches load (at most 9, usually 4 to 6) and others drop. Larger views are coarse mode. Counting tiles touched was tried first, but a wide map touches more than four tiles even when one fills it. Each leg stores `fine: bool` and its polyline, and is never re-routed on zoom. A coarse leg from a point more than 30 m off the big roads first routes fine, on that point's tile (loaded on demand, even in coarse mode), to its nearest big-road point, then coarse. A fine leg's tap must be in a loaded tile. Caps: 300 km by road for a coarse leg (bridge included), 200 km for a fine one.

### Map drawing
`RouteDrawMap` draws with the existing `UI` palette:
- shading textures for tiles in view (cached `ImageTexture`s, tinted down so roads stay on top);
- road lines from `RoadRouter.lines`, fetched when the view settles, projected to pixels once and cut into 8192-point draw calls (one much bigger call is dropped by the renderer). While the view moves they're redrawn with the transform from the fetched view;
- city labels, plus town labels in fine mode, from `towns.bin` decoded in `RidePacks`, biggest first, skipping any that would overlap;
- the drawn legs and points.

`lines` snaps points to a grid of about 2 px and gives each cell-to-cell segment once. Roads meet in the same cell, so there are no gaps, and the point count is bounded by the grid. Simplifying each edge or each chain of edges on its own left most of France's big-road length undrawn. What's drawn also depends on the metres per pixel: 400+ m primary only, 120+ all big roads, then tertiary, residential, service, and tracks and paths below 10 m. Legs still use every road of their level. All of France's big roads at once came to about 600,000 points, around 0.3 s a frame on the HD 530.

Projection is equirectangular with `cos(lat)` of the view centre, as `Route.position_at` already flattens the world.

### Storage of a drawn route
Saved like an import: a GPX with a `<trk>` of the joined leg polylines and no elevation, in `RouteLibrary.import_dir`. Its index entry gains `drawn: {points: [[lat, lon]...], legs: [{fine, count}]}`, so Edit restores points and leg polylines without re-routing. Elevation then comes from the pack on each load through the existing path. The ids use the prefix `drawn-`.

## Risks / Trade-offs

- [The coarse France graph or a dense tile (Paris) is larger or slower than assumed] → measured on the France build of 2026-12-24 (dev machine, Intel i5 with HD 530):
  - pack: 426 MB (heights 78.4, shading 3.4, big roads 20.0, road tiles 323.6 MB zipped), against about 340 MB for format 1;
  - `roads/coarse.bin`: 33 MB unzipped, read 245 ms plus decode 167 ms;
  - densest tile, Paris `N48E002`: 20 MB unzipped, read 143 ms plus load and merge 233 ms;
  - coarse legs: Lyon–Grenoble 110 km in 26 ms; Paris–Lyon refused as too far after a full search in 110 ms;
  - fine leg: Paris–Fontainebleau in 255 ms.

  Both entries are above the 30 MB and 15 MB first guesses, but every step stays far under the 2 s budget, so the tiles stay 1°. Phones are perhaps 5–10× slower. A grid index for `snap` (now a scan of every edge) is the first thing to add if legs feel slow there.
- [The router crate has never been built for Android: NDK, Godot loading, APK size] → it has no dependency but `godot`, and the CI job builds it. Loading it on a phone is still unverified (no NDK on the dev machine). If it fails to load, `RouteDraft.available()` is false and "New route" stays disabled; the rest of the app is unaffected.
- [Leg joins break where a road crosses a tile edge] → builder test: a road over 46° N yields the same cut point in both tiles; router test: a leg across two tiles.
- [France pack rebuild takes CI time and disk space] → the job and its cache already exist. The cache key follows the builder source, so the rebuild happens once.
- [Format 1 packs already downloaded can't draw] → the rebuild note is shown in the pack list and on the disabled "New route".

## Migration Plan

1. Ship the game reading formats 1 and 2. In the same release, the CI rebuilds the France pack as format 2 and attaches it.
2. Riders re-import the new pack. Installing it under the same name replaces the old one (existing import behaviour).
3. Rollback: an older game refuses format 2 packs with "needs a newer version", and its format 1 packs keep working.

## Open Questions

- Exact class weights: tune after riding a few drawn routes; this changes no spec.
- Shading image size per tile: 256 is blurry in the closest views (one pixel is about 430 m); 512 would quadruple its 3.4 MB.
- The 1-pixel seam between shading tiles (the edge rows have no neighbour to compare with).
