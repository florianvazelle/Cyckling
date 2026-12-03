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
