# Design

## Context

See proposal.md for the motivation. `ride_screen.gd` builds one `VBoxContainer` page: the top row (controls, metrics, info), the banner, the climb row, a spacer, the bottom row (lap card, Camera and "?", message) and the chart strip. `_fit()` already switches compact details on `UI.is_compact`. `ride-hud-hierarchy` added `_holder()` place-keepers for auto-hide, and one labelled harder/easier pair. A real 800×480 window is 593×356 logical (`UI.SMALL_WINDOW_SCALE` 1.35). At that size the page's minimum height is about 470 and the top row's minimum width is about 750.

## Goals / Non-Goals

**Goals:**
- Fit 593×356 logical with the existing builders.
- Build the controls once and move them between the card and the "More" card, so callbacks and state are never duplicated.

**Non-Goals:**
- A separate phone layout.
- The climb, summit and sprint cards during a climb or sprint: they add a row and can still push a 593×356 HUD past the window. The fit check covers the start of each ride only.
- Changing scale factors or thresholds.

## Decisions

Measured at 593×356 logical there are 324 × 561 px inside the margins. The metrics card needs 408 × 131, the chart strip 300 × 78, the lap card about 90 × 75 (without "best"), and a one-line banner about 45 tall. A stacked flow with the controls in it cannot fit, so the compact layout takes the controls and the message out of the flow.

**1. Re-parent instead of rebuilding.** `_fit()` moves existing nodes with `reparent()` when the compact flag changes, so callbacks and the state `_process` updates are never duplicated:
- **The controls card's holder** (from `_holder()`) moves between the top row and an overlay layer. The overlay is a full-rect `Control` with `MOUSE_FILTER_IGNORE`, and the card is placed below the metrics card.
- **The secondary rows** (time of day, effort, Skip/+1 min, ERG, labelled pair) live in one `VBoxContainer`. It moves between the controls card and a centred "More" card built like the key list in `_build_overlays`.
- **Camera and "?"** (`view_buttons`) move from the bottom row into a second button row of the controls card. That row also holds "More" and is shown only when compact.
- **The chart strip** moves from the page into the bottom row, after the lap card, with `SIZE_EXPAND_FILL`.
- **The message box** moves into the overlay layer, centred just above the bottom row.

*Alternative:* build both layouts and toggle visibility. That was rejected because it doubles every button and label.

**2. The overlay doesn't reserve space.** In compact windows the controls cover the banner or climb card while shown. They auto-hide 4 s after the last input while recording, and stay while waiting or paused, when the rider is looking at them anyway.

**3. Compact banner.** In a workout, `_banner_next` is hidden and `_banner` shows `now · next` with `OVERRUN_TRIM_ELLIPSIS`, its width set to the window minus margins. On a route, the grade and a column holding the text and a 30 px profile sit side by side.

**4. Compact lap card** hides `_lap_best` and sets the minimap to 90 × 56.

**5. Fit check.** `tests/hud_fit_check.gd` (task 1.1) builds the HUD in a `SubViewport` with the autoloads present, and checks `LayoutCheck.problems` and the page's minimum size at 593×356 and 1280×720, waiting and riding.

## Risks / Trade-offs

- **[Risk]** `reparent()` during `_fit()` while a "More" card is open. → Close the "More" card before moving rows.
- **[Risk]** The auto-hide holders from `ride-hud-hierarchy` keep a stale minimum size across a re-layout. → Reset `custom_minimum_size` in `_fit()` and show the controls whenever the layout changes.
- **[Trade-off]** On a small window, effort and the pair need two taps ("More", then −/+). The Up/Down keys and the controller still change them in one press.
