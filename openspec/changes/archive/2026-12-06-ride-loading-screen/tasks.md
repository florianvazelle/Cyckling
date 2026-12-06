# Tasks

## 1. Staged world build

- [x] 1.1 In `scenes/free_ride_world.gd`, add `signal load_progress(fraction: float, label: String)`, `signal loaded` and `var is_loaded := false`. Make `_process` return early until `is_loaded`. Verify: `just test` passes.
- [x] 1.2 Split `_ready` into stages, with `await get_tree().process_frame` and an `is_inside_tree()` check between them: set-up and materials; props in batches of a few models; riders; camera and backdrop; HUD; first chunks, one per frame. Give each stage a fixed share of the bar, defined as constants. Verify: a headless `-s` script that adds `free_ride.tscn` and records `load_progress` sees at least 6 rising fractions that end at 1.0, then `loaded`.
- [x] 1.3 After the last stage, call `_place(true)`, wait 3 rendered frames, set `is_loaded` and emit `loaded`. Verify: the same script checks that `distance`, `Recorder` state and the trainer grade haven't changed before `loaded`.
- [x] 1.4 Freeing the world mid-load leaves no errors: no stage resumes after `_exit_tree`. Verify: the script frees the world after the second stage and the log shows no errors.

## 2. Loading content on the transition cover

- [x] 2.1 In `scenes/ui.gd`, add a hidden route-name label, a stage label and a `ProgressBar` to the cover from `_cover_for`, styled with the existing `UI` theme and tokens. Verify: `just test` (`ui_check`) passes.
- [x] 2.2 When `UI.go` opens `free_ride`, show the loading content with the route name ("Free ride" for a generated route), and wait one frame after the fade before `change_scene_to_file`. Verify: a menu-screenshots capture taken mid-fade shows the content on navy.
- [x] 2.3 On `scene_changed`, if the new scene has `loaded` and is not yet loaded, connect `load_progress` to the bar and label, and uncover only on `loaded`. Tween the bar only when `UI.motion_ok()`. Hide the loading content again after uncovering. Verify: opening Workouts from the menu still uncovers at once, and a ride uncovers only after `loaded`.
- [x] 2.4 Add the stage labels and "Free ride" (if it isn't already there) to `assets/i18n/strings.csv` with French text, then reimport. Verify: a menu-screenshots capture of the cover in French at 800×480 shows no overflow or LayoutCheck problems.

## 3. Callers that touch the world

- [x] 3.1 In `scripts/bench.gd`, skip `_process` work until `world.is_loaded`. Verify: `just bench low` runs to the end and reports the same draw-call range as before (about 130–150 on Chianti).
- [x] 3.2 In `.claude/skills/design-canvas-sync/scripts/probe.gd`, await `world.loaded` instead of a fixed 3 frames before reaching into the HUD. Verify: a `ride_before` probe capture still finds the HUD.
- [x] 3.3 Grep `current_scene` and `free_ride` for any other code that assumes the world is complete right after `scene_changed`, and fix each one. Verify: the world-screenshots skill makes one Chianti capture with the HUD.

## 4. Integration checks

- [ ] 4.1 Export the Web build (`just export Web`), serve `build/web` locally and open a Chianti ride in Chrome. Verify: the cover shows "Chianti", the bar moves through the stages, and the world appears with no missing chunks and no frame stall right after the fade.
- [x] 4.2 Turn on "Reduce motion" and repeat a ride start on desktop. Verify: the bar jumps between values and the cover clears with a quick fade.
- [x] 4.3 Start a demo ride (`Demo.start`). Verify: it starts pedalling only after the cover has gone, and leaving the ride returns to the menu in under 0.5 s with no loading screen.
