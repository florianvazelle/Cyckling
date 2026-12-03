# Spec Delta

## Purpose

Records what happens during a ride as one-second samples, computes the ride's summary metrics, and keeps finished rides in a local history.

## ADDED Requirements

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
The system SHALL keep the samples of a ride in progress so that, if the app closes unexpectedly, the next launch offers to recover the unfinished ride into the history or discard it.

#### Scenario: Crash during ride
- **GIVEN** a ride has been recording for 15 minutes
- **WHEN** the app is closed without finishing the ride and opened again
- **THEN** the user is offered to recover a ride of about 15 minutes or discard it
