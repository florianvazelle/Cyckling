# ride-recording Specification

## Purpose

Records what happens during a ride as one-second samples, computes the ride's summary metrics, and keeps finished rides in a local history.

## Requirements

### Requirement: One-second sampling
While a ride is recording, the system SHALL store one sample per elapsed second with timestamp, power (W), cadence (rpm), speed (m/s), cumulative distance (m), and, when available, heart rate (bpm), latitude, longitude and altitude (m). A missing value SHALL be stored as absent, not as zero.

#### Scenario: Ride without heart rate strap
- **WHEN** a 10-minute ride is recorded with no heart rate source
- **THEN** the ride holds 600 samples and none of them has a heart rate value

#### Scenario: Source update rate differs from one second
- **WHEN** the data source sends values at 4 Hz
- **THEN** each stored sample holds the latest values received during that second

### Requirement: Pause and resume
The system SHALL let the user pause and resume a recording. No samples SHALL be stored while paused, and elapsed (moving) time SHALL exclude paused time.

#### Scenario: Pause excluded from moving time
- **GIVEN** a ride recorded for 20 minutes with a 5-minute pause in the middle
- **WHEN** the ride is finished
- **THEN** its moving time is 20 minutes and its total elapsed time is 25 minutes

### Requirement: Laps
The system SHALL let the user or a workout start a new lap during a recording. Each lap SHALL have its own start time, duration, distance and average power. A ride with no explicit lap SHALL have one lap covering the whole ride.

#### Scenario: Manual lap
- **WHEN** the user presses Lap after 10 minutes of a 30-minute ride
- **THEN** the ride has two laps of 10 and 20 minutes

### Requirement: Summary metrics
When a ride is finished, the system SHALL compute duration, distance, average and max power, average cadence, average and max heart rate (when present), normalized power (30-second rolling average), intensity factor and TSS using the profile FTP at ride start.

#### Scenario: Steady ride
- **GIVEN** FTP 200 W
- **WHEN** a ride of exactly 60 minutes at a constant 200 W is finished
- **THEN** NP is 200 W, IF is 1.00 and TSS is 100

#### Scenario: Ride shorter than 30 seconds
- **WHEN** a ride shorter than 30 seconds is finished
- **THEN** NP, IF and TSS are reported as unavailable instead of a number

### Requirement: Local ride history
The system SHALL save each finished ride on the device, list saved rides newest first with date, duration, distance, average power and TSS, and let the user delete a ride after confirmation. The user SHALL be able to discard a ride instead of saving it.

#### Scenario: Saved ride appears in history
- **WHEN** the user finishes and saves a ride
- **THEN** it appears first in the ride history and is still listed after the app restarts

#### Scenario: Delete requires confirmation
- **WHEN** the user chooses Delete on a ride and then cancels the confirmation
- **THEN** the ride is still in the history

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

### Requirement: Screen stays on while riding
While a ride is recording or paused, the system SHALL keep the screen from turning off, and SHALL let it turn off again once the ride is finished or discarded.

#### Scenario: Long ride on a tablet
- **WHEN** a ride has been recording for 30 minutes without touching the screen
- **THEN** the screen is still on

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
