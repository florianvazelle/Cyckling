# Proposal

## Why

The menus and the ride HUD work, but they look like a prototype. Every screen is a left-aligned stack of identical rounded buttons in Godot's default font. Brown panels have 1 px borders on everything. Titles, buttons and body text barely differ in weight, and screens appear and vanish with no transition. Native-looking `AcceptDialog`s break the style. On the HUD, the metrics are plain numbers in boxes that all look the same, with no colour to show intensity. The rider has to read words to know which zone they are in.

We want Cyckling to look and feel like a released game: menus as bold and playful as Goat Simulator's, and a HUD as compact and colourful as Zwift's. The menus and the HUD should clearly belong to one product.

## What Changes

- **A new visual identity in the shared design system (`UI`)**:
  - A deep navy base with a bold "brand green" for chrome (title bands, selected rows, focus) and a yellow reserved for each screen's single main action. This replaces the warm brown palette.
  - Two bundled OFL fonts: a heavy condensed display face, upper case, for titles, buttons and HUD numbers, and a clean sans for body text. Numbers use tabular figures.
  - Panels lose their 1 px borders and gain depth from fill contrast and a hard offset shadow. Primary buttons and title bands get a slight slant, which carries the playful Goat Simulator character.
  - Spacing, type and motion tokens that every screen builds from.
- **Menus and screens redesigned on that system**:
  - The main menu becomes a centred stack of large slanted buttons over the home picture. The selected button grows and tilts. Keyboard hints sit in the bottom-left corner.
  - Every screen gets a green title band, a consistent content width and a fixed footer with Back on the left and the main action on the right.
  - Lists and settings use full-width rows with a clear hovered or selected row, like Goat Simulator's options list.
- **Themed modals**: one `UI.modal` builder replaces every `AcceptDialog` and `ConfirmationDialog`. It has a green header band, a navy body and a button row, and it pops in over a fading shade. Esc closes it. The rules about what closing means stay as they are.
- **Keyboard navigation in menus**: arrow keys, Tab, Enter and Esc move through, activate and back out of every menu screen, with a visible focus state. The ride screen keeps its arrow-key trainer bindings and its unfocusable buttons.
- **Motion**:
  - Screens cross-fade and slide when they change.
  - Content enters with a short stagger.
  - Buttons have hover, pressed and selected states that animate.
  - Modals scale in.
  - All of it follows one set of durations and easings and is skipped when "Reduce motion" is on.
- **A Zwift-style HUD on the same system**:
  - The top-centre metrics bar has a hero power tile coloured by the live power zone, with a zone gauge under it, and compact cells with icons for speed, cadence, heart rate, time and distance.
  - The workout banner joins that bar as a block progress bar in the block's zone colour, with the time left. Entering a new block slides it in and flashes it in the new zone's colour.
  - Translucent navy panels without borders and a new set of metric icons.
  - Zone colours are shared by the gauge, the banner and the charts.
- Out of scope:
  - New features, screens or settings, and changes to ride logic, recording, trainer control or the 3D world.
  - Gamepad support. Hints show keyboard keys only.
  - Phone portrait layouts. The compact layouts from `ride-hud-small-windows` are kept and restyled, not reworked.
  - Animated number counting on live values, because it hurts readability on a bike.

## Capabilities

### New Capabilities
- `ui-motion`: how screens, modals, menus and HUD elements animate. This covers shared durations and easings, screen transitions, entry stagger, interaction states, and reduced motion.

### Modified Capabilities
- `app-theme`:
  - The visual language: palette, fonts, borderless panels, slanted primary shapes, and one yellow main action.
  - New requirements for themed modals and keyboard navigation in menus.
- `ride-hud`:
  - New requirements for a zone-coloured power tile and gauge, a workout banner shown as a zone-coloured progress bar, a visible zone change on block entry, and icon-labelled metric cells.
  - "Readable over the 3D world" now requires borderless navy panels.

## Impact

- `scenes/ui.gd`: the palette, fonts, theme, new builders (`modal`, `title_band`, `footer`, `list_row`, menu button, transitions) and motion tokens. Every screen picks up most of the change from here.
- Screens laid out again on the new builders:
  - `main_menu.gd`, `profile_screen.gd`, `profile_picker.gd`, `my_rider.gd`, `devices_screen.gd`, `supported_trainers.gd`
  - `workouts_screen.gd`, `routes_screen.gd`, `history_screen.gd`, `ride_report.gd`, `credits.gd`
- Dialog call sites move to `UI.modal`: `main_menu.gd`, `workouts_screen.gd`, `history_screen.gd`, `routes_screen.gd`, `profile_screen.gd`, `ride_report.gd`.
- `scenes/ride_screen.gd`: the metrics bar, banner and panel styles. `power_strip.gd` and `workout_graph.gd` share the zone colours.
- New assets:
  - Two OFL font families under `assets/fonts/` with their licence files, also listed on the credits screen.
  - New white SVG icons in `assets/ui/icons/` (bolt, speed, cadence, clock, distance, mountain, back, chevron).
- Tests: `tests/test_layout.gd` and `tests/hud_fit_check.gd` must still pass at 800×480 and 1280×720. French rows in `assets/i18n/strings.csv` for any new strings.
- Sequencing: this lands after `ride-hud-hierarchy` is archived and `ride-hud-small-windows` is finished, because all three edit `ride_screen.gd` and `ride-hud`.
