# Tasks

## 1. Pure logic

- [x] 1.1 Add `Route.climbs()` (cached; empty without elevation) in `scripts/route.gd`; verify with tests in `tests/test_routes.gd`: flat-6 %-flat route gives one climb of ~3 km/~180 m, a 20 m ramp gives none, a dip under 10 m doesn't split a climb, a generated road gives none, and Alpe d'Huez and Mont Ventoux give at least one climb of over 1000 m gain
- [x] 1.2 Add `scripts/climb_bests.gd` (`best`, `record`, overridable `dir`, `user://climbs.json` via `JsonFile`); verify with a test: first record is a new best, a slower time keeps the best, a faster one replaces it, and it survives a reload from disk
- [x] 1.3 Add `HudFormat.hr_range(max_hr)` and `HudFormat.climb_line(...)`; verify with tests in `tests/test_layout.gd` (190 bpm → 95–190, unset → 60–200; the climb line text)
- [x] 1.4 Add `time_of_day` to `RiderProfile.DEFAULTS` and validate it in `set_value`; verify in `tests/test_profile.gd`: default "morning", "night" accepted and persisted, "noon" rejected

## 2. HUD

- [x] 2.1 Heart rate on the charts: `PowerStrip` uses `hr_range` and draws the "HR a–b bpm" label; `WorkoutGraph` gets `hr`/`hr_range` and the line; `ride_screen._process` feeds `s.hr` to both; verify by a driven simulated workout and free ride with heart rate, screenshot showing the line and label, and none without heart rate
- [x] 2.2 Lap card: distance-left label and `scenes/route_map.gd` (route shape, rider dot) shown only on routes, kept in compact layout; verify by a screenshot on a bundled route at 1280×720 and 800×480 with `tests/layout_check.gd` reporting no problems
- [x] 2.3 Banner hides in an indoor free ride after Start; on-feel badge and "Ride by effort" sub-line during on-feel blocks; verify by a driven workout containing a 30 s block at 150 % (badge appears, disappears on the next block) and an indoor free ride (no banner after Start)

## 3. Climbs in the world

- [x] 3.1 `ElevationProfile` gets `from`/`to` and `by_grade`; `ride_screen` gets `show_climb` and `show_summit` cards; `FreeRideWorld` tracks the current climb, counts climb seconds on `Recorder.ticked`, and records the best at the top; verify by a driven simulated ride of a short test route with one climb: the card shows and counts down, the summit card shows a new best, a second ride shows "best" with the first time

## 4. World look

- [x] 4.1 Camera views: `VIEWS` in `FreeRideWorld._place`, V key, HUD "Camera" button via a signal, view name flashed in the HUD; verify by screenshots of all 6 views on a bundled route and pressing V six times returns to far
- [x] 4.2 Time of day: `LIGHTING` presets, night headlight, HUD chips visible only before Start, choice saved to the profile; verify by a screenshot per preset and that a second ride starts with the last choice

## 5. Text and checks

- [x] 5.1 French rows in `assets/i18n/strings.csv` for every new string (On feel badge, Ride by effort, climb and summit card text, new best, km left, HR range, Camera and the 6 view names, Morning / Golden hour / Night, Time of day); verify `test_language.gd` and `test_ui_text_glyphs` pass
- [x] 5.2 Run `godot --headless -s tests/run_tests.gd`; verify all suites pass

## Workflow follow-up

- Judging night lighting and the camera views needs a person: review the screenshot set before archiving.
- Sync specs and archive after the tasks pass.
