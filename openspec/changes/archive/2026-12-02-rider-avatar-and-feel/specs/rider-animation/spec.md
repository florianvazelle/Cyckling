# Spec Delta

## Purpose

Makes the rider and bike in the 3D world move like a real ride: legs pedal at the rider's cadence, wheels and cranks turn, and the body reacts to effort, pauses and success.

## ADDED Requirements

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
When the ride is paused or auto-paused, the rider SHALL stop and put one foot down. On a success moment (a summit, a personal best lap or climb, or a finished workout) the rider SHALL raise one arm for about 2 seconds without stopping the legs.

#### Scenario: Auto-pause
- **WHEN** the ride auto-pauses
- **THEN** the bike stops and the rider puts a foot down, and pedals again on resume

#### Scenario: Summit
- **WHEN** the rider reaches a climb's summit
- **THEN** the rider raises an arm for about 2 seconds while the legs keep their cadence

### Requirement: First person view
In the first person camera view the rider body SHALL stay hidden, as today.

#### Scenario: First person
- **WHEN** the rider switches to the first person view
- **THEN** no rider body parts block the camera
