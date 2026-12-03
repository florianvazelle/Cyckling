# Spec Delta

## ADDED Requirements

### Requirement: GPX export for rides with positions
The system SHALL export a saved ride that has positions as a GPX 1.1 track with one point per sample (position, elevation, time, and heart rate, cadence and power when present), named `ride-YYYY-MM-DD-HHMM.gpx` from the local start time. GPX export SHALL NOT be offered for rides without positions.

#### Scenario: Free ride to GPX
- **WHEN** a free ride is exported as GPX
- **THEN** the file is a valid GPX 1.1 document with one track point per recorded second

#### Scenario: Workout ride
- **WHEN** a ride without positions is shown in the ride summary or history
- **THEN** only the FIT export is offered
