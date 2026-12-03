# Tasks

## 1. Profile list and switching (`scripts/rider_profile.gd`)

- [x] 1.1 Add `profiles_path` (`user://profiles.json`), `profiles`, `active_id`, `profile_dir(id)` (`""` → `user://`, else `user://profiles/<id>/`) and load them in `_ready` before `load_profile()`; when the file is missing or unreadable write `{"active": "", "profiles": [{"id": "", "name": "Rider"}]}` (design D1). Verify with a test in `tests/test_profile.gd`: with an existing `profile.json` (FTP 250) and no `profiles.json`, one "Rider" profile exists and FTP is still 250.
- [x] 1.2 Add the shared name validator and `add_profile(name)` / `rename_profile(name)` returning an error or "" (trimmed, 1–20 chars, unique ignoring case, max 5; design D3). Verify with tests: "anna" refused when "Anna" exists, "" and a 21-char name refused, a 6th profile refused, rename keeps the profile's data.
- [x] 1.3 Add `use_profile(id)` and the `profile_switched` signal: re-point `path`, `nudge_path`, `RideHistory.dir`, `ClimbBests.dir`, `WorkoutLibrary.store_path`, and (when present) `Recorder.current_path`, `Audio.settings_path`, `Trainer.settings_path`; reload profile, language, audio and trainer settings; clear `WorkoutLibrary.selected`; persist `active` (design D2). Keep `PROFILE_FILES` next to it with a comment that both must list every per-profile file. Verify with a test: Anna FTP 280 + one saved ride, add Ben → FTP 200 and `RideHistory.list()` empty; switch back → FTP 280 and one ride; `active` survives a reload of `profiles.json`.
- [x] 1.4 Add `delete_profile()` per design D4 (remove `PROFILE_FILES` entries, `rides` recursively, then the folder if under `user://profiles/`; refuse the last profile; activate the first remaining). Verify with tests: deleting Ben removes his folder and keeps Anna's rides; deleting the first profile (folder = test root) keeps `devices.json` and `routes/` there; deleting the only profile is refused.
- [x] 1.5 Run the full suite `godot --headless -s tests/run_tests.gd` and verify it passes, including the existing profile, audio, recording and workout tests that override the same path vars.

## 2. "Who's riding?" picker and Home

- [x] 2.1 Add `scenes/profile_picker.tscn/.gd` (design D5): title "Who's riding?", one primary button per profile that calls `Profile.use_profile` then `UI.go(..., "main_menu")`, and a name field + "Add profile" with the validator's message shown inline, hidden at 5 profiles. Verify by running the app with two profiles: picking one opens Home, a duplicate name shows the error, the add row is gone at 5.
- [x] 2.2 In `scenes/main_menu.gd`, redirect to the picker on the first `_ready` of the session when 2+ profiles exist (static `asked` flag), and add the active profile's name and a "Switch" button to the footer. Verify: one profile → Home opens directly; two profiles → picker at launch; Switch → picker → Home shows the picked name and that profile's ride/workout counts and FTP nudge state; the unfinished-ride offer only appears for the profile that owns it.
- [x] 2.3 Add the French entries for every new string to `assets/i18n/strings.csv` and verify `test_every_string_has_french` and `test_french_keeps_placeholders` pass.

## 3. Profile screen: rename and delete

- [x] 3.1 In `scenes/profile_screen.gd`, add a "Name" row using the existing field/apply pattern calling `Profile.rename_profile`, and a "Delete profile" button (only with 2+ profiles) with a `ConfirmationDialog` "Delete %s? Their rides and settings are deleted too." that calls `delete_profile()` then goes to the picker, or Home if one profile remains (design D6). Add the French strings. Verify in the app: rename shows on Home and picker; cancel keeps everything; confirm removes the profile and its rides; no delete button with one profile; language tests still pass.

## 4. Specs and in-flight changes

- [x] 4.1 Add a note to `openspec/changes/rider-avatar-and-feel/tasks.md` (task 6.2) that `RiderLook`'s path must be re-pointed in `Profile.use_profile` and `look.json` is already in `PROFILE_FILES`. Verify the note is present and `openspec validate multiple-profiles --strict` passes.
- [ ] 4.2 Integration check on the web export (IndexedDB `user://`): create two profiles, ride briefly on one, reload the page → picker appears, each profile keeps its own history and settings. Verify by observing this in the browser.

## Workflow follow-up

- Archive the change after review so `rider-profile` main spec picks up the delta.
