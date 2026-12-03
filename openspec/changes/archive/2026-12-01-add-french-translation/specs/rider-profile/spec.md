# Spec Delta

## MODIFIED Requirements

### Requirement: Single local profile with defaults
The system SHALL keep exactly one rider profile on the device. On first launch, before the user edits anything, the profile SHALL exist with defaults: rider weight 75 kg, FTP 200 W, bike weight 9 kg, max heart rate unset, metric units, automatic language.

#### Scenario: First launch
- **WHEN** the app starts with no saved profile
- **THEN** the profile screen shows rider weight 75 kg, FTP 200 W, bike weight 9 kg, empty max heart rate, metric units and automatic language

#### Scenario: No account required
- **WHEN** the user opens any screen of the app
- **THEN** no sign-in, sign-up or network request is required to use it

#### Scenario: Profile saved before the language setting existed
- **WHEN** the app loads a saved profile that has no language value
- **THEN** the other saved values are kept and the language is automatic
