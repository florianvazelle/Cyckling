# Design

## Context

Screens are plain Godot Controls built in code through `scenes/ui.gd` helpers, with no theme. The free ride reuses the ride screen as its HUD. `WorkoutGraph` and `ElevationProfile` draw charts. See proposal.md for motivation, `TODO.md` ("UI/UX lessons") for the reference material, and the spec deltas for behavior.

## Goals / Non-Goals

**Goals:**
- One theme and a handful of components, so screens stop styling themselves.
- A HUD layout that is the same in every kind of ride and degrades to a compact layout.

**Non-Goals:**
- New ride behavior (start on pedal, auto-pause, FTP estimate), camera views, graphics presets. These are listed in `TODO.md` for later changes.
- Copying Tour du Pain's look one to one: we take the principles (warm dark, one accent, one focal number), not its branding.

## Decisions

### Theme in code, set once on the root
`UI.theme()` builds a `Theme` (cached) and `UI.screen()` assigns it, so every existing and future screen gets it. Built in code rather than a `.tres` so tokens sit in one readable file next to the components.

Tokens:
```
bg        #1c1613   panel     #2a211c (alpha 0.92 over 3D)   border  #4a3b31
text      #f3ece4   muted     #a8998b   accent  #e9a23b (text on accent #1c1613)
ok        #6cc070   warn      #e8c547   error   #e0634f
zones     #8a8f98 #3d8fd6 #3fb36b #e8c547 #ef8a3a #e0503f #9b6bd6
radius 10, border 1 px, spacing 8/12/16/24, min control 44 px
type      label 13, body 16, title 28, metric 34, focal 64 (tabular figures)
```
Tabular figures: the default font (Open Sans SemiBold) already has equal digit advances (checked: every digit is 18 px at size 32), so no font variation or extra font is needed.

### Components (in `scenes/ui.gd`)
- `card(parent)` → PanelContainer with the panel style.
- `primary_button`, `button` (secondary), `chip(text, on)`, `status(text, kind)`.
- `metric(parent, label, unit, size)` returns a small object to set the value: label above, number, unit suffix.
- `section(parent, title)`.
`UI.button` stays as the secondary style, so current screens keep working while they're migrated.

### HUD layout (`scenes/ride_hud.gd`)
The ride screen becomes a HUD scene of anchored containers:
```
+------------------------------------------------------------------+
| [|| > ■]  [ POWER 250 W  | speed | cadence | HR ]                  |
| [ERG card]      % FTP · W/kg · elapsed · distance                   |
|            [ banner: block now / next  or  route progress ]          |
|                                                                      |
| [lap card]                                                           |
| [============ chart strip: workout blocks / last 10 min ===========] |
+------------------------------------------------------------------+
```
Compact layout (width < 900 or height < 560): metrics shrink to power + one row, the control stack moves into a single row, and the chart strip is half height. Driven by `size_changed` on the viewport.

The project stretches a 1152×648 base with `canvas_items`/`expand`, so the logical size never drops below the base, and without help the thresholds would never trigger on small windows (everything would just get smaller). So when the real window is under 900×560 px, `UI` raises the root `content_scale_factor` to 1.35: controls keep a tappable physical size, the logical size falls under the thresholds, and screens switch to their compact layout. Screens decide with `UI.is_compact(viewport size)`.
The chart strip reuses `WorkoutGraph`, extended with an FTP label, a time axis, and a power polyline from recorder samples. A new `PowerStrip` draws the last 600 samples in zone colours when there's no workout.

### Ride report (`scenes/ride_report.gd`)
A screen fed with a ride dictionary and a mode (`after_ride` or `history`). Zone times come from `RideMetrics` (new `time_in_zones(power, ftp)` using the 7 Coggan zones). The best lap is the shortest moving time among laps of the same distance within 1 %; otherwise the highest average power. The chart is a `PowerStrip` over the whole ride plus the target line rebuilt from the workout segments stored in the ride (`ride.workout`, stored from now on; older rides show no target).

### Screens
- Home: a floating card at the left over a static render of the free ride world (a screenshot taken by the driver at build time and bundled, not a live 3D scene, keeping menus light).
- Workouts: chips from `WorkoutLibrary.templates()` goals and the length buckets; rows draw a 60×18 mini `WorkoutGraph`.
- Devices: `card` per device with status colours. The ready banner shows when a controllable trainer is connected.
- Profile and history adopt cards and sections. History rows open the report.

### Verification
Unit tests for the new pure parts (zone times, best lap, compact layout switch thresholds). A driven run captures every screen at 1280×720, 1024×768 and 800×480 on desktop, plus the web build at 1280×720. A check script reports overlapping visible controls and buttons under 44 px.

## Risks / Trade-offs

- [Rewriting the ride screen touches workouts and free ride] → The HUD keeps the ride screen's public calls (`finish_ride`, workout panel hooks). The existing driven runs (workout, free ride) are rerun.
- [The default font may not support `tnum`] → Checked first, with a fallback font.
- [Static home background goes stale as the world changes] → It's re-rendered by the screenshot driver when the world changes.
