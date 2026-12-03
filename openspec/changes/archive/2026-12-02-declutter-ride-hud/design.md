# Design

## Context

All the HUD code is in `scenes/ride_screen.gd`. It builds one page column:

- the top row: the controls holder, a spacer, the metrics card, a spacer, the `_info` trainer card
- the banner row
- the climb row: the climb, summit, sprint, sprint-result and area cards
- an expanding middle
- the bottom row: the lap card, the `_view_holder` with Camera/Settings/?, and the message box
- the chart strip

Small windows use `_relayout(compact)`, which moves the existing nodes around rather than building them twice:

- the controls move into a floating `_overlay`
- the rarer rows move into the "More" card
- the view buttons move into `_compact_row`

`_hideable` holders fade out after 4 s. The world calls `update_route` every frame and `show_climb` on every climb change, both from `free_ride_world.gd`.

## Goals / Non-Goals

**Goals:**
- The large-window layout from the `ride-hud` spec delta.
- One card in the middle of the screen on a route climb.
- No change to the small-window layout apart from the climb now showing in the banner and the area note going away.
- At 1280×720, a workout fits without overflow, because the action card now shares a row with the lap card above the chart.

**Non-Goals:**
- The workout banner being covered in small windows.
- The interval countdown.
- Moving the summit or sprint cards.
- Restyling cards or changing the `UI` builders.

## Decisions

**1. Move the existing nodes, don't rebuild them.**
- `_relayout(false)` puts `_controls_holder` into `_bottom_row` after the lap card, where it used to go into `_top`.
- The view buttons go into the controls card.
- `_relayout(true)` keeps today's floating behaviour.
- This is the pattern the file already uses, so callbacks, hide state and focus stay intact.
- *Alternative:* a second action card for large windows. Rejected: it duplicates every button and its state handling.

**2. Keep the action card short, because it now sits on top of the chart.**
- Camera, Settings and "?" join the Pause/Lap/Finish row, after an expanding spacer. They don't get a row of their own.
- During a workout, Skip and +1 min share one row with the intensity pair.
- *Why:* 720 px of height must hold the metrics card (~150), the banner (~90–160), the action card and the chart (~130). The card is about 4 rows (status line, buttons, effort, adjustments), not 6, which keeps the workout case inside 1280×720 with room for the banner.
- *Alternative:* a separate column for the view buttons. Rejected: it widens the bottom row into the road.

**3. The controls holder aligns to the bottom of the row (`SIZE_SHRINK_END`) in large windows.**
- The card sits on the chart, and the hidden-holder trick (`custom_minimum_size = size`) keeps the row's height stable when it fades.
- In compact mode it goes back to `SHRINK_BEGIN` inside the overlay.

**4. The metrics card is centred by the two existing spacers.**
- With `_info` gone, the card sits between two equal `SIZE_EXPAND_FILL` spacers and is the only content in `_top`, so it stays centred whatever its width.
- `_fit` loses the "hide the info card when the bar is too wide" branch.

**5. The trainer status becomes a line in the controls card.**
- `_trainer_name` (the name and kind, or "Not connected") becomes a `MutedLabel` row at the top of `_controls_stack`, sharing a row with `_reconnect`.
- `_effort_keys` and the effort hint join `_effort_row`.
- In compact mode the status line stays in the floating card and does not move to "More", because "Not connected" matters at every size.
- The keycaps already hide themselves on touch screens.

**6. The climb profile lives inside the route banner.**
- `_climb_profile` is added to `_banner_column` next to `_route_profile`.
- `show_climb` toggles which profile is visible and sets `_climbing`. While `_climbing` is set, `update_route` leaves `_banner.text` alone and the climb line is written to it instead.
- Prompts ("Start pedalling…", "power meter went quiet") still win, because both functions go through `_prompt()`.
- The climb card, its row entry and `_climb_text` are deleted. Summit and sprint cards keep the climb row.
- Size per mode: the climb profile uses the route profile's size (420×54 in large windows, 300×30 in compact), so the banner doesn't change height when a climb starts.

**7. The area name is deleted outright.**
- Delete `show_area`, `_area_card` and `_area_text` in `ride_screen.gd`.
- Delete `_update_area` and `_shown_area` in `free_ride_world.gd`.
- Delete `HudFormat.area_name`, its test, and the area-name strings in `strings.csv`. Keep the area ids, which `Areas` and the scenery use.

**8. The Finish gap follows Finish.**
- `_update_buttons` sets the gap's `visible` together with `_finish.visible`, so Back starts at the card's padding.

## Risks / Trade-offs

- **[Height at 1280×720 on a route climb with the gear pair and the simulated trainer]** → `tests/hud_fit_check.gd` already runs climb rides at 1280×720 and fails on overflow. Add a riding-on-a-climb state to it, and check screenshots of all three modes at both sizes.
- **[The bottom-left card covers the left road shoulder and part of the rider in some camera views]** → It fades after 4 s, like today's top-left card. Check the far and back views in the world screenshots.
- **[Hand reach: Pause and Finish move from top to bottom]** → For touch screens on the bars this is closer, not further. Keyboard and controller keys are unchanged.
- **[French text widens the buttons row now that it also holds Camera/Settings/?]** → Check French at 1280×720 with `menu-screenshots`-style captures. If it overflows, the view buttons get their own row in the card, which costs one row of height.
- **[Riders lose the area name]** → Accepted by the user. The scenery change is the cue.

## Migration Plan

UI only, no data changes. Roll back by reverting the commit.
