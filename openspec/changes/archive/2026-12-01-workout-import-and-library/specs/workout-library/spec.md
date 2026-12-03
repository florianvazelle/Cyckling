## ADDED Requirements

### Requirement: Library tabs with counts
The workouts screen SHALL show three tabs above the filters: Favourites (every favourited workout), My imports (imported workouts and the rider's saved variants) and Library (the built-in templates). Each tab SHALL show how many workouts it holds, without filters applied. The filters and the result count SHALL apply within the chosen tab. The screen SHALL open on Library.

#### Scenario: Counts
- **GIVEN** 2 favourites, 1 imported workout and 1 saved variant
- **WHEN** the rider opens the workouts screen
- **THEN** the tabs read "Favourites 2", "My imports 2" and "Library" with the number of built-in templates

#### Scenario: Favourite from the library
- **WHEN** the rider stars a workout in the Library tab
- **THEN** the Favourites count goes up by one and the workout is listed in the Favourites tab

#### Scenario: Empty tab
- **WHEN** the rider opens My imports with nothing imported or saved
- **THEN** the list says how to add one ("Import a .zwo, .erg, .mrc or .fit file, or save your own version of a workout.")

### Requirement: Beginner "First …" workouts
The library SHALL include beginner templates named "First …" for at least Sweet Spot, Threshold, VO2max and Climbing. Each SHALL have a lower intensity factor and peak target, and a warm-up at least as long and starting no higher, than the workout it is based on.

#### Scenario: First Threshold is gentler
- **WHEN** "First Threshold" and "Threshold 2x20" are compared at default parameters
- **THEN** "First Threshold" has a lower IF and peak target, and a longer or equal warm-up starting at or below the same power

#### Scenario: Find beginner workouts
- **WHEN** the rider searches "First"
- **THEN** every beginner template is listed

### Requirement: Race filter and triathlon sessions
The library SHALL include triathlon bike sessions for Ironman, 70.3 and TT racing, and templates SHALL carry race tags. The filters SHALL include a race chip row (Any race, Ironman, 70.3, TT) that keeps only workouts tagged for the chosen race; "Reset filters" SHALL return it to Any race.

#### Scenario: Ironman filter
- **WHEN** the rider taps the "Ironman" race chip
- **THEN** only workouts tagged Ironman are listed, including at least one triathlon session, and the count updates

#### Scenario: Untagged workouts
- **WHEN** a race chip other than Any race is chosen
- **THEN** imported workouts and templates without that tag are not listed
