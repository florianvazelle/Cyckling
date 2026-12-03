# Design

## Context

After `road-polish`, `_build_chunk` builds each 500 m chunk (50 samples) with an indexed road grid, an indexed ground grid (columns at ±3, ±12, ±90 m, outer column on `_hill`), and one `MultiMesh` per prop kind from `Scenery.PROPS` (`[count, min offset, max offset]`), seeded by `hash([route.name, c])`. `GraphicsService.prop_count` scales counts by preset. `test_models.gd` checks per-model budgets, a 40 000-triangle chunk total, and at least 12 kinds per chunk. `Route.climbs()` gives `{start, end, gain}`, and `route.ele` gives elevation per 10 m sample. The HUD already has a contextual card row (climb, summit and sprint cards).

## Goals / Non-Goals

**Goals:**
- Areas are data plus one pure function. The world asks "which area is chunk c" and reads a table. No area-specific code paths beyond the placer kinds below.
- Reuse the chunk seeding, `MultiMesh` path and preset scaling unchanged.

**Non-Goals:**
- Per-sample area boundaries. Areas change on chunk boundaries (500 m), which is fine for 3–6 km stretches.
- Ground above the road. `_hill` stays below the road, because hairpins rely on it (see Risks).

## Decisions

**`Areas.along(route) -> Array[String]`, one area per chunk.** It is cached on the route like `climbs()`.
1. Mountain chunks: a chunk is mountain if its middle sample is inside a climb with `gain >= 150`, or `ele >= min(ele) + 400`. It is skipped when `has_elevation` is false.
2. The remaining runs of non-mountain chunks are cut into stretches of 6–12 chunks (3–6 km) with an RNG seeded by `hash(route.name)`. A leftover under 6 chunks joins the previous stretch. Each stretch picks from `[fields, forest, vineyard]`, excluding the previous stretch's area, which may be mountain.
3. Mountain runs shorter than 2 chunks are absorbed by their neighbour, so a short ramp doesn't flicker into mountain.

Alternative: random per ride, like sprints. Rejected: the user wants the route to decide, and a route should feel like a place.

**Area table in `Areas.DEFS`.** Each area holds a ground colour pair (near, far), a `hill` amplitude scale, an optional `bands` colour list (fields), and a `props` dict with the same `[count, min, max]` shape as today's `Scenery.PROPS`. `Scenery.PROPS` becomes `Areas.DEFS[area].props`, and `prop_count(name, preset)` gains an `area` argument. Today's mix moves almost unchanged into `fields` minus some trees, so the familiar look survives as one of the four.

**Blending.** If chunk c+1 has a different area, chunk c is the transition: each prop kind gets `count_a * (1 - t) + count_b * t` instances, with each instance's sample index drawn so that area b's props sit in the far half. Ground vertex colours lerp by sample from area a to b. Vertex colours need `vertex_color_use_as_albedo` on the ground material, which is cheap and adds no texture.

**Fields bands.** The ground's outer columns get colour per sample: bands 60–150 m long alternate between green, wheat gold and sunflower yellow. They come from the chunk RNG, so they are stable. Ground colour bands make the fields with no models at all.

**Two placer kinds besides scatter.**
- *Lines* (`plane_tree`, `poplar`): a fixed offset (±5.5 m), one every 12–15 m along a stretch of 100–300 m, on one or both sides. It uses the existing `ALONG_ROAD` basis code.
- *Rows* (`vine_row`): the model is an 8 m row along X. Rows are placed parallel to the road at offsets 9, 11.5, 14 … up to 60 m, each one following the road heading at its sample. It is the same as `ALONG_ROAD`, with a fixed offset list instead of a random one. On a tight bend, rows on the inside can overlap, which is acceptable at that distance.

**Distant peaks.** In mountain chunks, 3–5 instances of `peak` (a 180–380 m-tall (tuned down from 300–600 m, which walled in the view), about 150-triangle cone with a lighter, snow-free top) sit 600–1500 m from the road, on the chunk's RNG. The fog (`density 0.0012`) fades them to a silhouette. On Low (`far` 1200 m), they are placed within 1100 m. Their triangle count is trivial, but they enlarge the camera's far range, so they need a separate check on depth precision (see Risks).

**Hill shape.** `_hill(i, side)` multiplies its waves by the area's `hill` (fields 0.6, vineyard 1.2, forest 1.0, mountain 2.5, which gives deeper valleys) and lerps across transitions. It stays negative, so the road is always on top.

**HUD card.** `FreeRideWorld` compares `Areas.along(route)[chunk_of(distance)]` each tick and calls `_hud.show_area(name)` on a change, and once on the first pedal stroke. `ride_screen.gd` shows it in the climb-cards row for 5 s. `HudFormat.area_name(area)` returns the translated name.

**New models** (`tools/make_models.py`, budgets in `test_models.gd`): `vine_row` (≤ 300 triangles, 8 m), `plane_tree` (≤ 600, mottled trunk, wide crown), `poplar` (≤ 300, tall, narrow), `chalet` (≤ 1500), `stone_hut` (≤ 600), `peak` (≤ 200).

## Risks / Trade-offs

- [Vine rows and tree lines push a chunk past 40 000 triangles] → Each area gets its own `test_chunk_within_budget` case. Vine rows are the biggest item: 60 m ÷ 2.5 m spacing × 2 sides × 500 m ÷ 8 m ≈ 3000 rows. That is far too many, so rows run only up to 30 m on High and 18 m on Low, and every other row is skipped beyond 20 m. The test settles the final numbers.
- [The 12-kinds variety test assumes one mix] → It becomes "at least 8 kinds per area including the km stone". A forest is meant to be less varied than fields.
- [Mountains can't rise above the road] → Mood comes from deeper valleys plus peaks on the horizon. Cliffs need hairpin-aware terrain, and are a later change.
- [Peaks at 1500 m vs the camera's near plane on the web] → Keep `near` as is. If z-fighting shows on peaks, they can use `render_priority` or a separate unshaded material, since they are silhouettes anyway.
- [Area name on a GPX that is all one area] → Shown once at the start, then never. That's fine.
- [Depends on `road-polish`] → Vertex colours and the shared ground grid come from its task 2.1. Apply that change first.

## Implementation notes

- On small windows (`UI.is_compact`), the area name goes in the HUD message line for 5 s, as the camera view's name does, instead of a card. The card row already fills those windows: with the area card, the HUD would need 10 px more than an 800×480 window has. The sprint card alone already overflows by 3 px, which is left to `ride-hud-small-windows`.
- `make_models.py export()` now always applies the joined object's transforms. The game reads only the mesh, so a model joined into a scaled part (the new vine row) came out stretched.
