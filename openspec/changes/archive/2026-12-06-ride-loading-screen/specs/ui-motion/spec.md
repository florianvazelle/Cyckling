# Spec Delta

## MODIFIED Requirements

### Requirement: Screen transitions
Changing from one screen to another SHALL fade the old screen out to the navy base and fade the new one in, so the swap never shows an unstyled, half-built or flashing frame. The new screen's content SHALL enter with a short upward slide. The whole change SHALL take under 0.5 s, except opening the ride world, which takes as long as the world needs to load and shows the ride loading screen meanwhile.

#### Scenario: Opening Workouts from the main menu
- **WHEN** the rider chooses Workouts on the main menu
- **THEN** the menu fades to navy, the workouts screen fades in with its content sliding up into place, and no white, grey or half-built frame shows in between

#### Scenario: Leaving a ride
- **WHEN** the rider ends a ride and returns to the main menu
- **THEN** the change takes under 0.5 s, with no loading screen

## ADDED Requirements

### Requirement: Ride loading screen
While the ride world loads, the navy cover SHALL show the name of the route (or "Free ride" for a generated route), a progress bar and a short label for the current stage. The bar and the label SHALL move on at least once per stage while loading, so the app never looks frozen for the whole load.

#### Scenario: Opening Chianti in the browser
- **WHEN** the rider starts the Chianti route in the web build
- **THEN** the navy cover shows "Chianti", a progress bar and a stage label within the first second, and the bar fills in steps until the world is ready

#### Scenario: Fast computer
- **WHEN** the world loads in well under a second on a desktop
- **THEN** the loading screen may only flash by, and the ride opens with no extra wait added

#### Scenario: French
- **WHEN** the app language is French
- **THEN** the stage labels are shown in French and fit the 800×480 window

### Requirement: Ride appears complete
The loading screen SHALL stay up until the world, the rider and the HUD have been drawn at least once. It SHALL then fade away. The rider SHALL never see a half-built world, missing scenery or the stall of a first-frame shader compile.

#### Scenario: End of loading
- **WHEN** the last stage finishes
- **THEN** the loading screen fades out over the finished world and the HUD, and the first visible frames show no missing chunks or props

#### Scenario: Ride timer during loading
- **WHEN** the world is still loading
- **THEN** the ride does not start, record or move, and the trainer gets no grade until the loading screen has gone

### Requirement: Loading with reduced motion
With "Reduce motion" on, the loading screen SHALL show the same information. The progress bar SHALL jump straight to each new value, with no animated fill, and the screen SHALL disappear with at most a quick fade.

#### Scenario: Reduce motion on
- **WHEN** "Reduce motion" is on and the rider opens a ride
- **THEN** the bar jumps from stage to stage, and the screen clears with a fade of at most about 0.12 s
