# Tasks

## 1. Library data and model

- [x] 1.1 In `scripts/workout_library.gd`: add `imports` to `_store()`, `save_import(name, segments) -> String`, `delete_import(id)` (also drops it from favourites), `segments(entry)`, entry fields `source` and `race`, `TABS` + `in_tab(list, tab)`, and the `race` key in `filter()`; verify with tests in `tests/test_workouts.gd` (import survives a reload of the store, delete removes favourite, tab membership and counts, race filter keeps only tagged entries, old store without `imports` still loads)
- [x] 1.2 Add "First Sweet Spot", "First Threshold", "First VO2max", "First Climb" (`beginner_of`) and the 4 triathlon sessions (goal "Triathlon") to `data/workouts.json`, plus `race` tags on zone-2, tempo-2x20, sweet-spot-3x12, threshold-2x20; verify with a test that each beginner template has lower IF and peak and a warm-up at least as long starting no higher than its parent, that every race chip matches at least one template, and that `test_all_templates_expand` still passes

## 2. Import

- [x] 2.1 Create `scripts/workout_import.gd` with `parse()` for .zwo, .erg and .mrc; verify in new `tests/test_workout_import.gd` with inline files for the spec scenarios (ZWO intervals, ERG in watts with header FTP and without, MRC ramp, unknown extension and empty file refused with a message)
- [x] 2.2 Add the minimal FIT workout reader (header, CRC, definitions, both endiannesses, workout name, time/power/repeat steps, zones, lap-press steps → 5 min with a note); verify with test bytes built through `FitWriter` (repeat scenario, name, % and watts+1000 targets, damaged CRC refused)
- [x] 2.3 Add `FilePicker.open_bytes()` (desktop bytes, web base64 shim); verify the desktop path by a driven run picking a fixture and the web path in the Chromium web build check

## 3. Screen

- [x] 3.1 In `scenes/workouts_screen.gd`: tab chip row with counts, race chip row, `_reset` resets race, empty-tab message, switch the three `expand(template(...))` calls to `WorkoutLibrary.segments`, hide Adjust/"Save as mine" for imports and show Delete with `UI.confirm`; verify the screen by screenshots at the 3 sizes with no layout check problems
- [x] 3.2 Add the "Import workout" button and preview overlay card (editable name, 4 stats, chart, block count, notes, "Nothing is saved until you press Save.", Cancel / Save workout), selecting the saved workout under My imports; verify by a driven run: import a .zwo, cancel (library unchanged), import again, save, ride starts with the imported segments
- [x] 3.3 Add French rows to `assets/i18n/strings.csv` for every new string, chip label, template name and goal; verify with `test_language` / a French screenshot of the tabs, race chips and preview, and `godot --headless -s tests/run_tests.gd` passes
