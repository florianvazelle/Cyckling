# Proposal

## Why

A real 800×480 window shows the ride HUD at 593×356 logical pixels, because small windows get the 1.35 content scale. At that size the HUD runs off the right and bottom edges, and Camera and "?" fall outside the window. That breaks the `app-theme` rule that every screen is usable at 800×480. The problem was there before `ride-hud-hierarchy` and is still there after it. Small laptops, tiled windows and phones in landscape all hit it.

## What Changes

- **Controls float in small windows**: under 900×560 logical, the controls card stops taking a row and floats over the HUD just below the metrics card. It shows Pause or Resume, Lap and Finish, then More, Camera and "?". "More" opens the rest (time of day, effort, Skip, +1 min, the harder/easier pair, ERG) as a card over the HUD, closed by Esc, "More" again or Close. The controls already hide while riding (`ride-hud-hierarchy`), so they cover the banner only while the rider is reaching for them.
- **A shorter HUD**: in small windows the message floats above the bottom row, and the lap card and chart share one row. The lap card drops "best", and on routes the minimap is smaller. The workout banner fits on one line, cut with an ellipsis. On routes the gradient sits to the left of a thinner profile.
- Out of scope:
  - Phone portrait layouts.
  - Changing the 1.35 content scale or the compact thresholds.
  - The climb, summit and sprint cards while a climb or sprint is on: they add a row and can still overflow a 593×356 HUD.

## Capabilities

### New Capabilities
- None.

### Modified Capabilities
- `ride-hud`: a new requirement that the HUD fits a real 800×480 window with every control reachable, and that the controls collapse there.

## Impact

- `scenes/ride_screen.gd`:
  - The `_fit()` layout switch: collapsed controls, the "More" card, a one-line banner, a wrapping metrics row.
  - The `_hideable` holders and the auto-hide from `ride-hud-hierarchy`, which must include the "More" card.
- `tests/test_layout.gd`: a headless build of the ride HUD at 593×356 logical, with `LayoutCheck` and a check that the page fits.
- French rows for "More" in `assets/i18n/strings.csv`.
- Depends on `ride-hud-hierarchy` (the labelled pair, auto-hide, Finish hold).
