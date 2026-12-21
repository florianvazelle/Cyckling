# Proposal

## Why

On a route the banner shows the grade as a bare white number ("7.5 %") beside the profile, and the current altitude is buried at the end of the banner text. From the saddle the rider can't tell at a glance whether the road goes up or down, how steep that is, or how much they have climbed so far. VeloPopuli's HUD solves this with one compact readout: a coloured arrow and grade, and under it the altitude and the metres climbed.

## What Changes

- The grade moves from beside the route profile into the lap card, as a readout shown in free rides and route rides but not in workouts:
  - an up arrow on uphill road and a down arrow downhill, then the grade without its sign, e.g. "▲ 8.9 %" or "▼ 0.1 %";
  - arrow and number coloured by steepness: blue downhill, then green, yellow, orange and red as the road gets steeper, the same bands as the climb profile;
  - a smaller line under it with the current altitude and the elevation climbed so far on the route, e.g. "159 m · ⛰ 5 m".
- The route banner keeps only the route progress and the profile: no grade beside it, and its text no longer ends with the altitude ("Chianti · 3.20 km done"). On a climb, the climb banner also loses the grade beside its profile.
- The lap card grows by the readout's height (about 50 px) and stays on the chart.
- A free ride without a route gets the readout too, for the generated rolling road it rides. That road now starts from a 200 m base, so its altitude is never negative; its grade, shape and climbing are unchanged.
- The arrows and the climbed mark are icons, because the HUD fonts (Barlow) have no ▲, ▼ or ↗ glyphs.
- The "Trainer Ride HUD" design canvas shows the readout in the lap card of each ride mockup, so it can be checked before it's built.

## Capabilities

### New Capabilities

(none)

### Modified Capabilities

- `ride-hud`: "Contextual banners and lap card" no longer puts the grade beside the profile. A new requirement, "Grade readout", puts the readout in the lap card: arrow, steepness colour, altitude and climbed line.
- `route-climbs`: "Climb card" drops "with the grade still beside it"; the grade stays in the lap card on a climb.

## Impact

- `scripts/route.gd`: cumulative ascent per sample (`climbed_at(d)`), and a 200 m base for generated roads.
- `scenes/grade_readout.gd` (new): one readout widget for the three modes (uphill, downhill, flat).
- `scenes/ride_screen.gd`: the banner's grade label is removed; the widget goes in the lap card under `_route_left`; `update_route` gets the altitude and climbed values.
- `scenes/free_ride_world.gd`: the banner text without the altitude.
- `scenes/elevation_profile.gd`: a text colour for each steepness band, with a descent band.
- `assets/ui/icons/triangle.svg` (new); `mountain.svg` is reused for "climbed".
- `assets/i18n/strings.csv`: the banner string changes ("%s · %s done").
- Tests: `tests/test_routes.gd`, `tests/hud_fit_check.gd`.
- Design canvas generator `.claude/skills/design-canvas-sync/scripts/gen.py` (`UiGrade`, `UiLapCard`, `UiHudMetrics` and the ride artboards).
