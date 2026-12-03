# Tasks

## 1. Translation setup and language choice

- [x] 1.1 Create `assets/i18n/strings.csv` (header `keys,fr`) with a first few rows, import it, and register `strings.fr.translation` plus fallback locale `en` in `project.godot`. Verify `TranslationServer.translate("Back")` returns the French text when the locale is `fr`.
- [x] 1.2 Set the locale to `en` at the start of `tests/run_tests.gd`. Verify `godot --headless -s tests/run_tests.gd` reports 0 failures on a machine with a French locale.
- [x] 1.3 In `scripts/rider_profile.gd`, add `"language": "auto"` to `DEFAULTS`, accept only `auto`/`en`/`fr` in `set_value`, and apply the locale after load and after a change (auto → `fr` when `OS.get_locale_language() == "fr"`, otherwise `en`). Add tests to `tests/test_profile.gd`: the default is auto, an invalid value is refused, `fr` sets the locale to `fr`, and a stored profile with no `language` key keeps its other values. Verify the test run reports 0 failures.
- [x] 1.4 Add a Language `OptionButton` (Automatic / English / Français) to `scenes/profile_screen.gd` that saves the choice and reopens the profile screen. Verify in the running app that picking Français turns the profile screen French at once and survives a restart.

## 2. Interface strings

- [x] 2.1 Wrap every `%` format string and every displayed constant word list in `tr()` (`TranslationServer.translate()` in static helpers): `scripts/hud_format.gd`, `scripts/rider_profile.gd` (LABELS, range and reset messages, units message), `scripts/trainer_service.gd`, `scripts/ble_device.gd`, `scripts/route_library.gd`, `scripts/activity_export.gd` (user messages only; file names unchanged), and `scenes/` main_menu, profile_screen, workouts_screen (including the "%d workout"/"%d workouts" count as two keys), routes_screen, history_screen, devices_screen, ride_screen, ride_report (WEEKDAYS, MONTHS, ZONE_NAMES), free_ride_world. Leave `push_error` texts alone. Verify the existing English tests still pass.
- [x] 2.2 Add French rows to `strings.csv` for every literal UI string and every format string from 2.1, keeping each `%` placeholder in order. Verify with 2.3.
- [x] 2.3 Add a test (e.g. `tests/test_language.gd`) that collects `tr("…")` literals and `UI.*`/`.text =` string literals from `scenes/` and `scripts/` and fails for any without a `fr` row. Also check that `HudFormat.workout_banner` in `fr` gives the French banner, the ride report date for Monday 3 March 2025 07:05 reads "lundi 3 mars 2025, 07:05", and an FTP of 900 W gives a French range message. Verify the test run reports 0 failures.
- [x] 2.4 Extend `test_ui_text_glyphs` in `tests/test_layout.gd` to scan `assets/i18n/strings.csv`. Verify it passes (and fails if a character missing from the font is added on purpose).

## 3. Workout library content

- [x] 3.1 Add `fr` rows for every workout `name`, `goal` and parameter `label` in `data/workouts.json`, plus the goal and length chip labels ("All goals", …). Extend the coverage test from 2.3 to read `workouts.json`. Verify the test passes.
- [x] 3.2 Make name search in `scripts/workout_library.gd` match `tr(name)` and `tr(goal)` in addition to the English values, keeping goal filtering on the English key. Add tests to `tests/test_workouts.gd`: in `fr`, the Endurance goal filter returns the same entries as in `en`, a French name search finds its workout, and a saved variant keeps the name the rider typed. Verify the test run reports 0 failures.

## 4. Integration check

- [x] 4.1 Run the desktop app in French at 800×480 and 1280×720 and open every screen (main menu, profile, workouts, routes, history, devices, ride, free ride, ride report). Verify with `LayoutCheck` that nothing overlaps or leaves the window, and that no English text remains except route names and variant names.
- [x] 4.2 In French, record a short simulated ride and save it as FIT and GPX. Verify the files and file names match an English run (same name pattern, byte-identical content for the same samples).
- [x] 4.3 Export the web build and open it in a browser set to French with the language on Automatic. Verify the app starts in French and accented characters render.
