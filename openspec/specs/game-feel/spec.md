# game-feel Specification

## Purpose

Adds light visual feedback during rides so speed, effort and achievements are felt, with a switch for riders who prefer less motion.

## Requirements

### Requirement: Speed feedback
The camera's field of view SHALL widen smoothly with speed, by at most 8 degrees at 60 km/h and above, and wind streaks SHALL appear around the camera above 40 km/h.

#### Scenario: Descent
- **WHEN** the virtual speed rises from 30 to 60 km/h
- **THEN** the field of view widens gradually by up to 8 degrees and wind streaks appear past 40 km/h

### Requirement: Effort shake
The camera SHALL shake slightly while power is above 150 % of FTP, growing with power and never moving the horizon more than 1 degree.

#### Scenario: Sprint shake
- **WHEN** the rider sprints at 180 % of FTP
- **THEN** the camera shakes slightly and stops within half a second after power drops under 150 %

### Requirement: HUD pops and countdown
A HUD number SHALL briefly scale up and settle when it changes meaning: a new lap, a new best lap, and the start of a new workout interval. During the last 3 seconds before a workout interval changes, the target SHALL pulse once per second.

#### Scenario: Interval change
- **WHEN** a workout interval is 3 seconds from its end
- **THEN** the target pulses at 3, 2 and 1, and the new target pops when the interval starts

### Requirement: Celebration effects
A burst of confetti SHALL play around the rider on a summit, a personal best lap or climb, and a finished workout, at most once per 10 seconds.

#### Scenario: Personal best lap
- **WHEN** the rider completes a lap faster than their best
- **THEN** confetti plays and the lap time pops on the HUD

### Requirement: Reduce motion
The profile SHALL offer a "Reduce motion" switch, off by default and saved on the device. When it is on, field of view changes, camera shake and confetti SHALL be off; HUD pops SHALL be replaced by a colour flash with no scaling.

#### Scenario: Reduce motion on
- **WHEN** "Reduce motion" is on and the rider sprints downhill at 60 km/h
- **THEN** the field of view stays fixed and the camera does not shake

### Requirement: Effects follow graphics level
On the Low graphics level, wind streaks and confetti SHALL use at most a quarter of their particles, and effects SHALL NOT lower the frame rate below what the ride holds without them by more than 5 %.

#### Scenario: Low graphics
- **WHEN** the graphics level is Low and a summit is reached
- **THEN** a smaller confetti burst plays
