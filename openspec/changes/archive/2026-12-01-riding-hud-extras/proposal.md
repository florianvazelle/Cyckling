# Proposal

## Why

The archived `ui-ux-polish` change gave the ride HUD its layout: metrics card, control stack, a banner ("Sweet spot 1 of 2 · Next: 5:00 easy at 138 W" already works), a lap card with current and best lap, the workout chart and the "last 10 minutes" power strip. What is still missing from the "Riding experience" list in `TODO.md` is what makes a route or a long ride feel alive: knowing how much of a climb is left, where you are on the map, your heart rate next to your power, choosing how the world looks, and seeing at a glance that a block is ridden on feel.

## What Changes

Only the gap left by `ui-ux-polish`:

- **Climb card and summit card**: climbs are found in a route's elevation; on a climb a card under the metrics card shows distance and height left, climb time and the climb's profile coloured by steepness. At the top a summit card shows the climb time and the personal best for that climb, which is kept on the device.
- **Lap card and minimap**: the lap card adds the distance left on a route and a small top-down route map with the rider's dot.
- **Heart rate on the charts**: the power strip and the workout chart draw heart rate with its bpm range labelled.
- **Contextual banner**: already built; it now hides when there is no context (an indoor free ride once started) instead of reading "Free ride".
- **Camera views**: V (and a Camera button) cycles far, close, side, first person, back and helicopter.
- **Time of day**: morning, golden hour or night, chosen with chips on the HUD before Start and remembered.
- **On feel on the HUD**: during an on-feel block the metrics card shows a clear "On feel" badge instead of a watt target.
- Out of scope: the reward loop (separate TODO item), leaderboards or riders list, saving the camera view.

## Capabilities

### New Capabilities
- `route-climbs`: finding climbs in a route, the climb and summit cards, and personal bests per climb.

### Modified Capabilities
- `ride-hud`: chart strip gets heart rate, lap card gets distance left and minimap, banner hides without context, on-feel badge.
- `free-ride`: camera views and time of day in the 3D world.

## Impact

- `scripts/route.gd` (climb detection), new `scripts/climb_bests.gd` (personal bests in `user://climbs.json`), `scripts/hud_format.gd`, `scripts/rider_profile.gd` (`time_of_day`).
- `scenes/ride_screen.gd`, `scenes/free_ride_world.gd`, `scenes/power_strip.gd`, `scenes/workout_graph.gd`, `scenes/elevation_profile.gd`, new `scenes/route_map.gd`.
- French rows in `assets/i18n/strings.csv`; tests in `tests/test_routes.gd` and `tests/test_layout.gd`.
- No change to recording, export or file formats of rides. `ride-start-and-recovery` and `performance-platforms-sharing` also touch `ride_screen.gd`; merge by hand if they land first.
