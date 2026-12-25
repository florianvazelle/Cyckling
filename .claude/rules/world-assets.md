---
paths: ["tools/make_models.py", "tools/make_textures.py", "assets/models/**", "assets/textures/**", "assets/shaders/**", "scripts/scenery.gd", "scripts/terrain.gd", "scenes/free_ride_world.gd", "tests/test_models.gd"]
---
# World textures and models (world-visual-overhaul pipeline)

- Run `just models`, never `just textures` alone: make_textures rewrites `atlas.png` and wipes the tree impostor cells that make_models renders into it. `just models` runs textures first.
- `make_models.py -- assets/models --only a,b --thumbs <dir>` rebuilds just those models; impostor cells are fixed by name (`IMPOSTOR_OF`), so partial builds never shift other trees. A full build takes about 2 min.
- World parts pass an atlas cell name (see `CELLS` in make_textures.py) instead of a material. The bike, rider and items keep one named `material(name, colour, cell)` per surface (the game tints `jersey`, `shorts`, `shoes`, `skin`, `frame` by name); they are smooth with baked AO, their UVs map into `RIDER_CELLS`, and their .glb files carry no images (`RiderRig` adds `rider_detail.png`).
- World .glb files carry no images either: `Scenery.mesh_of` adds the shared atlas, and an embedded one makes Godot extract a 660 KB `<name>_atlas.png` per model into every build.
- Big faces are cut into panels (the `PANEL` sizes) so seamless cells repeat through geometry. Small props and `_far` meshes use `whole()` / whole-cell mapping instead, or panel cuts blow the triangle budget.
- Blender 5: worlds always use nodes, so `world.color` does nothing (renders come out near black). Set the Background node, as `sky()` does.
- Joining parts keeps only UV layers with the same name; name every layer `UVMap` (`uv_layer()`), or cards end up with UVs at (0, 0).
- A Cycles AO bake on thin leaf cards comes out 0 (black). Foliage gets computed depth shading in `bake_ao` instead; solid AO is softened to 0.45..1 so wall-base creases don't blotch whole panels.
- The glTF export needs `export_vertex_color="ACTIVE"`, or the baked AO and wind alpha are dropped.
- make_textures gives each texture its own seed; keep it that way so tweaking one texture doesn't repaint the others.
- In Godot, `Scenery.mesh_of` swaps surfaces named `solid`/`foliage` for the shared materials; grass uses a third (`grass`) with `grass_radius` set by the world.
- Place scattered things at fractional samples (`_spot([i_float, offset])`): integer samples line them up in rows every 10 m.
- In GDScript, `route.pos[-1]` wraps to the last sample: clamp indices in tests that look at neighbours.
- Another Claude session may edit `free_ride_world.gd` at the same time: change it with the Edit tool (which refuses stale writes), not whole-file rewrites.
