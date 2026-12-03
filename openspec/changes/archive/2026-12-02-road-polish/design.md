# Design

## Context

`FreeRideWorld._build_chunk` (`scenes/free_ride_world.gd`) builds each 500 m chunk with two `SurfaceTool`s: the road (one 6 m quad per 10 m sample, 5 cm up) and the ground (columns at ±3, ±12, ±90 m). `_strip` emits separate triangles per quad, and `generate_normals()` then gives each quad its own normals, which causes the facets. The lateral offset comes from `Scenery.point`, a plain perpendicular from the neighbouring samples, with no limit. Materials are flat `StandardMaterial3D` colours with back-face culling. Scenery is seeded per chunk, and `test_models.gd` budgets triangles per chunk.

## Goals / Non-Goals

**Goals:**
- All of it fits in the existing chunk builder: no new node types, no shader files, no per-frame cost.
- The clamp is a pure function on `Route`, so it can be tested headless.

**Non-Goals:**
- Changing `route.pos` or anything the physics, recorder or HUD read.
- A custom shader. `StandardMaterial3D` with a texture covers it, which keeps it working on the web (Compatibility renderer).

## Decisions

**Indexed strips for smooth normals.** `_strip` stops emitting loose triangles. The road and ground are each built as a grid: one vertex per (sample, column), with indices for the quads, then `generate_normals()`. Shared vertices average their normals, so the facets go. The chunk's last row repeats the next chunk's first sample. Its normals use only one side, which can leave a faint seam every 500 m. Accepted: chunks overlap by one sample already, and a seam every 500 m is far less visible than one every 10 m. Alternative: compute normals analytically from the route tangent. Rejected as more code for the same result.

**Clamped edge offset.** `Scenery.edge(route, i, offset)` places the point across the corner's bisector (the sum of the two unit segment directions), not across the chord `pos[i+1] - pos[i-1]` that `point` uses. With unequal segments around a sharp corner, the chord put the inner point on the wrong side of the short segment. On the inner side the offset is limited to `max(0.3, 0.5 * min(L1, L2) / tan(turn / 2))`. Each corner may use half its shorter segment, and on gentle bends this equals the turn radius. The outer side is not touched. On the 10 m generated road, `edge` stays within 2 cm of `point`. The road and its edge lines use `edge`. Ground columns at ±3 m use it too, so the ground meets the road. The ±12 and ±90 m columns keep `point`. Alternative: smooth the route line in XZ. Rejected, the route data stays untouched.

**Per-quad diagonal.** Even unfolded, a quad at a sharp corner can be concave, so one of its diagonals gives a triangle facing down. `Scenery.diagonal(a0, b0, a1, b1)` picks the diagonal that keeps both triangles facing up (or reports a fold). The grid builder uses it, and so does the hairpin test.

**Markings as extra thin strips.** Three strips in a third `SurfaceTool`, 0.12 m wide, 1 cm above the asphalt, at the clamped edges minus 0.2 m and at 0. The centre line is dashed by emitting only every other 10 m sample pair, which needs no texture. It has one white unshaded-off material (lit, so it is dark at night outside the headlight, as the spec asks). Alternative: paint the lines into the road texture. Rejected: lines on a 6 m-wide texture shimmer at distance without anisotropic filtering, and dashes along a variable-length road need V-coordinates to line up across chunks anyway.

**UVs and asphalt.** Road U goes 0→1 across the width and V is `i * step / width`, so texels are square and continuous across chunks because V comes from the sample index. The material takes a small grey asphalt texture, either a `NoiseTexture2D` (built at runtime, no asset file) or a 128 px tileable PNG, with mipmaps and anisotropic filtering on. A `NoiseTexture2D` (128 px, seamless, 0.8–1.0 grey ramp) is built once and shared by every chunk. `ROAD_COLOR` is the albedo tint, lightened to a neutral 0.3 grey.

**Triangle budget.** The road gains 3 × 2 triangles per sample (×50 = 300 per chunk, about half for the dashed line). This is small next to the props. `test_chunk_within_budget` gets the road and markings added to its count.

## Risks / Trade-offs

- [Clamp makes the inner edge of a hairpin visibly narrow] → It is correct for a real hairpin, and much better than a folded strip. The rider rides the centre line anyway.
- [Noise estimate of the radius on noisy GPX] → Use the heading over samples i-1..i+1 (20 m), and clamp the minimum to 0.3 m so the road never vanishes. A route test with an artificial 2 m hairpin covers it.
- [Z-fighting of lines on Low preset's shorter depth range] → 1 cm lift plus the existing 5 cm road lift. If it still flickers on the web, raise the lines to 2 cm.
- [`french-areas` also edits `_build_chunk`] → Apply this change first; the areas change then builds on the indexed grid.
