---
name: world-screenshots
description: Take screenshots of the 3D ride world (any route, distance, camera view, time of day, preset, with or without the HUD) and model thumbnails, to verify visual work. Use whenever a task says "verify with a screenshot", or after changing the sky, terrain, scenery, models, areas or ride HUD cards. Faster than writing a capture script: one exists.
---

# World screenshots

The screenshot mode is built into `scripts/bench.gd`, which starts from the `Graphics` autoload. A `-s` script can't capture the world: it has no autoloads, so `FreeRideWorld` won't compile there. Always go through the game.

## 1. Shots of the world

```bash
S=<scratchpad>/shots; mkdir -p $S
timeout 100 godot -- --bench=high --shots=$S --route=chianti --at=3000 --view=0 --times=morning,golden,night
```
- `--bench=low|medium|high` sets the preset for this run only (not saved).
- `--route=<id>|generated` defaults to `chianti`. `--at=<m>` is the distance along the route.
- `--view=N` picks the camera: 0 far, 1 close-up, 2 side, 3 first person, 4 back, 5 helicopter.
- `--sun=1` points the camera at the sun light, to check that the sky's disc lines up with it.
- `--hud=1` keeps the HUD and records into `user://tests/bench`. Add `--to=<m>` to move there after the first shot, which catches cards such as the area name when crossing a boundary.
- It writes `$S/<route>_<preset>_<time>_v<view>.png` and prints a `SHOT <path>` line for each one.
- Each run overwrites the same names. Rename the files (`mv`) between runs that share a route, preset and view.
- `--view` and `--to` only apply from frame 25, after the first time of day has already been saved. For one shot in another view, list two times (`--times=morning,morning`) and use the second image.
- If the run hangs on the main menu with no `SHOT` line, the bench lost the scene change. Since Dec 2026, `main_menu.gd` skips the profile picker when `Bench.requested()`; keep that check.
- The window size comes from the tiling window manager, so `--resolution` is ignored. Shots from different runs can differ in size.

Areas on Chianti (start in m): mountain 0, forest 6500, mountain 12000, forest 19500, fields 25000, vineyard 28000, fields 31000. A transition fills the 500 m before each start. Village crossings (m): 6619, 19917, 26416 (a fields village, good for shots), 32045, 39034, 44984, 53192. Recompute both after changing `Areas` (print `Areas.along` / `Areas.villages` of `RouteLibrary.load_route("chianti")` from a `-s` script; those two are pure).

## 2. Contact sheet (one image to read instead of many)

```bash
blender --background --factory-startup --python .claude/skills/world-screenshots/scripts/sheet.py -- $S/sheet.png a.png b.png c.png
```
Run it from inside `$S`, or pass absolute paths. All images must be the same size, so use shots from one batch.

## 3. Model thumbnails

The model builder renders its own: `blender --background --factory-startup --python tools/make_models.py -- assets/models --only tree_round,church --thumbs $S/thumbs` rebuilds just those models (and their `_far`) and renders a 3/4 view of each. Or, for existing .glb files:

```bash
blender --background --factory-startup --python .claude/skills/world-screenshots/scripts/thumbs.py -- assets/models $S/thumbs vine_row chalet peak
```
Then build a sheet of `$S/thumbs/*.png`. If a model looks huge or stretched in the game but fine here, check the `export()` transform rule in `.claude/rules/godot-gotchas.md`.

## 4. Performance alongside the visuals

`just bench low` (or `godot -- --bench=low`) rides Chianti in 120 s and prints `BENCH {json}` with the peak 3D draw calls and triangles, the texture memory and the fps. It exits non-zero over budget. On the web, open `build/web/index.html?bench=low` and read the console.
