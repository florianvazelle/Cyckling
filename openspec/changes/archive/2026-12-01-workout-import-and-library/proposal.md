## Why

Riders arrive with workouts from other apps and coaches (.zwo, .erg, .mrc, .fit) and today can only ride Cyckling's 14 built-in templates. The library is one long list, has nothing for a first-timer, and nothing for triathletes training for a race. These are the four "Workouts" items in TODO.md.

## What Changes

- Import a workout file (.zwo, .erg, .mrc or .fit) from the Workouts screen. The file is read on the device and shown in a preview card (name, 4 stats, chart, block count) before anything is saved; "Cancel" saves nothing. Files that can't be read get a plain message saying why.
- Imported workouts are stored on the device, listed, favourited, ridden and deleted like other workouts. Their targets are in % FTP so they follow the rider's FTP.
- The workout list gets three tabs above the filters: Favourites, My imports, Library, each with a count. My imports holds imported files and the rider's saved variants.
- Beginner "First …" templates: lower targets, fewer repetitions and a longer, gentler warm-up than the workout they come from.
- A race chip row (Any race, Ironman, 70.3, TT) filters on race tags, and new triathlon bike sessions are added to the library with those tags.

Out of scope: exporting workouts, editing imported blocks, text events/cadence targets from files, run or swim sessions.

## Capabilities

### New Capabilities
- `workout-import`: reading .zwo, .erg, .mrc and .fit workout files into blocks, the preview before saving, and storing/deleting imported workouts.

### Modified Capabilities
- `workout-library`: tabs with counts, beginner "First …" templates, race filter and triathlon sessions.

## Impact

- New `scripts/workout_import.gd` (parsers, including a minimal FIT reader for `workout` and `workout_step` messages).
- `scripts/file_picker.gd`: a bytes variant for the binary .fit file.
- `scripts/workout_library.gd`: imported entries, tabs data, race filter, `segments(entry)` helper.
- `data/workouts.json`: "First …" templates, triathlon sessions, `race` and `beginner_of` fields.
- `scenes/workouts_screen.gd`: Import button, preview card, tabs, race chips, delete for imports.
- `assets/i18n/strings.csv`: French rows for every new string and template name.
- `tests/test_workout_import.gd` (new), `tests/test_workouts.gd`.
- Stored data: `user://workouts.json` gains an `imports` list; existing favourites and variants are kept.
