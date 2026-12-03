# Proposal

## Why

A design critique of the ride HUD (`.impeccable/critique/2026-12-01T17-20-18Z__scenes-ride-screen-gd.md`, 25/40) found that the hierarchy is upside down for a rider looking from the saddle. The controls card is the largest thing on screen. Power loses its large focal size whenever a window is under 560 px tall, which includes most laptop and tiled windows. Elapsed time and distance are 13 px muted text. The banner gives the next block before the current target. Finish sits next to Lap with no guard, so a misclick mid-interval ends the ride. This change makes the numbers the HUD and moves the controls into the background.

## What Changes

- **Readable HUD type (theme first)**:
  - Power stays the large focal number unless the window is narrow (under 900 px wide). A short window no longer shrinks it.
  - Elapsed time and distance move from 13 px muted text to a readable line in the text colour.
  - Units sit on the number's baseline.
- **Target beside power**: during a workout block with a watt target, the target appears next to the power number ("/ 180 W"), so comparing the two takes one glance.
- **No dead heart rate column**: the heart rate tile is hidden until a heart rate value arrives during the ride.
- **Controls hide while riding**:
  - Once the ride is recording, the controls card and the Camera and "?" buttons fade out after about 4 s without input.
  - They come back on pointer movement, a tap, a ride key or a controller button.
  - They stay shown before the start, while paused and while the key list is open.
- **Safe Finish**:
  - Finish moves to the end of the controls row, set apart from Lap.
  - Finish needs a press-and-hold of about 1 s, with a fill that shows the progress. A quick press only shows the hint "Hold to finish".
  - Workout completion and the demo still finish by themselves.
- **Pause and lap keys**: Space pauses and resumes, and L marks a lap. Both are listed in the "?" card. There is no Finish key.
- **One labelled harder/easier pair**:
  - The trainer-side − and + (gear, workout intensity, ERG target or resistance level) become one pair. A label always says what the pair changes right now: "Gear 12/24", "Intensity +5 %", "ERG 180 W" or "Level 30 %".
  - The simulated rider's effort stays a separate pair labelled "Your effort".
  - The controller, keys and buttons all follow one rule for which setting they change.
- **Banner shows now first**:
  - Workout: "Sweet spot 1 of 2 · 9:58 left · target 180 W", with "Next: 5:00 easy at 138 W" on a smaller second line.
  - Route: the gradient is a large number beside the profile. The banner no longer repeats the distance left, which the lap card already shows.
- Out of scope:
  - Moving the banner off the horizon.
  - The idle-state time-of-day chips.
  - Sprint cards from `free-ride-sprints`, which slot into the same card row unchanged.
  - The ride report.
  - Any new setting to turn auto-hide off.

## Capabilities

### New Capabilities
- None.

### Modified Capabilities
- `ride-hud`: these requirements change:
  - Metrics card: focal power at any height, readable time and distance, target beside power, heart rate hidden without a source.
  - Control and mode card: auto-hide, Finish hold, one labelled harder/easier pair.
  - Contextual banners: the current block first, the next block on its own line, a prominent gradient, no repeated distance left.
- `ride-keys`: these requirements change:
  - New Space (pause) and L (lap) keys.
  - The key list includes them.
  - Harder/easier follows the same single rule as the HUD and controller.
  - Any ride key or tap reveals the hidden controls.
- `app-theme`: Readable numbers gains a rule that the unit sits on the number's baseline.

## Impact

- `scenes/ui.gd`: a HUD line label variation, and the unit baseline in `UI.metric`.
- `scenes/ride_screen.gd`: metrics layout, the `_fit()` rule, controls auto-hide, Finish hold, the merged harder/easier pair, the banner's second line.
- `scripts/ride_keys.gd`: Space and L entries, and a single harder/easier target shared with `_on_control`.
- `scripts/hud_format.gd`: workout banner split into now and next, and a label for the harder/easier pair. `free-ride-sprints` (archived) changed this file just before, so re-read it first.
- `scenes/free_ride_world.gd`: the route banner text without "left", with gradient passed separately.
- `tests/test_layout.gd`: banner text, compact/focal rule, the harder/easier label, and a clean layout at 800×480 with the controls shown.
- French rows in `assets/i18n/strings.csv`.
