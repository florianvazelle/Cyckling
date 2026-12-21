# free-ride Specification

## Purpose

Lets the rider ride a route in a stylized 3D world, where speed follows real cycling physics and the trainer feels the road gradient through simulation mode.

## Requirements


### Requirement: Speed from physics
During a free ride, a real road ride and a workout, speed SHALL come from the rider's real power, total mass (the profile's rider weight plus the weight of the bike chosen in My rider), the full road grade (not scaled by the grade difficulty), rolling resistance and air drag, with acceleration (no instant speed changes). This SHALL also apply to power-only sources and while ERG is on.

#### Scenario: Climbing is slower
- **WHEN** the rider holds 200 W on a 0 % section and then on an 8 % section
- **THEN** the settled speed on the 8 % section is less than half of the flat speed

#### Scenario: Gradual acceleration
- **WHEN** the rider goes from 0 to 300 W on the flat
- **THEN** speed increases over several seconds rather than jumping to its final value

#### Scenario: Workout hills slow the avatar only
- **WHEN** a workout holds 200 W in ERG and the road goes from 0 % to 6 %
- **THEN** the avatar slows down while the trainer keeps the 200 W target

#### Scenario: Lighter rider climbs faster
- **WHEN** a 60 kg rider and a 100 kg rider on the generic bike each hold 250 W on a 6 % climb
- **THEN** the 60 kg rider's settled speed is higher

### Requirement: Road grade to the trainer
During a free ride or a real road ride, the system SHALL keep the grade at the rider's position, scaled by the grade difficulty, as the road the trainer feels: it shapes the gear's power target while gears are in use, and is sent as a simulation grade when there is no cadence.

#### Scenario: On a climb
- **WHEN** the rider is on a 9 % section with the default 50 % difficulty and the trainer reports no cadence
- **THEN** the trainer receives a grade of 4.5 %

#### Scenario: Climb on gears
- **WHEN** the rider holds gear 12 at 90 rpm and the road goes from 0 % to 9 % with the default difficulty
- **THEN** the trainer's power target rises to what a 4.5 % climb needs at that speed

### Requirement: Position and recording
The system SHALL move the rider along the route by the distance travelled, and SHALL record latitude, longitude and altitude for each sample, so exported activities show the route on a map. When the rider reaches the end of the route, the ride SHALL finish and show the summary.

#### Scenario: Map in the export
- **WHEN** a free ride is saved and exported as FIT
- **THEN** the records contain positions along the route

#### Scenario: End of the route
- **WHEN** the rider reaches the last point of the route
- **THEN** the user is told the route is complete and the ride summary is shown

### Requirement: Stylized world and route display
The system SHALL render the road around the rider with the ground following the road height and detailed, textured stylized scenery (see `world-scenery`), and SHALL show distance done and left, current grade, altitude and an elevation profile with the rider's position.

#### Scenario: HUD on a climb
- **WHEN** the rider is 3.2 km into a 15.2 km route on a 7.5 % section
- **THEN** the display shows 3.2 km done, 12.0 km left, 7.5 % and the rider's mark on the elevation profile

### Requirement: Camera views
During a ride in the 3D world, the V key and a Camera button on the HUD SHALL cycle the camera through far, close, side, first person, back and helicopter views, in that order, starting at far. The camera SHALL keep following the rider in every view. It SHALL turn smoothly with the road, with no jump where the route's points meet, and frame the rider the same way at any frame rate. Views behind or ahead of the rider SHALL follow the road through bends rather than cut across them. At night the rider's headlight SHALL stay on in every view, first person included.

#### Scenario: Cycling views
- **WHEN** the rider presses V twice from the start of a ride
- **THEN** the view goes from far to close to side, and the HUD names the view briefly

#### Scenario: Touch screen
- **WHEN** the rider taps the Camera button
- **THEN** the view changes exactly as with V

#### Scenario: Riding a bend
- **WHEN** the rider rides through a bend in any view
- **THEN** the rider's heading and the camera turn smoothly, with no snap every few metres

#### Scenario: Slow machine
- **WHEN** the same ride runs at 30 fps and at 60 fps in the far view
- **THEN** the rider appears the same size on screen

#### Scenario: Hairpin
- **WHEN** the rider rounds a hairpin in the far or close-up view
- **THEN** the camera stays above the road behind the rider instead of crossing the inside of the bend

#### Scenario: First person at night
- **WHEN** the rider rides at night in the first person view
- **THEN** the headlight still lights the road ahead

### Requirement: Time of day
Before the first pedal stroke of a ride in the 3D world, the rider SHALL be able to choose morning, golden hour or night with chips on the HUD. The sky, clouds, sun or moon, haze and light SHALL change together to match (see `sky-and-atmosphere`), the road and HUD SHALL stay readable at night, and the choice SHALL be remembered for the next ride.

#### Scenario: Night ride
- **WHEN** the rider picks Night before the first pedal stroke
- **THEN** the sky turns dark, the road around the rider stays visible, and the next ride starts at night

#### Scenario: Default
- **WHEN** the rider has never chosen
- **THEN** rides start in the morning

### Requirement: Road markings
In the 3D world the road SHALL show a continuous white line along each edge and a dashed white centre line, on routes and on the generated road alike. The lines SHALL follow the road through bends and slopes without gaps between samples, and SHALL be visible in every time of day.

#### Scenario: Straight road
- **WHEN** the rider looks ahead on a straight stretch in the far view
- **THEN** both edge lines and the dashed centre line are visible and continuous to the fog

#### Scenario: Night
- **WHEN** the rider rides at night
- **THEN** the lines near the rider are lit by the headlight and stand out from the asphalt

### Requirement: Asphalt surface
The road surface SHALL look like asphalt: a dark grey tint lighter than the night sky, with fine grain and occasional darker patches and repaired cracks, all of which stay steady (no shimmer or swimming) as the rider moves. Patches and cracks SHALL not repeat in a visible pattern along the road.

#### Scenario: Close-up view
- **WHEN** the rider switches to the close-up view while riding
- **THEN** the road shows a fine grain that moves with the road, not with the camera

#### Scenario: Long straight
- **WHEN** the rider rides a 2 km straight in the far view
- **THEN** the asphalt shows irregular patches and cracks with no regular repeat

### Requirement: Smooth road and ground shading
The road and the ground beside it SHALL be shaded smoothly across samples, so bends and changes of grade show no visible crease or band at sample boundaries.

#### Scenario: Long bend
- **WHEN** the rider rides a long, gentle bend on a sunny morning
- **THEN** the light on the road changes gradually through the bend, with no stripes every 10 m

### Requirement: No folded corners
On a corner tighter than the road's half-width, the road's inner edge and its edge line SHALL stop short of the corner's centre and SHALL never cross the centre line or the other edge. The route, the rider's position and the recording SHALL be unchanged.

#### Scenario: Hairpin
- **WHEN** a route has a hairpin with a turn radius under 3 m
- **THEN** the road at the hairpin is one continuous surface with no part folded over another, and the inner edge stays on its own side of the centre line

#### Scenario: Route data untouched
- **WHEN** the same GPX ride is recorded before and after this change
- **THEN** the recorded positions and distances are identical
