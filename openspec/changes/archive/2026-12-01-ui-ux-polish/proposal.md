# Proposal

## Why

Every screen still uses Godot's default grey theme, live numbers are one line of text, and a finished ride is a one-line summary. The app works, but it is hard to read from the saddle and doesn't feel finished. Reviewing Tour du Pain's guides and screenshots (see `TODO.md`, "UI/UX lessons") gave a clear, proven direction: one warm visual language, one focal number, a stable HUD layout, list/detail screens and a proper ride report.

## What Changes

- A design system as a Godot Theme: warm dark panels, one golden accent kept for primary actions, status colours, a type scale with tabular numbers, rounded cards, chips, and a minimum touch target size. Applied to every screen.
- Home becomes a floating panel over a scene, with the primary "Ride" action, an inline device status row, and counts.
- The ride HUD gets a fixed layout: a metrics card (power as the focal number, then speed, cadence, heart rate, with % FTP, W/kg, elapsed and distance), a control stack with an ERG/level card, a lap card, a zone-coloured chart strip at the bottom (workout blocks or the last 10 minutes, with live power), and contextual banners (current/next block, route progress). It has a compact layout for narrow or short windows.
- A ride report screen after each ride and from the history: 4 big numbers, power and heart rate chart, laps with the best lap marked, time in zones, and Save / Discard / Export actions.
- The workouts screen becomes list/detail with filter chips, rows with a mini chart, and a detail panel with 4 stats, a chart and a sticky "Start workout".
- The devices screen shows a card per device with a status colour, what the device supports, a wake hint, and a "ready" banner.
- Out of scope (kept in `TODO.md` as separate changes): starting on the first pedal strokes, auto-pause, FTP from the ramp test, camera views, graphics presets, workout import, demo mode, ride card images.

## Capabilities

### New Capabilities
- `app-theme`: the shared visual language (colours, type, components, touch targets) and responsive layout rules used by every screen.
- `ride-hud`: what the rider sees during a ride and where: metrics card, control and mode card, lap card, chart strip, contextual banners, compact layout.
- `ride-report`: the screen shown for a finished or saved ride.

### Modified Capabilities
- `workout-library`: the library screen's list/detail layout, filter chips and per-row information.
- `trainer-connection`: how each device's status and capabilities are shown on the devices screen.

## Impact

- New `ui/theme.tres` (or a theme built in code), shared UI components, and rewritten screen scripts under `scenes/`.
- No change to recording, export, protocols or file formats.
- Driven screenshot checks at 1280×720, 1024×768 (tablet) and 800×480 (short window), on desktop and web.
