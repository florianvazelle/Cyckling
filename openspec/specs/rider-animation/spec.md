# rider-animation Specification

## Purpose

Makes the rider and bike in the 3D world move like a real ride: legs pedal at the rider's cadence, wheels and cranks turn, and the body reacts to effort, pauses and success.

## Requirements

### Requirement: Pedalling at cadence
The rider's legs SHALL pedal in step with the crank, one full leg cycle per crank turn, at the cadence the trainer reports. When no cadence is reported, the cycle SHALL follow a cadence estimated from speed with a 90 rpm target. At 0 rpm the legs SHALL stop with the cranks level.

#### Scenario: Cadence 90
- **WHEN** the trainer reports 90 rpm
- **THEN** the crank and legs complete 1.5 turns per second

#### Scenario: Coasting
- **WHEN** cadence drops to 0 while the bike still rolls
- **THEN** the legs and crank stop with the cranks level and the wheels keep turning

### Requirement: Wheels turn with speed
Both wheels SHALL turn at the rate that matches the virtual speed for their size.

#### Scenario: Speed 36 km/h
- **WHEN** the virtual speed is 36 km/h on 700c wheels
- **THEN** each wheel turns about 4.8 times per second

### Requirement: Effort and posture
The rider SHALL rise out of the saddle while power is above 120 % of FTP for more than 2 seconds or the grade is above 8 % with cadence under 70 rpm, and SHALL sit back down when neither holds for 2 seconds. The upper body SHALL sway gently with each pedal stroke, more when out of the saddle.

#### Scenario: Sprint
- **WHEN** the rider holds 130 % of FTP for 3 seconds
- **THEN** the rider is out of the saddle, and sits down 2 seconds after power drops under 120 %

### Requirement: Paused and success poses
When the ride is paused or auto-paused, the rider SHALL stop and put one foot down; the other foot SHALL stay on its pedal where the stopped crank holds it, and the body SHALL NOT pass through the frame. On a success moment (a summit, a personal best lap or climb, or a finished workout) the rider SHALL raise one arm for about 2 seconds without stopping the legs; only that arm SHALL move, so the rider keeps their posture (seated or out of the saddle) and the other hand stays on the bars.

#### Scenario: Auto-pause
- **WHEN** the ride auto-pauses
- **THEN** the bike stops and the rider puts a foot down, the other foot rests on its pedal, and pedals again on resume

#### Scenario: Summit
- **WHEN** the rider reaches a climb's summit
- **THEN** the rider raises an arm for about 2 seconds while the legs keep their cadence

#### Scenario: Summit out of the saddle
- **WHEN** the rider reaches a summit while standing on the pedals
- **THEN** the rider stays out of the saddle, raises one arm, and the other hand stays on the bars

### Requirement: First person view
In the first person camera view the rider body SHALL stay hidden, as today.

#### Scenario: First person
- **WHEN** the rider switches to the first person view
- **THEN** no rider body parts block the camera

### Requirement: Clean body deformation
In every rider clip (pedalling seated and standing, coasting, foot down, arm up), the rider's body SHALL bend at its joints without tearing or turning inside out. In any frame, at most 0.5 % of the body's faces SHALL face the opposite way from how their bone carries them (only inside a joint's fold). No edge SHALL stretch past 2.2 times its rest length. Only the leg on a joint's own side SHALL move that joint's skin.

#### Scenario: Pedalling seated
- **WHEN** the rider pedals through a full crank turn in the saddle
- **THEN** the shoulders, hips, knees and ankles stay smooth: no edge stretches past 2.2 times its rest length, and no more than 0.5 % of faces turn inside out in any frame

#### Scenario: Out of the saddle and foot down
- **WHEN** the rider stands to pedal, or stops with a foot down
- **THEN** each thigh moves only its own side of the hips and shorts, and the other leg's skin stays where it was

#### Scenario: Arm raised
- **WHEN** the rider raises an arm on a success moment
- **THEN** the shoulder of the raised arm stays smooth: no edge stretches past 2.2 times its rest length, and no more than 0.5 % of faces turn inside out in any frame

### Requirement: Mirrored arms on the bars
With both hands on the bars, the left and right arms SHALL hold mirror poses. Neither upper arm SHALL twist about its own length more than 15° further than the other.

#### Scenario: Hands on the bars
- **WHEN** the rider pedals with both hands on the bars
- **THEN** the left and right upper arms twist by the same amount, within 15°, and the elbows point the same way out and back
