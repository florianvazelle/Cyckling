# Proposal

## Why

The ride world is still a low-poly prototype: flat-shaded primitive trees, a three-column ground strip that always sits below the road, a stock `ProceduralSkyMaterial` and plain grey asphalt. Next to the Zwift reference shots (`~/Downloads/cycle-refs/hud`), it has no depth, no material definition and no sense of place. The target is a detailed, colourful stylized world with PS2-era charm and Zwift-like density, with no photorealism. It has to stay smooth in a browser, because the web build runs on the WebGL2 Compatibility renderer and starts on the Low preset.

## What Changes

- **BREAKING (visual)**: The low-poly, flat-shaded art direction is dropped. All scenery models are rebuilt as smooth-shaded, textured mid-poly models with baked vertex ambient occlusion. Each model has a near and a far level of detail (LOD).
- **Sky and atmosphere**: A custom sky shader replaces `ProceduralSkyMaterial`. It has an analytic scattering gradient, horizon haze, a sun disc and glow, and two layers of drifting stylized clouds (2D noise, no raymarching). One palette per time of day drives the sky, fog, ambient light and sun, so the terrain fades into the sky at the horizon.
- **Terrain**: The ground becomes a wider, finer grid, out to 400 m. Its noise-based height can rise above the road into banks, cuts and rock faces, as well as fall away. A splat shader blends grass, dirt and rock by slope and by vertex colour. A macro variation pass hides tiling.
- **Road**: Asphalt gets a painted texture with patches and cracks. Edge and centre lines are drawn by the road shader, replacing the separate line mesh. Gravel shoulders, kerbs and gutters are added. Sidewalks appear in villages.
- **Vegetation**: Trees and bushes get branch geometry with alpha-tested leaf cards and a cheap vertex-shader wind sway. Dense grass grows near the road and fades out with distance. Far LODs use crossed-card impostors.
- **Buildings and villages**: Detailed French houses, farm buildings, a church and village props (benches, lamp posts, signs, planters). Short **village crossings** (300–500 m) appear now and then in lowland areas, with houses on both sides and sidewalks.
- **Props and backdrop**: More roadside detail (signposts, bollards, field gates, power poles, flower patches). A layered distant backdrop band of hill and mountain silhouettes, tinted by haze, adds depth beyond the terrain.
- **Lighting**: One directional sun with short-range shadows (per-preset distance and splits), baked AO in the vertex colours, and a cheap blob shadow under the rider on Low.
- **Shared materials**: All scenery models share one texture atlas and a small set of reusable shader materials, so materials and shaders are not multiplied per model.
- **Budgets**: Explicit per-preset budgets for draw calls, triangles, texture memory and frame rate are checked by a benchmark ride. Presets also set shadows, grass, clouds and LOD distances.
- Out of scope: the rider and bike models (they only receive the new lighting), weather and rain, the night-time street lighting of villages beyond lamp-post glow cards, real map or land-cover data, new areas besides village crossings, a time-of-day cycle during the ride (the three existing times stay), and post-processing that the Compatibility renderer does not support (SSAO, SSR, volumetric fog).

## Capabilities

### New Capabilities
- `sky-and-atmosphere`: the sky shader, clouds, sun disc and glow, haze and distance fog, and the time-of-day palette that also drives the ambient light and sun.
- `world-scenery`: what the 3D world beside the road looks like: terrain shape and surfaces, roadside (shoulders, kerbs, sidewalks), vegetation, buildings and village crossings, props, the distant backdrop, lighting and shadows, and detail that fades with distance.

### Modified Capabilities
- `free-ride`: "Stylized world and route display" drops low-poly for the detailed stylized world. "Time of day" now names the sky and atmosphere. "Asphalt surface" gains patches, cracks and shoulders.
- `graphics-and-display`: "Graphics presets" now states what each preset changes in the world (shadows, grass, clouds, detail distance), and adds per-preset frame budgets checked by a benchmark.

## Impact

- `scenes/free_ride_world.gd`: `_build_environment`, `apply_time_of_day`, `_build_chunk`, `_ground_height`/`_hill`/`_vertex`, `_mesh_instance` and `_asphalt_texture`. The line mesh is removed, LOD and grass MultiMeshes are added, and village crossings are placed.
- New shaders in `assets/shaders/`: `sky.gdshader`, `terrain.gdshader`, `road.gdshader`, `foliage.gdshader`, `backdrop.gdshader`, plus one shared `scenery.gdshader` (or `StandardMaterial3D` where it is enough).
- New `scripts/sky_palette.gd` (time-of-day palettes as data) and `scripts/terrain.gd` (pure height and slope functions that tests can read).
- `scripts/areas.gd`: village crossings and new prop kinds per area. `scripts/scenery.gd`: far-LOD mesh lookup.
- `scripts/graphics.gd`: per-preset world settings (shadows, grass radius, clouds, LOD distance) and budgets.
- `tools/make_models.py`: rebuilt models, LOD export, vertex AO bake and atlas assignment. New `tools/make_textures.py` paints the atlas and terrain or road tiles. `assets/models/*.glb` and new `assets/textures/`.
- `project.godot`: VRAM compression for web (S3TC/BPTC and ETC2/ASTC) and shadow atlas settings.
- Tests: `tests/test_models.gd` (new budgets, LOD per prop), `tests/test_graphics.gd` (preset settings), new `tests/test_terrain.gd` and a `tests/bench_world.gd` benchmark ride.
- Depends on `french-areas` (areas, plane trees, poplars, chalets, peaks). Apply after it. Its rule that the ground never rises above the road (cliffs) is lifted here.
- Assumption: the request's cut-off "Scalability" section asks for smooth play on average desktop hardware and integrated GPUs, not only high-end machines. The budgets in the design target that.
