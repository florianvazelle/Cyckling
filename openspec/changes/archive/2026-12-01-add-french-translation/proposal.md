# Proposal

## Why

Every screen, message and workout in the app is in English only, so French-speaking riders get no app in their own language. Adding French now, while the UI text is still a few hundred strings in about 20 scripts, costs far less than adding it after more screens exist.

## What Changes

- Add a French translation of all interface text: screens, buttons, labels, HUD lines, ride report, dialogs, validation and error messages shown to the rider.
- Translate the bundled workout library content: workout names, goals and parameter labels from `data/workouts.json`. Route names (place names) and user-named workout variants are not translated.
- Pick the language automatically from the device or browser locale (French locale gives French, anything else gives English).
- Add a Language choice (Automatic / English / Français) on the Profile screen, saved in the profile and applied immediately.
- Translate dates on the ride report (weekday and month names) and the power zone words.
- Out of scope: other languages, French number formatting (decimal comma stays a decimal point), translating exported FIT/GPX files and file names, developer log messages (`push_error`), and route names.

## Capabilities

### New Capabilities
- `app-language`: which language the app shows, how it is chosen (locale or rider override), and what text is and is not translated.

### Modified Capabilities
- `rider-profile`: the profile gains a language setting with an "automatic" default.

## Impact

- `project.godot`: register the translation resource and English fallback locale.
- New translation table (English source text → French), e.g. `assets/i18n/strings.csv`, imported by Godot.
- Scripts that build text with `%` format strings or constant word lists must go through `tr()`: `scenes/*.gd` (main menu, profile, workouts, routes, history, devices, ride screen, ride report, free ride world), `scripts/hud_format.gd`, `scripts/rider_profile.gd`, `scripts/trainer_service.gd`, `scripts/ble_device.gd`, `scripts/route_library.gd`, `scripts/activity_export.gd`.
- `scripts/workout_library.gd` / workouts screen: show translated names and goals while filters keep comparing the English keys.
- `scripts/rider_profile.gd` and `scenes/profile_screen.gd`: new `language` field and selector.
- Tests: existing English string assertions keep passing (tests run in English); new tests for language selection and French output; the font glyph test also covers the French text.
