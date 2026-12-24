# Godot project gotchas (Godot 4.7, gl_compatibility)

- After adding a `class_name` script, run `godot --headless --import` before tests or runs. Otherwise the new class is "not declared".
- After re-exporting any `assets/models/*.glb`, run `godot --headless --import` again. Tests read the import cache, so they still see the old mesh.
- Scripts loaded by `-s` runners have no autoload names (`Graphics`, `Trainer`, `Profile`, `Recorder`) while they compile and in `_init`. That includes typing a variable as a class whose script uses them (`FreeRideWorld`). Use `get_node("/root/Graphics")` and leave such variables untyped. In `tests/run_tests.gd`, tests run in `_init`, so no node is inside the tree, tweens and input never run, and `Engine.get_main_loop()` is null. Test anything that needs frames, input or autoloads in a separate `-s` script that does its work in `_initialize()` and awaits `process_frame` (`tests/hud_fit_check.gd`, `tests/ui_check.gd`).
- Run the full suite as `timeout 500 godot --headless -s tests/run_tests.gd > log 2>&1`, then grep the log for `FAIL|failure`. Piping into `tail` shows nothing until it ends. Never `pkill -f run_tests`: it matches and kills your own shell.
- In demo mode (`Demo.prepare`), the ride screen starts recording by itself (`ride_screen.gd`), which writes `rides/current.jsonl` and climb and sprint bests into the rider's real `user://`. Any scripted ride must set `Demo.active = false`, point `Recorder.current_path` and `ClimbBests.dir` at `user://tests/...`, and discard afterwards. `scripts/bench.gd` does this.
- `Environment.fog_sky_affect` defaults to 1. With a custom sky shader, set it to 0, or the fog washes the sky out to one flat colour.
- Compatibility does apply `Environment.adjustment_*` (checked: saturation 0 gives grey).
- `Scenery.mesh_of` takes only the mesh, not the node transform, so `tools/make_models.py export()` must apply the transforms after joining. That's fixed; keep it that way.
- When checking a `.glb` in Blender, start from `read_factory_settings(use_empty=True)`. `--factory-startup` alone brings the default 2 m cube, which looks like a stray part of the model.
- `just test` runs `tests/run_tests.gd`, `tests/hud_fit_check.gd` and `tests/ui_check.gd`. The HUD fit check is the one that catches small-window overflow (593×356 logical).
- Performance numbers come from `just bench low|medium|high`. Draw calls are 3D-only (visible plus shadow passes). On the dev machine's Intel HD 530, Low was about 130–150 draw calls on Chianti in Dec 2026, against a 150 budget.
- Chianti is the only bundled route that crosses all four areas (fields, forest, vineyard, mountain). Alpe d'Huez and Mont Ventoux are mountain only.
- In `-s` scripts, naming a class whose script uses autoloads fails to compile even for a static var (`RouteEditor.pending = ...`). Write `load("res://scenes/route_editor.gd").pending = ...`.
- Headless `-s` windows use canvas_items stretch on a 1152×648 base, so `root.size = ...` changes only the physical size and `root.push_input` clicks land scaled, missing their target. Set `root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED` before `root.size` in click tests (`tests/notify_check.gd`).

