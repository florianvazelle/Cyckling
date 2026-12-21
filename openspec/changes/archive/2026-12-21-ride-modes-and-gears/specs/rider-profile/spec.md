## MODIFIED Requirements

### Requirement: Local profiles with defaults
The system SHALL keep between 1 and 5 rider profiles on the device, with exactly one active at a time. On first launch one profile named "Rider" SHALL exist with defaults: rider weight 75 kg, FTP 200 W, max heart rate unset, metric units, automatic language. A newly added profile SHALL start with the same defaults.

#### Scenario: First launch
- **WHEN** the app starts with no saved profile
- **THEN** one profile named "Rider" exists and the profile screen shows rider weight 75 kg, FTP 200 W, empty max heart rate, metric units and automatic language, and no bike weight field

#### Scenario: No account required
- **WHEN** the user opens any screen of the app
- **THEN** no sign-in, sign-up or network request is required to use it

#### Scenario: Profile saved before the language setting existed
- **WHEN** the app loads a saved profile that has no language value
- **THEN** the other saved values are kept and the language is automatic

#### Scenario: Profile saved with a bike weight
- **WHEN** the app loads a saved profile that holds a bike weight of 12 kg
- **THEN** the other saved values are kept and rides use the chosen bike's weight, not 12 kg

#### Scenario: Upgrade from a single-profile version
- **GIVEN** an install with a saved profile, rides, climb bests and workout favourites from before profiles existed
- **WHEN** the app starts after the update
- **THEN** one profile named "Rider" exists and it has all of that data unchanged

#### Scenario: New profile starts from defaults
- **GIVEN** the active profile has FTP 280 W
- **WHEN** the user adds a profile and switches to it
- **THEN** the new profile shows FTP 200 W, weight 75 kg and no rides

### Requirement: Profile field validation
The system SHALL reject out-of-range values and keep the last valid value: rider weight 30–200 kg, FTP 50–600 W, max heart rate 100–230 bpm or unset.

#### Scenario: Out-of-range FTP
- **WHEN** the user enters an FTP of 900 W
- **THEN** the value is refused with a message stating the allowed range, and the saved FTP is unchanged

#### Scenario: Clearing max heart rate
- **WHEN** the user clears the max heart rate field
- **THEN** max heart rate is saved as unset

### Requirement: Per-profile data
Each profile SHALL have its own rider fields (weight, FTP, max heart rate, units, language, time of day), FTP test reminder, ride history, unfinished-ride recovery, climb bests, workout favourites and imported workouts, sound volumes and mute, and ride-feel settings (grade difficulty, virtual shifting, trainer rider-plus-bike weight, maximum grade). Remembered Bluetooth devices and imported routes SHALL be shared by all profiles.

#### Scenario: Separate history
- **GIVEN** profile "Anna" has 3 saved rides and profile "Ben" has none
- **WHEN** Ben is the active profile
- **THEN** the history screen lists no rides, and switching to Anna lists her 3 rides

#### Scenario: Language follows the profile
- **GIVEN** Anna's language is Français and Ben's is English
- **WHEN** the user switches from Anna to Ben
- **THEN** the app is shown in English without restarting

#### Scenario: Devices are shared
- **GIVEN** a trainer was paired while Anna was active
- **WHEN** the user switches to Ben and opens the devices screen
- **THEN** the same trainer is remembered and reconnects as before

#### Scenario: Unfinished ride belongs to its profile
- **GIVEN** the app closed during Anna's ride
- **WHEN** the app starts and Ben is picked
- **THEN** no recovery is offered, and it is offered when Anna becomes active
