# Spec Delta

## ADDED Requirements

### Requirement: Start on the first pedal strokes
A ride SHALL begin recording when the live source first reports power or cadence above zero. Until then no time, distance or workout progress SHALL be counted.

#### Scenario: Rider sits down before pedalling
- **GIVEN** the ride screen has been open for 2 minutes with power and cadence at 0
- **WHEN** the rider starts pedalling at 120 W
- **THEN** the ride starts at that moment with 0:00 elapsed and the workout at its first second

### Requirement: Auto-pause and auto-resume
While recording, the system SHALL pause the ride when power and cadence have been zero or absent for 3 seconds in a row, and SHALL resume it as soon as power or cadence is above zero again. A ride paused by the user SHALL only resume when the user resumes it.

#### Scenario: Stop for a drink
- **WHEN** the rider stops pedalling for 60 s in the middle of a ride
- **THEN** the ride pauses after 3 s, no samples are stored during the pause, and it resumes on the first pedal stroke

#### Scenario: Bluetooth drop during a ramp test
- **WHEN** the trainer disconnects for 20 s during a workout and then comes back while the rider pedals
- **THEN** the ride pauses, the workout keeps its position, and both resume when power returns

#### Scenario: Manual pause is not resumed by pedalling
- **WHEN** the user pauses the ride and keeps pedalling
- **THEN** the ride stays paused until the user resumes it

## MODIFIED Requirements

### Requirement: Recording survives interruption
The system SHALL keep the samples of a ride in progress so that, if the app closes unexpectedly, the next launch offers to recover the unfinished ride into the history or discard it. It SHALL also offer to continue the ride in the same place: the same workout position and intensity offset, the same route at the same distance, and the same trainer, paused until the rider pedals.

#### Scenario: Crash during ride
- **GIVEN** a ride has been recording for 15 minutes
- **WHEN** the app is closed without finishing the ride and opened again
- **THEN** the user is offered to continue it, recover a ride of about 15 minutes, or discard it

#### Scenario: Continue a workout after a reload
- **GIVEN** a workout ride 2 minutes into its third block with a +5 % intensity offset
- **WHEN** the app is reloaded and the user chooses Continue
- **THEN** the ride screen opens on that workout at the same block and second with +5 %, the earlier samples and laps are kept, and the ride resumes when the rider pedals

#### Scenario: Continue a route
- **GIVEN** a route ride interrupted at 12.3 km
- **WHEN** the user chooses Continue
- **THEN** the rider is placed at 12.3 km on the same route and the remembered trainer is reconnected

#### Scenario: Ride file from before this change
- **WHEN** the unfinished ride has no workout, route or trainer information
- **THEN** Continue opens a free ride with the recovered samples
