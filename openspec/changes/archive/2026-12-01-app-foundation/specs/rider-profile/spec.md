# Spec Delta

## Purpose

Holds the single local rider profile (body weight, FTP, heart rate and bike data) that workouts, physics and activity files rely on, without any account or network.

## ADDED Requirements

### Requirement: Single local profile with defaults
The system SHALL keep exactly one rider profile on the device. On first launch, before the user edits anything, the profile SHALL exist with defaults: rider weight 75 kg, FTP 200 W, bike weight 9 kg, max heart rate unset, metric units.

#### Scenario: First launch
- **WHEN** the app starts with no saved profile
- **THEN** the profile screen shows rider weight 75 kg, FTP 200 W, bike weight 9 kg, empty max heart rate and metric units

#### Scenario: No account required
- **WHEN** the user opens any screen of the app
- **THEN** no sign-in, sign-up or network request is required to use it

### Requirement: Profile field validation
The system SHALL reject out-of-range values and keep the last valid value: rider weight 30–200 kg, FTP 50–600 W, bike weight 3–30 kg, max heart rate 100–230 bpm or unset.

#### Scenario: Out-of-range FTP
- **WHEN** the user enters an FTP of 900 W
- **THEN** the value is refused with a message stating the allowed range, and the saved FTP is unchanged

#### Scenario: Clearing max heart rate
- **WHEN** the user clears the max heart rate field
- **THEN** max heart rate is saved as unset

### Requirement: Profile persistence
The system SHALL store the profile on the device only and restore it on every launch, including in the web build after the browser is closed and reopened.

#### Scenario: Restart keeps values
- **GIVEN** the user saved FTP 250 W and weight 68 kg
- **WHEN** the app is closed and opened again
- **THEN** the profile shows FTP 250 W and weight 68 kg

#### Scenario: Corrupt profile data
- **WHEN** the stored profile cannot be read
- **THEN** the app starts with the default profile and tells the user their profile was reset

### Requirement: Display units
The system SHALL store all values in metric units and display weight in kg or lb and distance and speed in km or mi according to the profile's unit setting.

#### Scenario: Switching to imperial
- **GIVEN** a rider weight of 75 kg
- **WHEN** the user switches units to imperial
- **THEN** the weight is displayed as 165.3 lb and the stored value is still 75 kg
