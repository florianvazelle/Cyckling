# activity-export Specification

## Purpose

Turns a saved ride into a standard activity file that training platforms accept, and delivers it to the user on each platform without any online service.

## Requirements

### Requirement: FIT activity export
The system SHALL export any saved ride as a FIT activity file marked as a virtual cycling activity, containing every sample (time, power, cadence, speed, distance and, when present, heart rate and position/altitude), every lap, and a session with the ride's summary metrics and the FTP used.

#### Scenario: File accepted by training platforms
- **WHEN** an exported ride is decoded with the Garmin FIT SDK tools
- **THEN** decoding finishes without errors or CRC failures and reports a cycling session with the ride's duration, distance, average power and lap count

#### Scenario: Ride without position
- **WHEN** a ride with no latitude/longitude is exported
- **THEN** the file contains no position fields and still decodes as a valid activity

#### Scenario: Missing heart rate
- **WHEN** a ride with no heart rate is exported
- **THEN** the file contains no heart rate values, not zeros

### Requirement: Export file naming
The exported file SHALL be named from the ride start time in local time, as `ride-YYYY-MM-DD-HHMM.fit`.

#### Scenario: File name
- **WHEN** a ride started on 2026-12-01 at 18:05 local time is exported
- **THEN** the file is named `ride-2026-12-01-1805.fit`

### Requirement: Platform file delivery
The system SHALL deliver the exported file without any network access: as a browser download in the web build, and through a save dialog on desktop builds. If saving fails, the user SHALL see an error and the ride SHALL stay in the history.

#### Scenario: Web export
- **WHEN** the user exports a ride in the web build
- **THEN** the browser downloads the `.fit` file

#### Scenario: Desktop save cancelled
- **WHEN** the user cancels the save dialog on desktop
- **THEN** no file is written and no error is shown

#### Scenario: Export works offline
- **WHEN** the device has no network connection and the user exports a ride
- **THEN** the export completes normally

### Requirement: GPX export for rides with positions
The system SHALL export a saved ride that has positions as a GPX 1.1 track with one point per sample (position, elevation, time, and heart rate, cadence and power when present), named `ride-YYYY-MM-DD-HHMM.gpx` from the local start time. GPX export SHALL NOT be offered for rides without positions.

#### Scenario: Free ride to GPX
- **WHEN** a free ride is exported as GPX
- **THEN** the file is a valid GPX 1.1 document with one track point per recorded second

#### Scenario: Workout ride
- **WHEN** a ride without positions is shown in the ride summary or history
- **THEN** only the FIT export is offered

### Requirement: Android file delivery
On Android, the system SHALL save an exported activity file to the device's Downloads folder under its export name and tell the user where it was saved. If saving fails, the user SHALL see an error and the ride SHALL stay in the history.

#### Scenario: Export on Android
- **WHEN** the user exports a ride as FIT on Android
- **THEN** `ride-YYYY-MM-DD-HHMM.fit` is saved in Downloads and the user is told so
