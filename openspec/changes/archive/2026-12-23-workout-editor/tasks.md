# Tasks

## 1. Editing model and storage

- [x] 1.1 Add `scripts/workout_edit.gd` (`class_name WorkoutEdit`, static, pure), with `LIMITS`, `kind_of`, `flatten`, `items_from` and `validate` as in design.md, decision 2. Run `godot --headless --import`. In a new `tests/test_workout_edit.gd`, test:
  - a flatten and `items_from` round trip with a 5-block group × 3;
  - an import folding to "2 blocks × 4";
  - clamping to the limits;
  - `validate` refusing no blocks, an empty name and more than 10 h.
- [x] 1.2 In `scripts/workout_library.gd`, add `save_built(name, segments, layout)` and `update_own(id, name, segments, layout)`. Make `entries()` carry `built` and `layout`, and give built workouts the goal "Custom". Test that an update keeps the id and the favourite, and that a store without the new fields still loads.
- [x] 1.3 Rename the tab "My imports" to "My workouts" (`TABS`, `in_tab`, `workouts_screen.gd`, tests). Update the empty-state string. Add the French rows ("Mes séances", "Personnalisée", the new empty text).

## 2. Editor screen

- [x] 2.1 Add `scenes/workout_editor.gd` and `.tscn`, with `static var pending`. Build the name field, the stats row, the `WorkoutGraph`, the scrolling rows and the footer with Back and Save (design.md, decision 3). Back asks before discarding unsaved changes. Save shows the `validate` reason when it refuses, and otherwise saves through `save_built` or `update_own` and returns to the workouts screen with the workout selected.
- [x] 2.2 Block rows:
  - kind, duration (minutes and seconds) and target(s) with the watts at the current FTP;
  - up, down, duplicate and delete;
  - the "+ Steady", "+ Ramp" and "+ Free ride" add row.
  Add `assets/ui/icons/copy.svg`. Rows wrap in compact windows. Focus stays in place after each rebuild.
- [x] 2.3 Repeat groups: "Repeat with the next block", the "× N" count (2 to 30) and "Ungroup". No groups inside groups.
- [x] 2.4 Add French rows for every new string, then run `godot --headless --import`.

## 3. Entry points

- [x] 3.1 In `scenes/workouts_screen.gd`:
  - "New workout" in the band (it fits there in small windows too);
  - "Edit" for own workouts;
  - "Edit a copy" for library workouts and variants, using the parameters shown and the name "%s (copy)".

## 4. Verification

- [x] 4.1 Extend `tests/ui_check.gd`, or add a scratch check: open the editor, then use keys alone to add 3 blocks, group 2 of them and save. Check that it saves and that every control could be reached.
- [x] 4.2 Run `just test` and confirm 0 failures.
- [x] 4.3 Use `menu-screenshots` (a scratch scene that fills `WorkoutEditor.pending`) to capture the editor with 20 blocks and a group, at 1280×720 and 800×480, in English and French. There must be no LAYOUT problems and Save must stay visible.
- [x] 4.4 Design canvas "Trainer Ride HUD": add editor boards, wide and compact, plus "New workout", "Edit" and "Edit a copy" on the workouts board, through `.claude/skills/design-canvas-sync/scripts/gen.py`. Check that the live boards have no hand edits, then update the canvas.

## Workflow follow-up

- Archive the change after review (`/openspec-archive-change workout-editor`).
