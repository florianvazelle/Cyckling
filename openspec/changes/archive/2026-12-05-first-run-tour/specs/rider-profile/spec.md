# Spec Delta

## MODIFIED Requirements

### Requirement: Choosing the active profile
When 2 or more profiles exist, the app SHALL open on a "Who's riding?" screen listing every profile by name; picking one makes it active and opens Home. With one profile the app SHALL open on Home, except on the first launch, where the first-run tour opens "Who's riding?" whatever the number of profiles. Home SHALL show a round button with the active profile's initials in every window size. Hovering it SHALL show the full name, and pressing it SHALL open the same screen.

#### Scenario: Launch with two profiles
- **GIVEN** profiles "Anna" and "Ben" exist
- **WHEN** the app starts
- **THEN** the "Who's riding?" screen lists Anna and Ben, and picking Ben opens Home with a round "B" button

#### Scenario: Launch with one profile
- **GIVEN** only one profile exists and the first-run tour is done
- **WHEN** the app starts
- **THEN** Home opens directly without the "Who's riding?" screen

#### Scenario: Switching from Home
- **GIVEN** Anna is active
- **WHEN** the user presses the round rider button on Home and picks Ben
- **THEN** Home opens with Ben's initials, FTP reminder state and counts of Ben's rides and workouts

#### Scenario: Initials from the name
- **GIVEN** the active profile is named "anna berg van dijk"
- **WHEN** Home opens
- **THEN** the round button shows "AB", the first letters of the first two words in upper case, and hovering it shows "anna berg van dijk"

#### Scenario: Small window
- **GIVEN** the window is 800×480
- **WHEN** Home opens
- **THEN** the round button with the initials is visible and does not overlap the other corner controls

