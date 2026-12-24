---
paths: ["scenes/*.gd", "tests/ui_check.gd", "tests/test_layout.gd", "assets/i18n/strings.csv"]
---
# UI design system (scenes/ui.gd)

- Every 2D screen is built in code with the `UI` builders. Add a builder to `UI` rather than styling nodes by hand in a screen, so the look stays in one place.
- A menu screen is built like this, and Esc, focus and the entrance animation come with it:
  - `UI.screen(self, title, true, width?)` returns the centred column.
  - `UI.scroll(page)` is its scrolling body.
  - `UI.footer(page, back, main_text, main)` adds Back, Esc and the yellow main action.
  Use `UI.list_row` for lists, `UI.setting_row` for settings, and `UI.modal`/`UI.confirm` for dialogs (never `AcceptDialog`).
- Never put a `ScrollContainer` with `SIZE_EXPAND_FILL` inside another scroll: the inner one collapses to 0 height.
- A `HFlowContainer` inside an `HBoxContainer` collapses to one item per line. Use a plain row there.
- `BoxContainer.vertical` works on a `BoxContainer.new()` but errors on an `HBoxContainer`. Build a `BoxContainer` when the orientation must switch.
- Theme type variations must not reuse built-in class names (`MenuButton` clashed; the variation is now `MainMenuButton`).
- `Button` has no upper-case switch. `UI.caps(button, text)` translates once and turns auto-translate off, so a button whose text changes later must go through `UI.caps` again. Rider names: set `text = name.to_upper()` directly; never translate them ("Rider" would become "Cycliste").
- `get_meta(key, null)` still logs an error when the key is missing. Use `has_meta` first.
- Focus rings inside scroll areas get clipped unless they are inset (expand margin 0). Rows and chips already are.
- Barlow lacks arrow glyphs (↑↓). `test_layout.gd` fails on any glyph the fonts can't draw.
- Every new UI string needs a French row in `assets/i18n/strings.csv`, then `godot --headless --import`, or `test_language.gd` fails.
- Motion: use `UI.tween`, `UI.fade_visible` and `FAST`/`BASE`/`SLOW`, and check `UI.motion_ok(node)` ("Reduce motion"). Live HUD numbers never tween.
- Small windows (logical size under 900×560, an 800×480 window is 593×356) need their own layout. Check them with the `menu-screenshots` skill and `tests/hud_fit_check.gd`.
- Test a window's size with `get_viewport().get_visible_rect().size`. `get_viewport_rect()` ignores the small-window scale and reports the unscaled size.
- Tabs in the title band (`UI.band_tabs`, as on Profile, Devices, Workouts): set the band's heading to `SIZE_FILL`, `OVERRUN_NO_TRIMMING` and `clip_text = false`, or the trimmed title shrinks to nothing and vanishes.
- A wrapping `Label` inside an `HBoxContainer` needs `SIZE_EXPAND_FILL`, or it gets no width and wraps one letter per line.
- `test_language.gd` collects the first quoted string of a `UI.label(...)` call as UI text. With a variable as the text, it picks up the style name or a dict key instead. Write `UI.label(x, "", "HudLineLabel")`, then set `.text`.
- Pure helpers the tests need (text, folding, formats) go in `HudFormat` or `WorkoutLibrary`. Screen scripts name autoloads (`Profile`), so `run_tests.gd` can't compile them.
- GDScript lambdas copy captured locals, so share mutable state through a Dictionary (`var pick := {"colour": 0}`). `%g` and `%e` are not GDScript format codes (an unknown code leaves the string unformatted); use `%.8f`.
- The ride HUD's fit check runs in English (`hud_fit_check.gd` sets the locale). In French the metrics card can sit up to 24 px off centre with a heart rate strap ("Fréquence cardiaque").
- Menu backdrop: `assets/ui/home_bg.jpg`, a render of the world from the `design-canvas-sync` probe (`PROBE=world_bg`, 1600×900). Re-render it when the world or rider changes.
- Messages: action results and app events go through `Notify.say(text, kind, seconds)` or `Notify.result({ok, message})` (kinds ok, info, warn, error). `UI.error_label` is only for form validation next to its field (workout editor, profile, profile picker). Don't add per-screen result labels: they were removed for one look and lifetime.
- Notify places itself from the `notify_anchor` group: `UI.footer` (default "above"), the ride HUD message line ("line", grows to the note's height), the route editor map ("bottom"). Give a new screen without a footer an anchor if the bottom of the window is wrong for it.
- An autowrapped `Label` in a panel that is not inside a container reports its wrapped height only after it has a width. Re-fit the panel on the next frames (`Notify._process` does `size = get_combined_minimum_size()`), or it stays one-letter-per-line tall.
- `CanvasLayer` already has `show()`/`hide()`: don't name a method `show` on one (hence `Notify.say`).
- `accessibility_live` takes `AccessibilityServer.LIVE_*` in Godot 4.7, not `DisplayServer.LIVE_*` (parse error).
