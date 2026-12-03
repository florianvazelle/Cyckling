# Design

## Context

Every piece of rider data is a small JSON file (or folder) under `user://`, owned by an autoload or a static class, and each one already has an overridable path var that the tests re-point:

| Data | Owner | Path var | Scope after this change |
|---|---|---|---|
| `profile.json`, `ftp_nudge.json` | `Profile` (`RiderProfile`) | `path`, `nudge_path` | per profile |
| `rides/` (+ `rides/current.jsonl`) | `RideHistory`, `Recorder` | `RideHistory.dir`, `Recorder.current_path` | per profile |
| `climbs.json` | `ClimbBests` | `ClimbBests.dir` | per profile |
| `workouts.json` | `WorkoutLibrary` | `store_path` | per profile |
| `audio.json` | `Audio` | `settings_path` | per profile |
| `settings.json` | `Trainer` | `settings_path` | per profile |
| `devices.json` | `Trainer` | `devices_path` | shared |
| `routes/` | `RouteLibrary` | `import_dir` | shared |
| `look.json` (in-flight `rider-avatar-and-feel`) | `RiderLook` | to add | per profile |
| `graphics.json` (in-flight `performance-platforms-sharing`) | `Graphics` | — | shared |

`WorkoutLibrary`, `RideHistory` and `ClimbBests` read their file on every call, so re-pointing the path is enough. `Profile`, `Audio` and `Trainer` cache their file in memory and need a reload. `Trainer` already derives rider mass from `Profile.data` every frame.

## Goals / Non-Goals

**Goals:** switch every per-profile path in one place; keep existing installs' data in place with no file moves; reuse the path vars the tests already use.

**Non-Goals:** profile pictures or colours beyond a name, PINs/locks, a "kids" profile, syncing or exporting profiles, switching during a ride (Switch lives only on Home).

## Decisions

### D1. A profile is a folder; the first profile is `user://` itself
`user://profiles.json` holds `{"active": "<id>", "profiles": [{"id", "name"}]}`. The first profile's id is `""` and its folder is `user://`; every later profile gets id `p<unix time>` and folder `user://profiles/<id>/`. Each folder holds the same file names as today.

Why: an upgrade needs no migration — when `profiles.json` is missing, the app writes `{"active": "", "profiles": [{"id": "", "name": "Rider"}]}` and all existing files are already that profile's files. Nothing is moved, so nothing can be lost halfway (important on web, where `user://` is IndexedDB).
Alternative: move existing files into `user://profiles/<id>/` on first launch. Rejected: a crash mid-move splits a rider's data, and it buys only tidiness.

### D2. `Profile` owns the list and re-points paths in `use_profile(id)`
`RiderProfile` gains `profiles`, `active_id`, `profile_dir(id)`, `use_profile(id)`, `add_profile(name) -> String` (error or ""), `rename_profile(name) -> String`, `delete_profile()` and a `profile_switched` signal. `use_profile` sets, from `profile_dir(id)`: its own `path`/`nudge_path`, `RideHistory.dir`, `ClimbBests.dir`, `WorkoutLibrary.store_path`, `Recorder.current_path`, `Audio.settings_path`, `Trainer.settings_path`; then calls `load_profile()`, `apply_language()`, `Audio.load_settings()`, `Trainer.load_settings()`, clears `WorkoutLibrary.selected`, saves `active` in `profiles.json`, and emits `changed`.

`Profile` is the first autoload, so it reaches the others by `get_node_or_null("/root/...")` and skips ones that are absent (tests, like `Trainer._process` already does). `Trainer.load_settings()` also re-reads `devices.json`; that file is shared and unchanged, so this is harmless. `profiles.json` path is a var (`profiles_path`) for tests.
Alternative: each owner asks `Profile` for its folder on every access. Rejected: touches every owner and their tests for no behavioural gain.

### D3. Name rules
Trimmed, 1–20 characters, unique ignoring case, at most 5 profiles. One validator shared by add and rename returns a translated message, matching `set_value`'s "error or empty string" style.

### D4. Deleting removes the folder's per-profile files, not the folder blindly
A const `PROFILE_FILES := ["profile.json", "ftp_nudge.json", "climbs.json", "workouts.json", "audio.json", "settings.json", "look.json", "rides"]` lists what a profile owns. Delete removes those entries (recursively for `rides`) in `profile_dir(id)`, then the folder itself when it is under `user://profiles/`. For the first profile (`user://`) this leaves `devices.json`, `routes/`, `graphics.json` and `profiles.json` untouched. After deleting, the first remaining profile becomes active.
Alternative: forbid deleting the first profile. Rejected: users would not understand why "Rider" is special.

### D5. Picker scene and launch redirect
New `scenes/profile_picker.tscn/.gd` built with the `UI` helpers like other screens: a card with one primary button per profile, then a name field + "Add profile" when fewer than 5 exist. Picking calls `use_profile` then `UI.go(tree, "main_menu")`. `main_menu.gd` keeps a static `asked := false`; on first `_ready` with 2+ profiles it sets it and goes to the picker before building the menu. Home's footer gains the active name and a "Switch" button. The unfinished-ride offer on Home already runs after the picker, so it naturally checks the picked profile's `current.jsonl`.

### D6. Profile screen
Adds a "Name" row (line edit + apply, same pattern as the numeric fields) and, when 2+ profiles exist, a "Delete profile" danger button with a `ConfirmationDialog`: "Delete %s? Their rides and settings are deleted too."

## Risks / Trade-offs

- [The first profile's files sit beside shared files in `user://`] → `PROFILE_FILES` is the single list used by delete; shared files are never in it. A test asserts delete of the first profile keeps `devices.json` and `routes/`.
- [A future per-profile file is forgotten in `use_profile`/`PROFILE_FILES`] → both live next to each other in `rider_profile.gd` with a comment; `rider-avatar-and-feel` task adds `look.json` there.
- [`show_all_devices` lives in `settings.json`, so it becomes per profile] → accepted; it is a harmless scan preference and splitting the file isn't worth it.
- [Switching while a ride is recording would mix data] → Switch only exists on Home and the picker; no ride screen offers it.
- [Static `RouteLibrary.selected` survives a switch] → routes are shared, so keeping the selection is fine.

## Migration Plan

Automatic on first launch after update: missing `profiles.json` → write the single "Rider" profile pointing at `user://`. No file moves. Rollback to the old version: the old build ignores `profiles.json` and `user://profiles/`, and still reads the first profile's files at the root, so it keeps working with the first profile's data.
