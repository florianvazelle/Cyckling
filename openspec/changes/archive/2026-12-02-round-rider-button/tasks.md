# Tasks

## 1. Round rider button builder

- [x] 1.1 Add `UI.initials(name)` to `scenes/ui.gd`: first letters of the first two words, upper case, untranslated; one word gives one letter. Add cases to `tests/test_profile.gd` ("anna berg van dijk" → "AB", "Rider" → "R", "  ben  " → "B") and verify `timeout 500 godot --headless -s tests/run_tests.gd > log 2>&1` has no `FAIL|failure`
- [x] 1.2 Add `UI.avatar(parent, name, pressed)` to `scenes/ui.gd`: a `Button` of `MIN_TOUCH`×`MIN_TOUCH` with fully rounded styleboxes (`box(..., radius = MIN_TOUCH / 2)`) for normal, hover, pressed and focus, text `initials(name)` set directly (not `caps`), `tooltip_text = name`, `_feedback` and `_menu_focus` like `UI.button`. Verify `test_layout.gd` still passes (no missing glyphs)

## 2. Home corner

- [x] 2.1 In `scenes/main_menu.gd`, replace the name label and Switch button in `who` with `UI.avatar(who, Profile.active_name(), UI.go.bind(get_tree(), "profile_picker"))`, placed last in the row after Profile and Devices; drop the `_who.get_child(0).visible` line in `_fit`. Verify in the running app that the circle shows the initials and opens "Who's riding?"
- [x] 2.2 In `tests/ui_check.gd`, open Home and check the round button exists with the active profile's initials and that pressing it goes to `profile_picker`. Verify with `just test`
- [x] 2.3 Check the 593×356 logical layout with `tests/hud_fit_check.gd` and the `menu-screenshots` skill: the circle stays round, visible, and clear of the device pill and other corner buttons in compact and wide windows
