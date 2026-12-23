# Proposal

## Why

Riders can ride the built-in workouts, retune their parameters, or import a file made elsewhere. They can't build a workout of their own, or fix a block in an imported one, without another app.

## What Changes

- A new workout editor screen.
  - A name field, a live chart, and the total time, TSS and IF.
  - One row per block:
    - a steady, ramp or free ride block;
    - a duration and a target in % FTP, with the watts at the current FTP beside it;
    - move up, move down, duplicate and delete.
  - Repeat groups ("× 4") around one or more blocks.
  - "Save", and "Back" that asks before dropping unsaved edits.
- Three ways in, on the workouts screen:
  - **"New workout"** in the band, beside "Import workout", opens an empty editor.
  - **"Edit"** on a workout in the rider's own tab, imported or built here, changes it in place.
  - **"Edit a copy"** on a library workout or a saved variant opens its blocks at the current parameters and saves them as a new workout. The library itself never changes.
- A built workout is stored like an imported one: a flat list of blocks on the device. It is ridden, favourited, filtered and deleted like any other. A built workout also keeps its repeat groups, so they come back when it is edited. An imported one gets its groups back from the same folding the block list already uses.
- The "My imports" tab becomes **"My workouts"**, and its empty-state text mentions the editor.
- Not in scope:
  - targets in watts;
  - parameters in the rider's own workouts;
  - `.zwo` export and sharing;
  - nested repeats;
  - dragging blocks on the chart.

## Capabilities

### New Capabilities

- `workout-editor`: building and editing the rider's own workouts: block rows, repeat groups, live totals, validation, saving, and where the editor opens from.

### Modified Capabilities

- `workout-library`: the "My imports" tab is renamed "My workouts" and holds built workouts too; its empty-state text changes.
- `workout-import`: imported workouts can be edited, and the scenarios name the renamed tab.

## Impact

- New: `scenes/workout_editor.gd` and `.tscn`, and `scripts/workout_edit.gd`, which holds pure helpers for grouping, flattening, validation and limits.
- `scripts/workout_library.gd`:
  - new `save_built` and `update_own`;
  - entries carry `built` and `layout`;
  - the tab name changes.
- `scenes/workouts_screen.gd`: the three entry points.
- `assets/i18n/strings.csv`: new strings and the tab rename, each with a French row.
- Tests: a new `tests/test_workout_edit.gd`, plus changes to `tests/test_workouts.gd` for the tab name.
- The "Trainer Ride HUD" design canvas: new editor boards, wide and compact.
