## Context

`WorkoutLibrary` (scripts/workout_library.gd) expands JSON templates (data/workouts.json) into segments `{duration, from, to}` in % FTP and builds list entries from templates plus saved variants stored in `user://workouts.json` (`favorites`, `variants`). `WorkoutsScreen` (scenes/workouts_screen.gd) shows chips, a list and a detail panel and starts a ride through `WorkoutLibrary.selected = {name, segments}`. `FilePicker.open_text` already opens a local file on desktop and web for GPX import (routes_screen.gd). `FitWriter` writes FIT activities and has `crc16`. There is no FIT reader yet.

## Goals / Non-Goals

**Goals:** import the 4 formats into the same segment shape the player already rides; preview before saving; three tabs with counts; beginner and triathlon templates; a race chip row.

**Non-Goals:** editing imported blocks, cadence targets, text events, exporting workouts, a full FIT SDK, run/swim sessions.

## Decisions

1. **One parser script, segments as the common shape.** New `scripts/workout_import.gd` (`class_name WorkoutImport`) with `static func parse(file_name: String, bytes: PackedByteArray, ftp: int) -> Dictionary` returning `{ok, name, segments, notes, message}`. Dispatch on the extension. Output segments are `{duration, from, to}` in % FTP so `WorkoutPlayer`, `WorkoutGraph`, `metrics()` and `block_text()` work unchanged.
   - **.zwo** via Godot `XMLParser`: `name`; `Warmup`/`Cooldown`/`Ramp` (Duration, PowerLow, PowerHigh) → ramp; `SteadyState` (Power) → steady; `IntervalsT` (Repeat, OnDuration, OffDuration, OnPower, OffPower) → repeated pairs; `FreeRide` → steady 50 %; `MaxEffort` → steady 150 % (short ones become "on feel" through the existing `WorkoutPlayer.is_on_feel`). Powers ×100.
   - **.erg / .mrc**: text, `[COURSE HEADER]` (`FTP=`, `MINUTES WATTS` or `MINUTES PERCENT`), `[COURSE DATA]` point pairs. Consecutive points form a segment; zero-length pairs (vertical steps) are skipped. Watts → % with the header FTP, else the profile FTP.
   - **.fit**: a minimal reader inside `WorkoutImport` (not a general decoder): check the `.FIT` signature and file CRC with `FitWriter.crc16`, walk definition/data records (both endiannesses, developer fields skipped by size, compressed-timestamp headers mapped to their local type), keep message 26 `workout` field 8 `wkt_name` and message 27 `workout_step` fields 1 `duration_type`, 2 `duration_value`, 3 `target_type`, 4 `target_value`, 5/6 custom low/high. Time steps: duration in ms. Power targets: custom value ≤ 1000 is % FTP, > 1000 is watts + 1000; a power zone (target_value 1–7, custom 0) maps to fixed zone midpoints (50, 65, 83, 98, 113, 135, 160 %). Repeat steps (`duration_type` 6) re-emit steps from `duration_value` to the current one `target_value` times in total. *Alternative:* add a FIT library — none in the project and the needed subset is small.
2. **Stored as expanded segments.** Saved imports go into the existing store as `imports: [{id: "import-…", name, segments}]`, so no file copy is needed and old stores still load (`_store()` defaults it to `[]`). Deleting also removes the id from `favorites`.
3. **`WorkoutLibrary.segments(entry)`** returns `entry.segments` for imports or `expand(template, params)` otherwise; the screen's three `expand(template(...))` calls (row mini chart, `_update`, `_ride`) switch to it. Entries gain `source` (`library`, `variant`, `import`) and `race` (array, from the template; `[]` for imports).
4. **Tabs as data.** `WorkoutLibrary.TABS := ["Favourites", "My imports", "Library"]` and `in_tab(list, tab)`; tab buttons are `UI.chip`s in a one-choice row like the goal chips, text `"%s %d"`. Counts use the unfiltered `entries()`. Default tab Library, so the screen opens as today.
5. **Race filter** is a `race` key in `filter()` (`filters.race in e.race`) and a chip row `Any race, Ironman, 70.3, TT`; `_reset` sets it back.
6. **Beginner and triathlon templates are plain data** in data/workouts.json: "First Sweet Spot", "First Threshold", "First VO2max", "First Climb" with a `beginner_of` field naming the parent (used only by the test), a 900 s warm-up from 40 %, fewer/shorter sets and lower targets; triathlon sessions with goal "Triathlon": "Ironman Race Pace", "70.3 Race Pace", "TT Race Efforts", "Race Week Openers". `race` tags are added to these and to zone-2 (Ironman), tempo-2x20 (Ironman, 70.3), sweet-spot-3x12 (70.3), threshold-2x20 (TT).
7. **Preview card** is an overlay in WorkoutsScreen (dim `ColorRect` + `UI.card`), per UI lesson 11, not a `ConfirmationDialog`: title "Import workout", a `LineEdit` with the name, the 4 metrics and `WorkoutGraph` filled by a helper extracted from `_update`, "%d blocks", notes, "Nothing is saved until you press Save.", secondary "Cancel", primary "Save workout".
8. **Binary file picking.** `FilePicker.open_bytes(parent, extensions, on_bytes)`: desktop `FileAccess.get_file_as_bytes` with filter `*.zwo, *.erg, *.mrc, *.fit`; web shim reads `arrayBuffer`, hands over base64, decoded with `Marshalls.base64_to_raw`. `open_text` stays for GPX.

## Risks / Trade-offs

- Real-world .zwo/.fit files vary (PowerOnHigh, cadence, HR targets) → unknown elements are ignored and noted in the preview, never a crash; a malformed file returns `ok = false`.
- Storing expanded segments means a long imported file grows `workouts.json` → fine for hundreds of blocks; shortcut noted in code.
- "Ironman" is a trademark used only as a descriptive filter label.

## Assumptions

- "My imports" also lists saved variants (both are the rider's own workouts); only imports get Delete (variant delete was not asked).
- Tab counts ignore filters; the result count below the filters reflects them.
- FIT steps ending on lap press, distance or other conditions become 5-minute blocks; steps without a power target (HR, open) ride at 50 %; both add a note to the preview.
- ZWO FreeRide → 50 %, MaxEffort → 150 %.
- ERG/MRC files without FTP use the profile FTP at import time; the stored blocks are then in % FTP.
- Imported workout names are kept as written (not translated), like variant names.
- Test FIT bytes are built in the test with `FitWriter`'s `_message` helper; a STRING base type is added to `FitWriter` if needed for `wkt_name`.

## Open Questions

None blocking.
