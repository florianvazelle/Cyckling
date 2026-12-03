# Tasks

## 1. Design system

- [x] 1.1 Build the theme and components in `scenes/ui.gd` (tokens, panel/card, primary/secondary buttons, chips, status, metric with tabular figures, section) and apply it in `UI.screen()`; verify all screens load and a screenshot shows the theme on every screen
- [x] 1.2 Add the layout check script (overlapping visible controls, controls under 44 px) and the compact-layout thresholds; verify it reports problems on a deliberately broken test scene and none on the themed main menu

## 2. Ride HUD

- [x] 2.1 Build the HUD layout (metrics card, control stack and mode card, lap card, banner, chart strip with `WorkoutGraph` extensions and `PowerStrip`, translucent panels, compact layout) and move the ride screen onto it; verify unit tests for the compact thresholds and the banner text, and the driven workout and free ride runs still pass
- [x] 2.2 Screenshot the HUD in a free ride, a workout and a route at the 3 sizes; verify no overlaps or small controls are reported

## 3. Ride report

- [x] 3.1 Add `RideMetrics.time_in_zones` and the best-lap rule, and store the workout segments in the ride; verify with unit tests (zones of a steady ride, best lap among equal laps, a ride without a workout)
- [x] 3.2 Build the report screen for after a ride and from the history (title, 4 numbers, chart with target, laps with Best, zones, actions per mode); verify by a driven run of both modes and screenshots

## 4. Screens

- [x] 4.1 Restyle Home (floating card, status row, counts, background render), Devices (cards, status colours, wake hint, ready banner), Workouts (list/detail, chips, mini charts, sticky Start), Profile and History; verify by screenshots at the 3 sizes with no layout check problems
- [x] 4.2 Web build check in Chromium at 1280×720 with the fake Bluetooth trainer (devices card, ready banner, HUD); verify by screenshots and no console errors

## Workflow follow-up

- Judging the look and feel needs a person: review the screenshot set before archiving.
- Sync specs and archive after the tasks pass.
