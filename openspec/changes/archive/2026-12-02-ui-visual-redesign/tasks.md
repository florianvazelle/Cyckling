# Tasks

Run tests with `just test` (unit tests, then `tests/hud_fit_check.gd`).

For visual checks, capture each screen named in a task at 1280×720 and at 593×356 logical (a real 800×480 window), in English and French, and compare against the references in `~/Downloads/cycle-refs/ui` (menus) and `~/Downloads/cycle-refs/hud` (HUD).

Before group 7: `ride-hud-hierarchy` must be archived and `ride-hud-small-windows` finished (see proposal, Impact).

## 1. Foundations: fonts, palette, shapes

- [x] 1.1 Download Barlow Condensed ExtraBold, Barlow Regular and Barlow SemiBold (OFL) from the Google Fonts repository into `assets/fonts/` with `OFL.txt`, run `just import`, and add a "Barlow fonts" line to `credits.gd` `FIXED`. Verify: the fonts import without errors and the credits screen lists them.
- [x] 1.2 In `scenes/ui.gd`:
  - Set the new `C` values and add `brand`, `brand_dark` and `shadow` (design 1).
  - Wrap the fonts in `FontVariation`s with `tnum`, set the default font, and move every label variation to the type scale (design 2).
  - Add a test to `tests/test_layout.gd` asserting that "111" and "888" have the same width in `FocalLabel` and `MetricLabel`, and that "É" is drawn by the display font.

  Verify: `just test` passes, including the new test.
- [x] 1.3 Extend `UI.box` with `skew` and `shadow`:
  - Panels: borderless, radius 6, with the hard shadow.
  - `PrimaryButton`: yellow, skewed. Add a `DangerButton` variation, red and skewed.
  - Secondary buttons: square `raised` fill. Add the `focus` outline in `brand`.
  - `HudPanel`: borderless at 0.82 alpha.
  - Chips, `LineEdit`, slider and `CheckButton` restyled to match.

  Verify: on a capture of the profile screen no panel has an outline, the main action is the only yellow control, and a focused control shows the green outline.
- [x] 1.4 Make `UI.button` upper-case its text (`tr(text).to_upper()`, auto-translate off), and make the profile screen re-open itself after a language change. Verify: switching to French on the profile screen shows every button in upper-case French at once, and `tests/test_language.gd` passes.

## 2. Motion system

- [x] 2.1 Add `FAST`/`BASE`/`SLOW`, `UI.tween`, `UI.motion_ok()` (reads `Profile.data.reduce_motion`) and `UI.fade_visible(node, on)` (design 5). Add a test that, with `reduce_motion` on, `fade_visible(node, false)` hides the node within one `FAST` interval and that no tween runs longer than 0.4 s. Verify: `just test` passes.
- [x] 2.2 Add the hover, focus and press tweens to `UI.button`, `UI.chip` and the new row and menu builders. Disabled buttons don't animate. Verify: in the running app, hovering a button lightens it smoothly, pressing it changes its look in the same frame, and a disabled button doesn't react.
- [x] 2.3 Make `UI.go` fade through a root `CanvasLayer` cover, ignore a second `go` while one is running, and drop the cover at once when `change_scene_to_file` fails (design 5). Verify: Main menu → Workouts → Back shows a fade through navy with no white or grey frame. Double-clicking a menu button opens one screen. With reduce motion on, the change is a fade of at most 0.12 s.
- [x] 2.4 Add the page slide and the alpha stagger to `UI.screen` (deferred, skipped with reduce motion). Verify: History with 40 rides staggers in within 0.25 s, and clicking the first row during the stagger opens that ride.

## 3. Screen frame, rows, modals, keyboard

- [x] 3.1 Add `UI.title_band` and `UI.footer` (Back with "Esc", main action on the right, key hints in the middle), and extend `UI.screen` with the centred 960 px column inside a `ScrollContainer` (design 4). Verify: `tests/test_layout.gd` still passes at 800×480 and 1280×720.
- [x] 3.2 Add `UI.list_row` with hover and the selected `brand` state. Verify: a row in a capture of the routes screen shows its name left, its detail right, and a green selected state.
- [x] 3.3 Add `UI.modal` / `Modal` with `add_button(text, kind, on_press)`, `on_cancel` and `close`, a pop-in of scale 0.96→1 plus fade (`SLOW`), and the shade fade. Rebuild `UI.confirm` on it with a danger button. Add `UI.EscCatcher` (design 7). Add a test that builds a modal, sends `ui_cancel`, and asserts that `on_cancel` ran once and the screen's Back didn't. Verify: `just test` passes, and deleting a ride in History shows the themed modal with a red Delete.
- [x] 3.4 Add the deferred focus walk and the initial `grab_focus` to `UI.screen` (design 6). Verify: on Workouts, Down/Up move a visible green focus, Enter activates, Esc returns to the main menu, and on the ride screen Up still acts as "harder" with no button focused.

## 4. Main menu

- [x] 4.1 Add `UI.menu_button` (scale 1.06 and −1.5° on hover or focus, pivot at centre), then rebuild `main_menu.gd` to design 9: vignette, wordmark, a centred column (yellow RIDE, then Workouts, Routes, History, My rider with counts), device pill, profile bar, hint corner, Credits/Demo/version corner, and the FTP nudge card with `fade_visible`. Verify: every action that existed before is still reachable (Ride, FTP nudge, devices, Workouts, Routes, History, My rider, Switch, Profile, Devices, Demo, Credits, install hint), and a 1280×720 capture beside the Goat Simulator references shows the centred, slanted, bold style.
- [x] 4.2 Move the reset notice, the unfinished-ride recovery and the demo choice to `UI.modal`. Recovery keeps Continue, Save and Discard, and Esc closes it without choosing. Verify: with an unfinished ride file present, Esc closes the modal and the file is offered again on the next launch, while Save and Discard behave as before.

## 5. Menu screens on the new frame

Each task: title band, footer (Back plus the main action, if any), `list_row` for lists, and every dialog through `UI.modal`. Verify each with captures at both sizes and in both languages, and confirm that every control from before is present.

- [x] 5.1 `workouts_screen.gd`: the list as rows, chips in the title band, the workout graph in a panel, Ride as the footer main action.
- [x] 5.2 `routes_screen.gd` and `history_screen.gd`: lists as rows, Delete through `UI.confirm`.
- [x] 5.3 `ride_report.gd`: four big numbers in the display face, the chart in a panel, Save as the main action, Discard and Delete as danger confirms.
- [x] 5.4 `profile_screen.gd`: settings as full-width rows (label left, control right, like the Goat Simulator Options screen), grouped under section headings.
- [x] 5.5 `devices_screen.gd` and `supported_trainers.gd`: device rows with signal icons and status colours, and filter chips.
- [x] 5.6 `profile_picker.gd`, `my_rider.gd` and `credits.gd`: frame and footer. In `my_rider`, the 3D preview keeps its place.
- [x] 5.7 Add French rows for every new string ("Esc", the key hints, "No trainer", the modal titles) in `assets/i18n/strings.csv`. Verify: `tests/test_language.gd` passes.

## 6. Shared HUD parts

- [x] 6.1 Add the new icons (`bolt`, `speed`, `cadence`, `clock`, `distance`, `mountain`, `back`, `chevron`) to `assets/ui/icons/` as white 24×24 SVGs with 2 px strokes, and give `UI.metric` an optional `icon` argument. Verify: `just import` is clean, and a metric built with an icon shows it tinted before its caption.
- [x] 6.2 Add `scenes/zone_gauge.gd` (`ZoneGauge`), which draws `WorkoutGraph.ZONES` up to 150 % FTP plus a marker, with no marker when the value is null. Add a test that the marker x for 100 % FTP falls inside the threshold segment. Verify: `just test` passes.
- [x] 6.3 Restyle `power_strip.gd` and `workout_graph.gd` (muted axes, text face at 13, no own background). Verify: the workout and free captures show the charts on the HUD panel with readable labels.

## 7. Ride HUD

- [x] 7.1 Rebuild `_build_metrics` as the metrics bar: the power tile with its own stylebox, the zone gauge, then speed, cadence, heart rate (red, `fade_visible` on its first value), time and distance cells with icons (design 10). Keep the target beside power and the "On feel" badge. Verify: `hud_fit_check.gd` passes at both sizes, and the free ride demo shows the tile changing colour as effort changes.
- [x] 7.2 Tween the tile's colour only when the zone changes, pick dark or light text by luminance, and use the neutral `raised` colour with no power. Verify: at 200 W with a 200 W FTP the tile is in the threshold colour with dark text, and dropping from 260 W to 120 W cross-fades within about 0.3 s.
- [x] 7.3 Add the block `ProgressBar` to the workout banner, recoloured per block. On a block change, slide the text in and flash the bar, keeping the 3-2-1 pulse, and with reduce motion change the colour only. Verify: the workout demo shows the bar filling, and a block change slides and flashes once.
- [x] 7.4 Use `fade_visible` for the banner, the climb, summit and sprint cards, and the message. Restyle the route banner and lap card on the new panels. Verify: the climb demo shows the climb card fading in and out, and `hud_fit_check.gd` passes for all three demos at both sizes.

## 8. Integration checks

- [x] 8.1 Run `just test` in English and French. Capture every screen and the three HUD demos at 593×356 and 1280×720, with reduce motion off and on. Verify:
  - 0 test failures and an empty `LayoutCheck`.
  - No outline on panels, and one yellow control per screen.
  - Every screen works with the keyboard only.
  - With reduce motion on, there are no slides, scales or tilts.
- [x] 8.2 Export the Web preset and open it in a browser. Verify: the fonts load offline, screen transitions are smooth, and the main menu and HUD hold 60 fps on the test machine.

## Workflow follow-up

- Archive after review, then run `/impeccable critique` on the main menu and the HUD and compare with the 25/40 HUD score from 2026-12-01.
