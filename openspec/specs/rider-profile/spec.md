# rider-profile Specification

## Purpose

Holds the single local rider profile (body weight, FTP, heart rate and bike data) that workouts, physics and activity files rely on, without any account or network.

## Requirements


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

### Requirement: Choosing the active profile
When 2 or more profiles exist, the app SHALL open on a "Who's riding?" screen listing every profile by name; picking one makes it active and opens Home. With one profile the app SHALL open on Home, except on the first launch, where the first-run tour opens "Who's riding?" whatever the number of profiles. Home SHALL show a square tile in the rider's colour, in the style of the "Who's riding?" tiles, with the active profile's initials in every window size. Hovering it SHALL show the full name, and pressing it SHALL open the same screen.

#### Scenario: Launch with two profiles
- **GIVEN** profiles "Anna" and "Ben" exist
- **WHEN** the app starts
- **THEN** the "Who's riding?" screen lists Anna and Ben, and picking Ben opens Home with a "B" tile

#### Scenario: Launch with one profile
- **GIVEN** only one profile exists and the first-run tour is done
- **WHEN** the app starts
- **THEN** Home opens directly without the "Who's riding?" screen

#### Scenario: Switching from Home
- **GIVEN** Anna is active
- **WHEN** the user presses the rider tile on Home and picks Ben
- **THEN** Home opens with Ben's initials, FTP reminder state and counts of Ben's rides and workouts

#### Scenario: Initials from the name
- **GIVEN** the active profile is named "anna berg van dijk"
- **WHEN** Home opens
- **THEN** the tile shows "AB", the first letters of the first two words in upper case, and hovering it shows "anna berg van dijk"

#### Scenario: Small window
- **GIVEN** the window is 800×480
- **WHEN** Home opens
- **THEN** the tile with the initials is visible and does not overlap the other corner controls

### Requirement: Adding a profile
The "Who's riding?" screen SHALL let the user add a profile by entering a name of 1 to 20 characters, trimmed of surrounding spaces, that no other profile uses (ignoring case). Adding SHALL be unavailable once 5 profiles exist. The new profile SHALL become active.

#### Scenario: Add a profile
- **GIVEN** one profile "Rider" exists
- **WHEN** the user opens Switch, adds a profile named "Anna"
- **THEN** Anna is active with default values, and the next launch shows the "Who's riding?" screen

#### Scenario: Duplicate name refused
- **GIVEN** a profile "Anna" exists
- **WHEN** the user tries to add a profile named "anna"
- **THEN** it is refused with a message that the name is already used, and no profile is added

#### Scenario: Limit reached
- **GIVEN** 5 profiles exist
- **WHEN** the user opens the "Who's riding?" screen
- **THEN** no option to add a profile is offered

### Requirement: Renaming and deleting a profile
The profile screen SHALL let the user rename the active profile under the same name rules as adding, and delete it after a confirmation that names it and says its rides are deleted too. Deleting SHALL remove all of that profile's data and open the "Who's riding?" screen, or Home when one profile remains. The last remaining profile SHALL NOT be deletable.

#### Scenario: Rename
- **WHEN** the user renames the active profile "Rider" to "Ben"
- **THEN** Home and the "Who's riding?" screen show "Ben" and Ben's data is unchanged

#### Scenario: Delete a profile
- **GIVEN** profiles "Anna", "Ben" and "Cleo" exist and Ben is active with 2 rides
- **WHEN** the user deletes Ben and confirms
- **THEN** Ben's rides and settings are gone and the "Who's riding?" screen lists only Anna and Cleo

#### Scenario: Cancel deletion
- **WHEN** the user starts deleting the active profile and cancels the confirmation
- **THEN** the profile and its data are unchanged

#### Scenario: Last profile
- **GIVEN** only one profile exists
- **WHEN** the user opens the profile screen
- **THEN** no delete option is offered
