# Spec Delta

## MODIFIED Requirements

### Requirement: Contextual banners and lap card
The HUD SHALL show a banner for the current context and hide it when there is no context. In a workout its first line SHALL give the current block, the time left in it and its target, and a smaller second line the next block with its target in watts. On a route it SHALL show the route progress beside the profile, and SHALL NOT repeat the distance left; while the rider is on a climb, the route banner SHALL show the climb instead (see route-climbs). It SHALL show a lap card with the current lap number, its time and the best lap time, and on a route also the distance left and a small top-down map of the whole route with the rider's dot.

#### Scenario: Next block
- **WHEN** the rider is in block 1 of 2 of a sweet spot set at 180 W with 9:58 left and a 5-minute easy block next
- **THEN** the banner's first line reads like "Sweet spot 1 of 2 · 9:58 left · target 180 W" and its second line reads like "Next: 5:00 easy at 138 W"

#### Scenario: Last block
- **WHEN** the rider is in the last block of a workout
- **THEN** the banner's second line reads "Last block"

#### Scenario: Grade on a route
- **WHEN** the rider is on a 7.5 % section of a route, not on a climb
- **THEN** the lap card shows the grade readout with "7.5 %", and the banner shows the route progress beside the whole-route elevation profile with no grade, altitude or distance left in it

#### Scenario: No context
- **WHEN** an indoor free ride without a route or workout has started
- **THEN** no banner is shown

#### Scenario: Minimap
- **WHEN** the rider is 12 km into a 40 km route
- **THEN** the lap card shows 28 km left and the minimap shows the route's shape with the rider's dot at that point

#### Scenario: Compact window
- **WHEN** the window is compact
- **THEN** the lap card and the minimap stay visible, and so does the grade readout when the ride shows it

## ADDED Requirements

### Requirement: Grade readout
In a free ride or a route ride, but not during a workout, the lap card SHALL show the grade under its other lines: an up arrow when the grade rounded to 0.1 % is above zero, a down arrow when below, no arrow at 0.0 %, then the grade without its sign. Arrow and number SHALL share a steepness colour: blue under −1 %, green under 3 %, yellow under 6 %, orange under 9 %, red from 9 %. A smaller line under them SHALL give the altitude and the elevation climbed so far, like "159 m · ⛰ 5 m".

#### Scenario: Steep climb
- **WHEN** the rider is on an 8.9 % ramp at 159 m altitude, having climbed 5 m since the start of the route
- **THEN** the lap card shows, under the distance left, a red up arrow and "8.9 %" in red, and the line under it reads "159 m", then the climbed mark and "5 m"

#### Scenario: Gentle descent
- **WHEN** the road falls at 0.1 %
- **THEN** the readout shows a green down arrow and "0.1 %" in green, with no minus sign

#### Scenario: Real descent
- **WHEN** the road falls at 6 %
- **THEN** the readout shows a blue down arrow and "6.0 %" in blue

#### Scenario: Flat road
- **WHEN** the grade rounds to 0.0 %
- **THEN** the readout shows "0.0 %" in green with no arrow

#### Scenario: Climbed only goes up
- **WHEN** the rider descends after climbing 420 m of the route
- **THEN** the climbed value stays at 420 m while the altitude falls

#### Scenario: Free ride without a route
- **WHEN** a free ride without a chosen route is in progress on the generated rolling road
- **THEN** the lap card shows the readout for that road under the lap times, with a positive altitude

#### Scenario: Workout
- **WHEN** a workout is in progress, on a route or not
- **THEN** the lap card shows no grade readout

#### Scenario: Readable colours
- **WHEN** the readout is shown in any steepness colour
- **THEN** its text keeps at least 4.5:1 contrast against the lap card panel

#### Scenario: Small windows
- **WHEN** a route ride is shown in an 800×480 window, or 593×356 logical
- **THEN** the lap card, with the readout and its altitude line, lies inside the window and does not overlap the chart or the controls
