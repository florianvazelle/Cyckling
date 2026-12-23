# Design

## Context

Every workout reaches the player, the charts and the metrics as flat segments: `[{duration, from, to, free?}]` in % FTP. Imports are stored in the workout store (`user://…/workouts.json`, `WorkoutLibrary._store()`) as `{id, name, segments}`. `WorkoutLibrary.entries()` lists them with `source: "import"` and `goal: "Imported"`. `in_tab("My imports")` lists every entry that isn't from the library.

`WorkoutLibrary.segments(entry, params)` already gives the flat blocks of any entry: a template at chosen parameters, a variant, or an import. `HudFormat.block_lines` folds repeated runs of 1 to 3 blocks for display.

Screens are built in code with the `UI` builders and opened with `UI.go(tree, "<scene>")`. A static var passes data to the next screen (`RideReport.pending`).

## Goals / Non-Goals

**Goals:**
- One more producer of the same flat segments, so nothing downstream changes.
- Repeat groups that survive a save and a re-edit for built workouts.
- Pure, testable editing logic, kept apart from the screen.

**Non-Goals:**
- Changing how templates, variants or the player work.
- Undo history: "Back" with a confirmation is the safety net.
- Dragging on the chart.

## Decisions

1. **Storage: imports gain two optional fields.**
   - `built: true` marks a workout made in the editor, which lists with the goal "Custom" ("Personnalisée") instead of "Imported".
   - `layout: [{start, count, times}]` records the repeat groups by index into the flat `segments`. Saving and riding use `segments` alone.
   - `WorkoutLibrary.save_built(name, segments, layout) -> id` adds a workout. `update_own(id, name, segments, layout)` replaces one in place, keeping its id, so favourites and selection still point to it.
   - A store of an older version, without the fields, reads as before: the fields are optional, so nothing migrates.
   - The alternative, storing the editor's nested items and expanding them, would give imports two shapes, and every reader would need both.
2. **Editing model in `WorkoutEdit` (`scripts/workout_edit.gd`, static, pure).**
   - An item is a block `{kind: "steady"|"ramp"|"free", duration, from, to}`, or a group `{times, blocks: [block…]}`.
   - `flatten(items) -> {segments, layout}`
   - `items_from(segments, layout)`: uses the layout when it is given. Otherwise it folds the way `block_lines` does, runs of 1 to 3 repeated blocks, so imports and copies open grouped.
   - `kind_of(segment)`: free when `free`, steady when `from == to`, ramp otherwise.
   - `validate(items, name) -> String`: "" when the workout can be saved, otherwise the reason.
   - `LIMITS`: duration 10 to 14,400 s in 5 s steps, target 20 to 300 %, a group repeated 2 to 30 times, 36,000 s in all.
   - `HudFormat.block_lines` keeps its own fold. Sharing one fold function is a refactor this change doesn't need.
3. **Screen `scenes/workout_editor.gd` and `.tscn`.**
   - It is opened with `WorkoutEditor.pending = {id?, name, segments, layout?, copy_of?}`, then `UI.go(tree, "workout_editor")`. It returns to `workouts_screen` and selects the saved id.
   - Layout: `UI.screen(self, title)`, where the title is "New workout" or "Edit workout". At the top: the name `UI.field`, then a stats row (time, TSS, IF) and a `WorkoutGraph`. Below them, a `UI.scroll` of rows. At the bottom, `UI.footer(page, back, "Save", save)`. In compact windows the name, stats, chart and rows share one scroll, as on the workouts screen, because fixed ones left room for a single row.
   - A block row:
     - a kind `OptionButton` (Steady, Ramp, Free ride);
     - the duration as two `SpinBox`es, minutes (0 to 240) and seconds (0 to 55, step 5);
     - the target `SpinBox`, or two for a ramp, with a muted watts label;
     - icon buttons for up, down, duplicate and delete (new `chevron-up.svg`, `chevron-down.svg`, a new `copy.svg`, `trash.svg`). A top-level block followed by another item also gets "Repeat with the next block" (the `list` icon).
     - A value change (duration, target, repeat count) updates the item, the watts and the totals in place. Only structural edits (add, delete, move, kind, group) rebuild the rows, so typing in a spinbox is never interrupted.
     - In compact windows, a row becomes a `BoxContainer` that turns vertical: the controls on one line, the actions on the next.
   - A group shows as a framed `HudInset`-style panel, with "× N" (`SpinBox` 2 to 30) and "Ungroup" in its head and its block rows inside.
   - "Group with next" on a block row starts a group of 2, or adds the next block to the block's group.
   - The add row at the end: "+ Steady", "+ Ramp", "+ Free ride".
   - Every change rebuilds the rows from the items, which is cheap at no more than about 100 rows, keeps focus on the same control by index, and refreshes the chart and stats from `flatten`.
4. **Entry points in `workouts_screen.gd`.**
   - "New workout" is added beside "Import workout", in the band in every window size. Both fit at 593×356, in French too, so the tab menu stays as it is.
   - In the detail panel, own workouts (`source == "import"`) get "Edit" beside "Delete".
   - Library workouts and variants get "Edit a copy". It opens with `segments(_entry, _params)`, the name "%s (copy)" and no id.
5. **Tab rename.** `TABS` becomes `["Favourites", "My workouts", "Library"]`, with the French label "Mes séances". The empty-state string changes too. Tests and callers that use the name follow.
6. **Focus.** Every control comes from `UI` builders or is a `SpinBox`, `OptionButton` or `Button`, so arrow keys and controllers move between them. A newly added row takes the focus on its first control, and the scroll follows it.

## Risks / Trade-offs

- [Rebuilding the rows on each change can lose the focus or the scroll position] → Keep the focused row index and control slot, and refocus after the rebuild. `ui_check` covers keyboard reachability.
- [The fold groups an import differently from the file's intent] → Grouping is only how the editor shows the blocks. Saving writes the same flat blocks, and the rider can ungroup or regroup.
- [The tab rename touches saved state and tests] → The tab isn't persisted (the screen opens on Library). Grep "My imports" and update every use.
- [Compact rows get tall] → 20 blocks in a 593×356 window scroll. The fit check covers it (spec scenario "Small window").
