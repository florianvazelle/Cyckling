# Design

## Context

The route banner in `ride_screen.gd` holds a `profile_row`: the `_grade` label ("MetricLabel", 110 px, right-aligned), then the route or climb profile. The lap card is a row: a left column (`Lap n`, lap time, best, `_route_left`) and the route map (120×90, or 90×56 in compact windows, where the lap time and best are hidden). `free_ride_world.gd` calls `hud.update_route(text, distance, grade)` every frame. The text is `"%s · %s done · %d m"` (name, distance, altitude). `Route` keeps the smoothed `ele`, `grade` and total `ascent`, but not the ascent up to a point. `ElevationProfile.grade_colour` already colours climb profiles green/yellow/orange/red at 3/6/9 %, using the workout zone colours.

The reference is VeloPopuli's `hud-grade` (`web/src/ui/Ride.tsx`, `gradeColor` in `web/src/core/fmt.ts`): `▲/▼ |grade|%` coloured in bands (blue under −1 %, then green, yellow, orange, red, purple), and under it `altitude · ↗ ascent` in a small muted line.

## Goals / Non-Goals

**Goals:**
- The readout shown in the pictures, built from widgets the HUD already uses (labels, icons, the theme's colours).
- The same steepness bands as the climb profile, so the readout's colour matches the profile under the rider.

**Non-Goals:**
- No purple band for over 12 %: the climb profile stops at red, and it would be a sixth colour to learn.
- No change to the metrics bar or the ride report. The lap card only gains the readout.

## Decisions

- **Icons, not glyphs.** Barlow and Barlow Condensed have no ▲ (U+25B2), ▼ (U+25BC) or ↗ (U+2197), checked with `fc-query`. A filled `triangle.svg` (24×24, white, like the other icons) is drawn as a `TextureRect` with `flip_v` for down. It's tinted with `self_modulate`, so one file covers both arrows. "Climbed" reuses `mountain.svg` at line height, which says "climbing" more clearly than ↗. Alternative: a fallback font holding the arrows. Rejected: another font file for three characters, and the arrows would not match the icon set.
- **One widget for the three modes.** Uphill (▲), downhill (▼) and flat (no arrow) differ only in arrow, colour and number. A small `GradeReadout` control (`scenes/grade_readout.gd`, `class_name`) owns the layout and a single `show(grade, ele, climbed)` that picks the mode. The ride screen has one instance, in the lap card, shown the same way on the flat, on a climb and on a descent, so the three modes can't drift apart. A static `HudFormat.grade_mode(grade)` (`"up"`, `"down"`, `"flat"`, from the grade snapped to 0.1) is what the tests check. It lives in `HudFormat` with the colour, because the tests can't compile screen scripts. This mirrors the canvas, where the lap card and the modes board both import one `UiGrade` component.
- **Place: the lap card's left column, under the distance left.** The readout is about route position, like "km left" and the minimap, so it belongs with them; the banner keeps the route's story (name, progress, profile, the climb). Alternatives:
  - a full-width row under the lap times and the map: about 30 px taller, and it widens nothing;
  - beside the map: the card would be too wide for small windows.
  In compact windows the lap time and best are hidden, so the column has room and the card grows less there.
- **Layout.** A left-aligned `VBoxContainer`, like the lap text above it, with 6 px above it:
  - first row: an `HBoxContainer` with the arrow (about 20 px) and the number ("MetricLabel");
  - second row: an `HBoxContainer` with the altitude label, "·", the mountain icon (14 px) and the climbed label, all "MutedLabel" size, in the text colour like VeloPopuli.
- **Which rides.** Free rides and route rides, not workouts (product decision): in a workout the rider follows block targets, and the lap card is where the workout's own numbers sit. A free ride without a route rides `Route.generated`. The HUD's `_route` is null there, and the world skips `update_route`, so the grade gets its own call: `hud.update_grade(grade, ele, climbed)`. The world calls it every frame whenever `WorkoutLibrary.selected` is empty, on generated roads too. The HUD builds the readout only when `_workout` is empty.
- **Generated roads start at 200 m.** Their elevation is a sum of sines around 0 m, so the altitude would read about −40 m. Every other reader of `ele` is relative (grade, `pos.y - ele[0]`, profile, areas, climbs), and generated rides record no altitude, so adding a constant base changes nothing else.
- **Banner without a grade.** `profile_row` keeps only the route or climb profile, which can take the freed 110 px.
- **Colours.** Add `HudFormat.grade_text_colour(grade)`:
  - under −1 %: zone blue `#3D8FD6` (4.55:1 on the navy panel);
  - under 3 %, under 6 %, under 9 %: the same green, yellow and orange as `grade_colour`;
  - from 9 %: the theme's error red `#EF5B4C` (4.68:1), because the zone red `#E0503F` is only 4.02:1, below the HUD's 4.5:1 rule.
  `grade_colour` (the profile fills) is unchanged.
- **Arrow rule**: work on `snappedf(grade, 0.1)`, so the arrow and the shown number always agree; at 0.0 % the arrow is hidden. Velopopuli shows ▲ at 0; hiding it is more honest on the flat.
- **Climbed = route cumulative ascent at the rider's distance.** Add an `ascent_to` array, filled in the loops that already sum `ascent` (GPX and generated roads), and `climbed_at(d)`. It's a lookup every frame, never decreases, and ends at `route.ascent`, which the Routes list already shows as "1126 m climbing". Alternative: sum the rider's recorded altitude changes. Rejected: it drifts from the route's own figure and needs the recorder.
- **`update_route` loses its grade**: `update_route(text, distance)`. The grade goes through `update_grade` instead, so route and generated rides share one path. `hud_fit_check.gd` is the only other caller of both, and it gets updated with them.
- **Routes without elevation**: the grade is 0 everywhere, so the readout reads "0.0 %" with "0 m · 0 m". That's left as is: the same as today's "0.0 %", and such routes are rare (imported GPX without elevation that couldn't be filled).

## Risks / Trade-offs

- [The lap card grows by about 54 px (32 + 16 + 6)] → in the bottom row it sits on the chart, so it grows upward into the empty middle of the screen. Check `hud_fit_check.gd` at 800×480 and 593×356, where the chart shares its row with the lap card and the controls float. It did overflow, by 7 px on a route at 593×356. Fix: in compact windows the number uses `HudLineLabel` (20 px) instead of `MetricLabel` (32 px), like the metric cells, which keeps the altitude line the spec asks for.
- [Altitude lines up to "2 112 m · ⛰ 1 126 m" are about 130 px at the muted size, as wide as the lap column] → the column grows to fit and the card with it. Nothing is cut: the minimap keeps its size.
