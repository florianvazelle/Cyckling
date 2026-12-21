## MODIFIED Requirements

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
