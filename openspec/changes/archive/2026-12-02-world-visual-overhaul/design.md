# Design

## Context

- **Renderer**: Godot 4.7 with `gl_compatibility` on every platform. The web build is WebGL2. SSAO, SSR, SDFGI, volumetric fog and decals are not available. The following are available: custom `sky` shaders, depth fog, directional shadows, `MultiMesh`, `Texture2DArray`, alpha scissor and tonemapping.
- **World build** (`scenes/free_ride_world.gd`): routes are sampled every 10 m. `_build_chunk(c)` builds each 500 m chunk (50 samples): one road grid, one hand-made line grid, one ground grid (columns at ±3, ±12 and ±90 m, with the outer column on the sine-based `_hill`, which is always below the road), and one `MultiMeshInstance3D` per prop kind from `Areas.DEFS[area].props`, seeded by `hash([route.name, c])`. Chunks `current-1 .. current+ahead` exist (`ahead` = 2 on Low, 3 otherwise). The camera far plane is 1200, 2000 or 2500 m per preset.
- **Sky and light**: `ProceduralSkyMaterial`, one shadowless `DirectionalLight3D`, ambient from the sky, and exponential fog at 0.0012. Three times of day live in the `LIGHTING` constant.
- **Models**: `tools/make_models.py` builds flat-shaded primitive models in Blender (`finish()` forces `use_smooth = False`), with one Principled colour material per part and no textures. `tests/test_models.gd` holds per-model triangle budgets and a 40 000-triangle chunk budget.
- **Presets**: `GraphicsService.PRESETS` sets scale, scenery, ahead and far. The web starts on Low.
- `french-areas` (in progress) adds fields, forest, vineyard and mountain areas, area props, colour bands and distant peaks. This change builds on it.
- Pillow is not installed. Blender (with numpy) is the asset toolchain.

## Goals / Non-Goals

**Goals:**
- A cheap look first: most of the richness comes from texture, vertex AO, palette and silhouettes. Per-pixel lighting tricks are avoided.
- At most 4 texture lookups in any world shader on High, and 2 on Low. No normal maps, as on the PS2.
- The same chunk pipeline as today: data tables, pure placement functions, and `MultiMesh` per kind. Tests keep reading pure code.

**Non-Goals:**
- A per-instance LOD system or HLOD merging. Chunk-level LOD (below) is enough for a road-following camera.
- Baked lightmaps for the terrain. Its lighting is the sun plus the palette ambient.
- Changing the route, physics or recording. The road centre and heights are untouched.

## Decisions

**1. Sky: one custom `sky` shader with a palette and no radiance dependence.**
- The sky shader (`assets/shaders/sky.gdshaderinc`, included by `sky_high.gdshader` with two cloud layers and `sky_low.gdshader` with one) works in four steps:
  - It computes the gradient from `EYEDIR.y` with an exponent curve between the zenith and horizon colours.
  - It adds a cheap Rayleigh/Mie-like term: `pow(max(dot(EYEDIR, sun),0), k)` for the glow, a smoothstep for the disc, and a horizon band warmed by the sun's height.
  - It draws clouds on a plane projection (`EYEDIR.xz / (EYEDIR.y + 0.12)`) from a 256² seamless noise texture: 2 lookups per layer for shape, plus 1 lookup offset toward the sun that darkens undersides and lights tops. Clouds fade out by `EYEDIR.y` into the haze.
  - The moon is a second disc driven by the same `sun_dir` uniform at night.
- Two compiled variants instead of a runtime branch, so Low pays only for what it draws, and switching presets doesn't recompile mid-ride. The preset is read at ride start.
- **Ambient light**: `AMBIENT_SOURCE_COLOR` from the palette. Reflected light is disabled, and the radiance size is 32. The scene doesn't depend on a radiance cubemap that would re-render whenever `TIME` moves the clouds. The ambient is still "sky coloured" because it comes from the same palette entry.
- **Palette**: new `scripts/sky_palette.gd` (`SkyPalette.LOOKS`) replaces `FreeRideWorld.LIGHTING`. It holds per time of day the zenith, horizon, ground, sun colour, energy and angles, ambient colour and energy, fog colour and density, cloud lit and shade colours, and sun disc size. `apply_time_of_day()` pushes it to the sky shader uniforms, the `Environment` and the sun. Fog uses `fog_light_color` = horizon and `fog_sun_scatter` for warm haze toward the sun. Aerial perspective is off, because it needs radiance.
- Alternatives: a `PanoramaSkyMaterial` with painted images was rejected (static, megabytes, wrong per time of day). Raymarched clouds were rejected (the user forbids them, and they are far too costly on integrated GPUs).

**2. Terrain: a wider grid with noise heights relative to the road, clamped near other road legs.**
- New `scripts/terrain.gd` (`Terrain`, pure and static). `height(route, i, offset)` returns the ground height above the road at sample *i*:
  - a 0.6 m shoulder at road level;
  - a 0.3–0.6 m ditch;
  - beyond 6 m, a world-space `FastNoiseLite` (seeded by `hash(route.name)`, 2 octaves), scaled by the area's `hill` amplitude. It may go **above** the road (banks and cuts, up to +25 m in mountain areas) or below it.
- **Clearance**: `Terrain.clearance(route)` (cached) uses a spatial hash of samples to compute, per sample and side, how far out no *other* part of the route lies. Within that distance, height is allowed above the road. Beyond it, the ground is clamped below the lowest nearby road by 0.5 m. Hairpins and switchbacks keep the rule from `french-areas` (the road above sits on a slope) without forbidding cuts everywhere.
- **Columns per side**: 3.0 (road edge), 3.6, 4.5, 6, 9, 13, 19, 28, 42, 62, 90, 140, 220, 400. That is about 2.6 k triangles per chunk. The road edge still goes through `Scenery.edge`, so "No folded corners" holds.
- **Vertex data**: RGB is the area ground tint, including `french-areas` bands and transitions. Alpha is the dirt weight (shoulder, ditch, field tracks). Rock weight comes from the slope in the shader.
- **`terrain.gdshader`**: a `Texture2DArray` holds the grass, dirt and rock layers (256² each, one bind). The shader does 1 lookup for the grass/dirt blend plus 1 for rock where the slope needs it, and multiplies by a 128² macro-variation texture sampled at a world scale of 1/90 m, which hides tiling. The rock layer on steep faces uses a side projection (`world.xy` or `world.zy` by the larger normal axis). That gives 4 lookups on High. Low defines `LOW` and gets grass × macro only.
- Alternative: a heightmap clipmap terrain. Rejected, because the world is a 1-D corridor and a strip grid is simpler and already the pattern.

**3. Road: one shader draws asphalt, wear and markings, and the line mesh goes.**
- The road grid UVs stay as they are (u across 0–1, v along in metres). `road.gdshader`:
  - 1 lookup for the asphalt grain at a 3.1 m repeat and 1 for a patch-and-crack mask at an incommensurate 37.3 m repeat, rotated per chunk. This gives no visible repeat on a long straight.
  - Edge and centre lines are computed from u and v with `fwidth` anti-aliasing: dashes are `fract(v / 20.0) < 0.5`, matching today's 10 m dash and 10 m gap.
- Removing the line grid saves one draw call and one grid per chunk.
- **Villages**: an extra street strip is built only for samples in a village: a 0.3 m concrete gutter outside the 3.0 m road edge, the kerb face at 3.3 m, a 0.12 m kerb stone, and the sidewalk out to 5.6 m at +0.12 m. Its grid UVs run in metres rather than atlas cells, so it has its own material: vertex colours for the gutter, stone and paving tones over the asphalt grain tile. Elsewhere, the gravel shoulder is the terrain's dirt weight in the 3.0–3.6 m column.
- Alternative: keep the line mesh. It is still correct, but costs a draw call per chunk and z-fights on the web export at distance.

**4. Models: textured mid-poly, one atlas, two shared materials, and near and far meshes.**
- **`tools/make_textures.py`** (Blender plus numpy, no new dependency) paints a 1024² RGBA atlas: bark ×2, broadleaf, pine and birch leaf clusters (alpha), plaster ×2, stone, brick, timber, roof tile (red and slate), windows with shutters, door, planks, hay, concrete, sign faces, flowers and grass blades, with 8 px padding. It also paints the terrain array layers, the asphalt grain and wear mask, and the cloud and macro noise. The textures are stylized and hand-painted-looking at a low texel density (about 128 px/m near the road), for the PS2 feel.
- **`make_models.py`**:
  - `finish()` turns smooth shading on (with weighted normals) and assigns one of two materials by slot name: `solid` or `foliage`.
  - UVs map into atlas cells and never tile across a cell.
  - AO is baked to the `COLOR_0` RGB with Cycles' bake to colour attribute. The alpha holds the wind weight (0 at the trunk, 1 at the leaf tips).
  - Each scenery model also exports `<name>_far`: a 2–3 quad crossed-card impostor for trees and bushes, rendered by the tool into atlas impostor cells, and a box-and-roof shell of about 150 triangles for buildings. Small props (grass, fences, signs, rocks) have no far mesh and are not drawn in far chunks.
- **Shared runtime materials** (created once in `Scenery`):
  - `solid`: a `StandardMaterial3D` with the atlas, `vertex_color_use_as_albedo` and roughness 0.9.
  - `foliage`: `foliage.gdshader`, with alpha scissor 0.5, a two-sided cull with a flipped back-face normal, and a vertex wind sway of `sin(TIME*f + world.xz·k) * COLOR.a`. Grass uses the same shader, and shrinks its cards toward zero between 70 % and 100 % of the grass radius, so it fades without blending.
- `Scenery.mesh_of` swaps the imported surface materials for these shared ones by surface name. Every chunk and kind reuses two materials and two shaders, with no per-model variants.
- **Triangle budgets (near / far)**:
  - trees: 1 800 / 12
  - bushes: 500 / 8
  - grass clump: 24
  - rock: 400
  - fence and wall: 500
  - house and farmhouse: 3 500 / 150
  - church: 5 000 / 200
  - barn and chalet: 3 000 / 150
  - village props: 300 each
- **New prop kinds**: `farmhouse`, `village_house` (2 variants), `church`, `lamp_post`, `bench`, `planter`, `signpost`, `field_gate`, `power_pole`, `flower_patch`, `bollard` and `bush_flowering`. The existing kinds are all rebuilt.
- Alternative: per-model textures. Rejected: about 25 texture binds and material variants, and more memory, against one atlas.

**5. LOD at chunk level.** Chunks `current-1 … current+1` are **near**, and the chunks ahead of those are **far**.
- A far chunk uses `<name>_far` meshes and skips kinds without one, as well as grass.
- When the rider enters chunk *c*, chunk *c+1* turns near by setting each `MultiMesh.mesh` to the near mesh, with the same transforms and no rebuild. Its start is then 500 m ahead, so on a straight road no tree switches nearer than 500 m, deep in the haze.
- Alternative: per-block `visibility_range`. Rejected: it needs blocks of 125 m or less to avoid near popping, which multiplies draw calls by four. The fade modes are also unreliable on Compatibility.

**6. Village crossings as data.** `Areas.villages(route) -> Array[Dictionary]` gives `{start, end}` sample ranges.
- It is seeded by `hash(route.name)`, uses lowland stretches only, is 30–50 samples long, and allows at most one per 500 samples (5 km).
- Within a village range:
  - houses stand in rows at 8–14 m on both sides, facing the road, 12–20 m apart with gaps;
  - one church sits near the middle;
  - lamp posts stand every 25 m at 5.4 m, with benches and planters on the sidewalk;
  - the kerb strip is built;
  - other props within 30 m of the road and grass are suppressed.
- Villages refine areas; they are not a fifth area. The area name card from `french-areas` is unchanged.

**7. Distant backdrop: one ring mesh, procedural ridges.** One open cylinder (64 segments) at radius `far − 50 m` follows the camera each frame (its height too, so the horizon stays at eye level). The distant peaks reach out to `far − 100 m`, so a ring at `0.85 × far` would have stood in front of some of them.
- `backdrop.gdshader` (`render_mode unshaded, fog_disabled`) draws 3 ridge layers. Each ridge height is computed from the azimuth with a 1-D noise lookup (1 texture row), so there are 3 lookups.
- The pixel takes the nearest layer that covers it. That layer's colour lerps toward the horizon palette colour by layer index, and anything above the top ridge is discarded (alpha scissor, opaque, no blending).
- The `ridge_shape` uniform eases between lowland (low, rolling) and mountain (tall, sharp) over about 10 s when the area changes.
- One draw call. Terrain nearer than the ring draws over it through depth.

**8. Lighting and shadows by preset.**

| Preset | Sun shadows | Shadow atlas | Grass radius | Clouds | Terrain / sky variant |
|---|---|---|---|---|---|
| Low | none, blob under the rider | — | 0 | 1 layer | `LOW` |
| Medium | orthogonal, 40 m | 1024 | 30 m | 2 layers | full |
| High | PSSM 2 splits, 80 m | 2048 | 50 m | 2 layers | full |

- Only the rider, rival, trees, bushes and buildings in near chunks cast shadows. Terrain, road, grass and far chunks have `cast_shadow = OFF`.
- The blob shadow is one small alpha-blended quad with a radial texture under the bike.
- These values join `GraphicsService.PRESETS` (`shadows`, `shadow_distance`, `shadow_atlas`, `grass`, `clouds`, `detail`). `prop_count` is unchanged.
- Tonemap: filmic, with a slight saturation lift via `adjustment_*` if Compatibility applies it (see Open Questions). There is no glow.

**9. Budgets enforced by tests and a benchmark.**
- `test_models.gd` checks:
  - near and far budgets per model;
  - that every scenery kind with trees or buildings has a `_far`;
  - that every UV lies in [0, 1] (atlas-safe);
  - the per-area near-chunk total (new `CHUNK_BUDGET` 120 000 on High).
- New `tests/test_terrain.gd` checks that heights are deterministic, that clearance at a hairpin keeps the ground below the other leg, that the shoulder is at road level, and that props are off the asphalt.
- `tests/bench_world.gd` runs a scripted ride (Demo-style, simulated trainer at fixed power) over a generated test route that crosses all areas and a village. It runs with a window (not headless), once per preset. It records the peak `RENDER_TOTAL_DRAW_CALLS_IN_FRAME` and `RENDER_TOTAL_PRIMITIVES_IN_FRAME`, the `RENDER_TEXTURE_MEM_USED` and the average fps, prints JSON, and exits non-zero over a budget in the `graphics-and-display` spec.
- On the web, the same bench starts from a `?bench=low` query flag.

## Risks / Trade-offs

- [The sky shader's `TIME` use forces a realtime radiance update] → Ambient is COLOR and reflections are disabled, with radiance at 32². The bench measures frame time with clouds on and off. If it costs over 1 ms on Low, cloud drift moves to a uniform stepped every 2 s, with radiance processing set to incremental.
- [Alpha-tested foliage overdraw on integrated GPUs] → There are at most 40 cards per tree crown, and the cards are large. Opaque trunks are drawn first. The bench's forest section is the worst case, so leaf counts are tuned there.
- [Atlas mip bleeding at distance] → 8 px padding, and mip levels are capped at 5 for the atlas. Far meshes use their own impostor cells.
- [Banks above the road hide the road ahead on bends] → The clearance limit applies, and the rise is capped by the area (fields +4 m, forest +8 m, vineyard +6 m, mountain +25 m). The far view is checked on the alpine demo climb.
- [Chunk-level LOD pops on tight switchbacks, where chunk c+2 can be laterally close] → This is accepted: it is rare and the impostors match the silhouettes. The spec scenario is a straight road.
- [Texture compression on the web] → Enable `import_s3tc_bptc` and `import_etc2_astc` so that desktop and mobile browsers both get compressed textures. Otherwise, 1024² RGBA without compression is about 5 MB with mips, which is still within budget.
- [Rebuilt models break `french-areas` budgets and tests] → Apply after `french-areas`, then replace its budgets in one step (task 3.x). Its models are rebuilt here too.
- [Web on Low] → The look relies on textures, sky and palette (cheap), and Low only cuts geometry, shadows and grass. Low screenshots are part of the acceptance.

## Migration Plan

- Assets are regenerated by the tools and committed as before. There is no save-data change.
- Rollback is a revert: the world code, shaders and models move together. The `LIGHTING` to `SkyPalette` move is internal.

## Open Questions

- Whether Compatibility in 4.7 applies `Environment.adjustment_*` (saturation). If not, apply the lift in the palette colours. Nothing else changes.
- The exact cloud speed and ridge colours are tuned on screenshots during task 2.x.
