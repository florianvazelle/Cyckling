# Design

## Context

The app is Godot 4.7 (GDScript). Nearly all UI is built in code with the `UI` helpers (`UI.label`, `UI.button`, `UI.chip`, `UI.screen`, …) that set `Control.text` to a literal English string. Dynamic text is built with `%` format strings in about 20 scripts (see proposal Impact). The rider profile autoload (`Profile`, `scripts/rider_profile.gd`) stores settings in `user://profile.json`. There is no translation setup today. Tests run headless and assert English strings (`tests/test_layout.gd`, `tests/test_profile.gd`), and `test_ui_text_glyphs` checks that every non-ASCII character in `.gd` files exists in the bundled font.

## Goals / Non-Goals

**Goals:**
- Use Godot's built-in translation system with no new dependency or plugin.
- Keep the English source strings in code unchanged, so the diff stays small and English tests keep passing.

**Non-Goals:**
- Plural rules beyond the one or two count strings that exist today.
- Live re-translation of already-built formatted text on screens other than the profile screen (a screen picks up the language the next time it opens).

## Decisions

**1. One CSV translation table, keyed by the English text.**
`assets/i18n/strings.csv` with header `keys,fr`; each key is the exact English string (format strings included, such as `Lap %d`). Godot imports it to `strings.fr.translation`, which is registered in `project.godot` under `internationalization/locale/translations`, with fallback locale `en`. A missing key falls back to the English key.
*Why:* translators edit a single spreadsheet-friendly file; English needs no column at all.
*Alternative:* gettext `.po` files give real plurals and context, but need a POT extraction step and tooling for about 300 strings. Rejected for now.

**2. Literals are auto-translated; formatted strings use `tr()`.**
Godot `Control` nodes auto-translate their `text`, `placeholder_text`, `tooltip_text` and `OptionButton` items when the text matches a key. The stored property keeps the English value, so code that compares `chip.text == goal` (workouts screen) keeps working. Every string built with `%`, or assembled from constant word lists (`HudFormat.ZONES`, `RideReport.WEEKDAYS`, `MONTHS`, `ZONE_NAMES`, `RiderProfile.LABELS`), is wrapped as `tr("… %d …") % [...]` or `tr(word)`. The format string is translated *before* `%` is applied, so French word order can differ while the placeholders stay the same.
Static helpers in `HudFormat` and `RiderProfile` that are not nodes call `TranslationServer.translate()`.
Messages emitted by services (`Trainer.message`, `failed`, route import results, export results) are translated where they are built, because the screens show them as received.

**3. Language chosen in the profile autoload.**
`RiderProfile.DEFAULTS` gains `"language": "auto"`, with allowed values `auto`, `en`, `fr`. After loading and after each change, the profile calls `TranslationServer.set_locale()` with `"fr"` when the setting is `fr`, or when it is `auto` and `OS.get_locale_language() == "fr"`; otherwise `"en"`. On web, `OS.get_locale_language()` reports the browser language. An old profile without the key keeps the default through the existing per-key load loop.

**4. Profile screen reloads itself after a language change.**
The Language `OptionButton` (Automatic / English / Français) saves the value and then calls `UI.go(get_tree(), "profile_screen")`, so every label, including the formatted ones, is rebuilt in the new language. That is simpler than listening for `NOTIFICATION_TRANSLATION_CHANGED` on every screen. "Français" and "English" are not translation keys, so each shows in its own language.

**5. Workout content goes in the same table.**
Workout `name`, `goal` and parameter `label` values from `data/workouts.json` get rows in `strings.csv`. Filtering keeps comparing the English `goal` values. Name search compares against `tr(name)` so the rider searches what they see. Variant names are user text and have no key, so they pass through unchanged.

**6. Tests pin the locale.**
`tests/run_tests.gd` sets the locale to `en` before running, so existing assertions don't depend on the machine's language. New tests switch to `fr` and restore `en`. `test_ui_text_glyphs` also scans `assets/i18n/strings.csv`.

## Risks / Trade-offs

- [A literal set later through code that never matches a key stays English] → A test loads the CSV and checks that every `tr("…")` literal in `scenes/` and `scripts/` has a French row, so a missing row fails the test.
- [French strings are ~20–30 % longer and can overflow compact layouts at 800×480] → Check every screen in French at 800×480 with `LayoutCheck` and prefer shorter French wording. Where wording alone would need poor abbreviations, let the layout wrap: the ride report's laps and time-in-zones cards sit in a wrapping row (English fit there by only 1 px).
- [Changing a source string orphans its French row] → The same coverage test fails, which prompts a translation update.
- [Decimal point kept in French numbers ("3.3 W/kg")] → Accepted for this change. A follow-up can format numbers by locale.
- [A variant name that matches an English key exactly (such as "Zone 2") would be translated] → Harmless: it shows the French name of the same workout.

## Migration Plan

No data migration: the new profile key defaults on load. Rollback is reverting the change; a stored `language` key is ignored by older builds because they load only keys in `DEFAULTS`.
