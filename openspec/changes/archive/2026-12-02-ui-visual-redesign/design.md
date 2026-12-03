# Design

## Context

- **The design system already exists.** All UI is built in code. `scenes/ui.gd` (`class_name UI`) holds the colour tokens `C`, one `Theme`, and builders such as `screen`, `button`, `primary_button`, `chip`, `card`, `metric`, `confirm` and `go`. Every screen builds through these builders, so most of the redesign can land in one file. The `.tscn` files are 12-line stubs.
- **Why the current UI reads as a prototype:**
  - Godot's default font, with no display face.
  - Every panel and button has the same 1 px border and 10 px radius.
  - The type scale is flat (13/16/20/28) and nothing is in upper case.
  - Screens are left-aligned stacks without a frame: no title band and no footer, and Back sits wherever the screen put it.
  - There are 7 tweens in the whole app and screens change with a hard cut.
  - Notices use `AcceptDialog`/`ConfirmationDialog` windows.
  - HUD numbers sit in identical boxes, so colour carries no meaning.
- **Constraints:**
  - The renderer is GL Compatibility, which also runs on web and Android, so no heavy blur shaders.
  - Small windows get `content_scale_factor` 1.35, and `tests/test_layout.gd` and `tests/hud_fit_check.gd` must keep passing at 800×480 and 1280×720.
  - On the ride screen, arrow keys drive the trainer, which is why every `UI.button` is `FOCUS_NONE` today.
  - `Profile.data.reduce_motion` already exists.
  - `ride_screen.gd` moves nodes between its large and compact layouts (`_relayout`, from `ride-hud-small-windows`), and the restyle must keep that working.
  - Zone colours live in `WorkoutGraph.ZONES` and zone words in `HudFormat.ZONES`.

## Goals / Non-Goals

**Goals:**
- Land the visual identity in `UI` so that screens change mostly by calling different builders, not by restyling each node.
- Keep every existing call site's signature (`UI.button`, `UI.confirm`, `UI.go`, `UI.card`, `UI.metric`, the `C` keys), so the change cannot silently break screens nobody edits.

**Non-Goals:**
- No new autoload, no scene-file (`.tscn`) authoring, no shader-based blur.
- No change to how the HUD reflows in compact windows. Only its look changes.

## Decisions

### 1. Palette: keep the `C` keys, change the values, add three

The existing keys stay, so no call site breaks. They become:

| key | value | use |
|-----|-------|-----|
| `bg` | `0e1729` | screen base, transition colour |
| `panel` | `15233d` | panels, modal body |
| `raised` | `1e3253` | buttons, rows, hovered rows lighten this |
| `border` | `2a4170` | dividers and the slider track only; panels no longer use it |
| `text` / `muted` | `f4f6fb` / `98a6c0` | |
| `accent` / `on_accent` | `f6c619` / `0e1729` | yellow, main action only |
| `ok` / `warn` / `error` | `5fd38d` / `f59e2c` / `ef5b4c` | warn turns orange, so it can't be mistaken for the yellow main action |

New keys: `brand` `5fbf45` (Goat-style green for title bands, selection and focus), `brand_dark` `3d8f2c` (the band's diagonal second tone and pressed green), and `shadow` `050a14` at 0.6 alpha.

The zone colours in `WorkoutGraph.ZONES` keep their hues, because riders learn them. The threshold zone stays yellow. That doesn't break "one yellow action", because zone colour fills data, never buttons.

*Alternative:* keep the warm brown and only add fonts and shapes. Rejected: navy plus green plus yellow is what gives the Goat Simulator energy, and it lets HUD zone colours stand out more than they do on brown.

### 2. Fonts: Barlow Condensed and Barlow (OFL), bundled

- `assets/fonts/BarlowCondensed-ExtraBold.ttf` is the display face: titles, buttons, section labels, HUD numbers.
- `Barlow-Regular.ttf` and `Barlow-SemiBold.ttf` are the text faces.
- Both families cover Latin Extended (French), are licensed under the SIL OFL (licence file next to the fonts, an entry on the credits screen), and come from the Google Fonts repository, downloaded once into the repo.
- Each is wrapped in a `FontVariation` with `opentype_features = {"tnum": 1}`, which `Readable numbers` requires.
- `Theme.default_font` is Barlow Regular, and the display face is set per type variation.

*Alternatives:* Bebas Neue has caps only and one weight, so it can't do body text. Oswald works but is wider, so HUD bars grow. The Godot default font is the status quo and is part of the problem.

**Type scale** (display unless noted): Focal 64, Title 40, Metric 32, Section 22, Button 19, body 16 (text), caption 13 (text SemiBold, muted). The existing variation names (`TitleLabel`, `SectionLabel`, `MetricLabel`, `FocalLabel`, `HudLineLabel`, `MutedLabel`, …) stay, and only their font and size change.

**Upper case:** labels in the display face set `Label.uppercase = true`, which still translates live. `Button` has no such property, so `UI.button` sets `text = tr(text).to_upper()` and turns `auto_translate_mode` off. To keep the language switch live, the profile screen re-opens itself with `UI.go` after `set_locale`. Every other screen is built fresh when it opens.

### 3. Shapes and depth through StyleBoxFlat, no textures

- `UI.box` gains `skew` and `shadow` arguments.
- Panels: border width 0, radius 6, and a hard shadow made with `shadow_size = 1` and `shadow_offset = (0, 4)` in `C.shadow`.
- Primary buttons and title bands: `skew = Vector2(-0.08, 0)` (`StyleBoxFlat.skew`, Godot 4.x) and radius 2. This slant is the playful touch.
- Secondary buttons: `raised` fill, square, no skew.
- Focus: a separate `focus` stylebox with `draw_center = false`, a 3 px border in `brand` and the same radius. This is the only place an outline appears.
- Selected list rows: `brand` fill at 0.9 alpha with dark text, like Goat Simulator's highlighted row.

*Alternative:* nine-patch textures for the slanted shapes. Rejected: they need image assets, blur when scaled at 1.35, and can't be recoloured per state from code.

### 4. New builders in `UI` (shared, used by every screen)

- `UI.title_band(page, title)` is a full-width slanted `brand` band. A second polygon in `brand_dark` makes the diagonal split from the Options screen. The band holds the upper-case title and leaves room on the right for tabs or chips.
- `UI.footer(page, back: Callable, main_text := "", main: Callable = Callable())` puts Back with an "Esc" key hint on the left, the yellow main action on the right, and a muted hint "↑↓ Select · Enter OK" in the middle. It owns the Esc handling (decision 7).
- `UI.screen(parent, title, background, back := Callable())` is extended rather than replaced. It still returns the page `VBoxContainer`. With a title it now builds the title band, and it wraps the content in a centred column (max 960 px) inside a `ScrollContainer`, which `Screen frame` requires. Screens add the footer.
- `UI.list_row(parent, text, detail, pressed)` is a full-width row button: name on the left in the text face, detail on the right in muted, a hover lighten, and the selected state in `brand`. History, routes, workouts and devices lists use it.
- `UI.menu_button(parent, text, pressed)` is the main menu's large button. On hover or focus it tweens `scale` to 1.06 and `rotation` to −1.5°, with the pivot at its centre. Containers set position and size, not scale or rotation, so this is safe inside a `VBoxContainer`.
- `UI.modal(parent, title, body_text := "") -> Modal` is an inner class `Modal extends Control`: a full-rect shade that stops the mouse, a centred card with a title band, a body and a button row. Its API is `add_button(text, kind, on_press)` where kind is `"primary"`, `"danger"` or `"normal"`, `on_cancel: Callable`, and `close()`. Esc calls `on_cancel` (by default `close`). `UI.confirm` keeps its signature and is built on `UI.modal`.

### 5. Motion tokens and helpers in `UI`

- `const FAST := 0.12`, `BASE := 0.2`, `SLOW := 0.32`.
- `UI.tween(node)` returns `create_tween()` with `TRANS_CUBIC`, already set to `EASE_OUT`. Exits call `set_ease(EASE_IN)`.
- `UI.motion_ok()` returns `not Profile.data.reduce_motion`. Every helper checks it and, when false, sets the final state (or does a fade of at most `FAST`).
- **Interaction states:** `StyleBoxFlat` states can't tween. Instead, the `_buttons()` theme sets the static styles, and `UI.button`, `menu_button` and `list_row` connect `mouse_entered`/`focus_entered` to a `FAST` tween of `self_modulate` brightness, or of scale for menu buttons. The style swap gives the instant press feedback the spec asks for, and the tween adds the softness.
- **Screen transitions:** `UI.go` keeps its signature. It adds, once, a `CanvasLayer` (layer 128) with a full-rect `ColorRect` in `C.bg` to `tree.root`, which survives scene changes and is stored in a static var. It fades that cover in over `BASE` with ease-in, calls `change_scene_to_file`, and on `tree.scene_changed` fades it out over `SLOW`. While visible, the cover's `mouse_filter` is `STOP`, so a double click can't change scenes twice. A second `go` during a transition is ignored.
- **Entrance and stagger:** after building, `UI.screen` (deferred) slides the page up from +16 px over `SLOW`. The page is anchored and not inside a container, so its position can be tweened. It also staggers `modulate:a` from 0 to 1 over its direct children (band, column rows, footer) with `min(0.03, 0.25 / n)` per item. Only alpha is staggered, because container children can't be offset. Input works at once, since alpha 0 doesn't block clicks.
- **Show and hide:** `UI.fade_visible(node, on)` replaces bare `visible =` for cards, banners and messages that appear and disappear (HUD banner, climb cards, the heart rate cell, the menu FTP nudge, the install hint). It is a `BASE` alpha tween, and `visible = false` is set only when the tween ends.

### 6. Keyboard navigation without touching the ride screen

`UI.button` keeps `FOCUS_NONE`, so the ride screen, which never calls `UI.screen`, is unchanged. After its content is built, `UI.screen` (deferred) walks its subtree and sets `FOCUS_ALL` on every `BaseButton`, `LineEdit`, `Slider` and `OptionButton`. It then calls `grab_focus()` on the footer's main action if there is one, else on the first button. Godot's built-in `ui_up`, `ui_down`, `ui_focus_next`, `ui_accept` and `ui_cancel` actions do the rest. The main menu doesn't use `UI.screen`'s title path, but it does call `UI.screen`, so it gets the same pass.

*Alternative:* a global static "menus allow focus" flag read by `UI.button`. Rejected: hidden global state, and the ride screen would have to remember to flip it.

### 7. Esc handling

One small inner class `UI.EscCatcher extends Node`, added by `UI.footer` and by every `Modal`, uses `_unhandled_input` to catch `ui_cancel` and call its callable, then `set_input_as_handled()`. Modals are added last, so they get the event first and the screen's Back doesn't also fire. The main menu has no Back, and Esc there does nothing.

### 8. Moving dialogs to `UI.modal`

Five screens call `UI.confirm`: history, profile, ride report (twice), routes and workouts. Every call is a destructive Delete or Discard.

- `UI.confirm` keeps working unchanged once it is rebuilt on `UI.modal`, and it always uses the danger button.
- Only `main_menu.gd` creates dialogs directly, and those move to `UI.modal`: the reset notice, recovery, and the demo card, which today is a hand-made shade and card.
- **Recovery must keep its meaning:** Continue, Save, Discard, and Esc closes without choosing, which keeps the file. So its `on_cancel` is only `close`.
- A destructive action uses kind `"danger"`, a red fill, never yellow.

### 9. Main menu layout

- Full-bleed `home_bg.png` with a navy vignette: a `GradientTexture2D` radial from transparent to `bg` at 0.85, instead of the flat 35 % shade.
- A centred column of `menu_button`s: **RIDE** (yellow, the main action), WORKOUTS, ROUTES, HISTORY, MY RIDER. The count badges move inside the buttons, right-aligned and muted.
- Above the column, the "Cyckling" wordmark in the display face at 72, upper case, with the tagline under it.
- The device status becomes a pill in the top-right: green dot plus names, or a muted "No trainer". Clicking it opens Devices.
- The profile name, Switch, Profile and Devices sit in a slim top-left bar.
- Bottom-left: key hints. Bottom-right: Credits, Try the demo and the version.
- The FTP nudge becomes a slim yellow-edged card above the column, shown with `fade_visible`.

Every existing action stays reachable. Nothing is removed.

### 10. HUD: same node structure, new look

The restyle works inside the structure that `ride-hud-hierarchy` and `ride-hud-small-windows` left: `_top`, the `_hideable` holders, `_relayout` and `_overlay`. Nodes keep their roles, and only builders and styles change.

- **Panels.** `HudPanel` becomes `panel` at 0.82 alpha with no border, radius 8 and the hard shadow.
- **The metrics bar.** `_build_metrics` builds one `HudPanel` holding a row.
  - **The power tile.** A `PanelContainer` with its own `StyleBoxFlat` copy holds the Focal power number, the unit and the target. A 6 px `ZoneGauge` sits under it. `ZoneGauge` is a new ~30-line `Control` in `scenes/zone_gauge.gd`: it draws the zone segments in proportion up to 150 % FTP, from `WorkoutGraph.ZONES`, plus a white marker.
  - **Tile colour.** Each tick, the tile's `bg_color` is tweened (`BASE`) to `WorkoutGraph.zone_colour(pct)` when the zone changes, and only then, so tweens don't pile up. The text is `on_accent` (dark) when the zone colour is lighter than 0.6 luminance, else `text`, which keeps 4.5:1. With no power, the tile shows `raised` and the gauge hides its marker.
  - **The cells.** `UI.metric` gains an optional `icon` argument, which adds a 18 px tinted icon before the caption. `UI.metric` is used for speed, cadence and heart rate, and the existing `_ride_line` turns into two cells: time (clock icon) and distance. Heart rate uses `error` as its tint.
- **The workout banner.** `_banner_panel` sits right under the metrics bar, as today. Under the text it adds a `ProgressBar` (no percentage, 8 px, `fill` stylebox recoloured per block) driven by the player's elapsed and duration. On a block change (the existing `_note_workout` path):
  - the text slides in, by tweening `_banner.position.x` from +24 inside a `Control` wrapper, since it isn't sorted by a container;
  - the bar flashes, by tweening `self_modulate` to 1.6 brightness and back over `SLOW`.
  - The 3-2-1 pulse stays.
- **Route banner.** It keeps its grade number and profile, and only gets the new panel and display face.
- **Buttons.** Controls use `UI.button`, so they restyle automatically. Finish keeps its hold fill, recoloured to `error` at 0.35.
- **Icons.** New white SVGs, 24×24 with a 2 px stroke in the style of the existing ones: `bolt`, `speed`, `cadence`, `clock`, `distance`, `mountain`, `back`, `chevron`. `heart` exists already.

### 11. Charts

`PowerStrip` and `WorkoutGraph` keep their logic. Their backgrounds come from the panel, axis and label colours move to `C.muted` and `C.border`, and labels use the text face at 13. `ZoneGauge` reads the same `WorkoutGraph.ZONES`, so the tile, the gauge and the charts can't drift apart.

## Risks / Trade-offs

- **[Upper-case text is longer, and French longer still]** Labels and buttons could overflow at 800×480. → Condensed type offsets most of it. `test_layout.gd` and `hud_fit_check.gd` run in both languages at both sizes, and buttons get `text_overrun_behavior = TRIM_ELLIPSIS` inside fixed rows.
- **[`tnum` missing or broken in the chosen cut]** Numbers would jiggle. → Task 1 checks it with a width assertion ("111" vs "888"). Fallback: keep the font and set a `custom_minimum_size.x` on metric values from the width of "888".
- **[The transition cover outlives a failed scene change]** It would block all input. → If `change_scene_to_file` returns an error, the cover fades out at once and the error is pushed.
- **[Tweens on freed nodes]** A screen can close mid-stagger. → Tweens are created with `node.create_tween()`, which Godot kills with the node, never with `tree.create_tween()`.
- **[Focus walk catches HUD-like widgets on menu screens]** For example the `my_rider` 3D preview. → The walk only touches `BaseButton`, `LineEdit`, `Range` and `OptionButton`.
- **[Skewed styleboxes clip text at small sizes]** → The skew is small (−0.08) and horizontal content margins grow by `abs(skew) * height`.
- **[Merge conflict with in-flight HUD changes]** → Sequencing (see proposal). Start the HUD tasks only once `ride-hud-small-windows` is finished.
- **[Performance on web and Android]** Many simultaneous tweens. → At most one stagger per screen, HUD tweens only on a zone or block change (not per frame), and no shaders.

## Migration Plan

- No saved data changes.
- The new fonts and icons are added files.
- Rollback means reverting `ui.gd` and the screen edits. Nothing else depends on the new builders.
