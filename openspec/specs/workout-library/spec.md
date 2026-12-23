# workout-library Specification

## Purpose

Provides structured workouts as parameterized templates (targets in % of FTP) that riders can adjust, filter, sort, favourite and save as their own variants, all on the device.

## Requirements

### Requirement: Parameterized templates
The system SHALL ship at least 12 workout templates covering Endurance, Tempo/Sweet Spot, Threshold, VO2max, Sprint, Climbing and Recovery, plus an FTP ramp test. Each template SHALL expose its parameters (such as repetitions, work and rest duration, work and rest intensity, warm-up length) with a default, minimum and maximum. A template block MAY be a free ride block, which has a fixed duration and no target; at least one bundled template SHALL contain one.

#### Scenario: Fractionné 30/30
- **WHEN** the user opens "Fractionné 30/30" and sets repetitions to 12 and work intensity to 125 %
- **THEN** the workout has 12 blocks of 30 s at 125 % FTP, each followed by a rest block

#### Scenario: Out-of-range parameter
- **WHEN** the user sets a parameter above its maximum
- **THEN** the value is limited to the maximum

#### Scenario: Free ride block in a template
- **WHEN** the user opens "Free Ride + Sweet Spot" and sets the free ride length to 30 min
- **THEN** the workout has a warm-up, a 30 min free ride block, then the sweet spot intervals and a cool-down

### Requirement: Computed duration, intensity and load
For any parameter values, the system SHALL compute the total duration, the intensity factor (normalized power of the targets divided by FTP) and TSS, update them as parameters change, and show every block's target in watts from the profile FTP. A free ride block SHALL count as 50 % FTP in the intensity and TSS, SHALL be left out of the peak target, and SHALL read "free ride" in place of watts.

#### Scenario: Steady hour at FTP
- **WHEN** a workout is a single 60-minute block at 100 % FTP
- **THEN** its duration is 60 min, IF 1.00 and TSS 100

#### Scenario: Targets in watts
- **GIVEN** an FTP of 250 W
- **WHEN** a block targets 90 % FTP
- **THEN** it is shown as 225 W

#### Scenario: Free ride block in the block list
- **GIVEN** an FTP of 200 W
- **WHEN** a workout has a 20 minute free ride block then a 10 minute block at 90 %
- **THEN** the block list reads "20:00 free ride" then "10:00 at 180 W", and the peak target is 180 W

### Requirement: Filters and sorting
The system SHALL filter the library by name search, goal, effort level (by IF: easy < 0.70, moderate < 0.85, hard < 0.95, very hard otherwise), duration range and maximum TSS, and sort by shortest, longest, hardest (IF) or highest TSS.

#### Scenario: Short hard sessions
- **WHEN** the user filters on duration up to 45 min and effort "hard"
- **THEN** only workouts with duration ≤ 45 min and IF between 0.85 and 0.95 are listed

#### Scenario: Sort by TSS
- **WHEN** the user sorts by highest TSS
- **THEN** the list is in decreasing TSS order

### Requirement: Favourites and saved variants
The system SHALL let the user mark workouts as favourites and save adjusted parameters as a named variant. Both SHALL be stored on the device and listed in the library after a restart.

#### Scenario: Saved variant
- **WHEN** the user saves "Fractionné 30/30" with 12 repetitions as "My 30/30"
- **THEN** "My 30/30" appears in the library with 12 repetitions after the app restarts

### Requirement: Library screen layout
The workouts screen SHALL show a filterable list next to a detail panel. Goal and length filters SHALL be chips, with a result count and a "Reset filters" action. Each row SHALL show the name, goal, length, TSS, a mini chart and a favourite star. The detail panel SHALL show the description, total time, training load, intensity and peak target in watts, the chart, the block list, and a "Start workout" button that stays visible.

#### Scenario: Filter by chips
- **WHEN** the user taps the "VO2max" goal chip and the "45 min" length chip
- **THEN** the list shows only matching workouts and the count updates

#### Scenario: Long block list
- **WHEN** a workout with 40 blocks is selected
- **THEN** the block list scrolls and "Start workout" stays visible

### Requirement: Library tabs with counts
The workouts screen SHALL show three tabs above the filters: Favourites (every favourited workout), My workouts (imported workouts, workouts built in the editor and the rider's saved variants) and Library (the built-in templates). Each tab SHALL show how many workouts it holds, without filters applied. The filters and the result count SHALL apply within the chosen tab. The screen SHALL open on Library.

#### Scenario: Counts
- **GIVEN** 2 favourites, 1 imported workout, 1 built workout and 1 saved variant
- **WHEN** the rider opens the workouts screen
- **THEN** the tabs read "Favourites 2", "My workouts 3" and "Library" with the number of built-in templates

#### Scenario: Favourite from the library
- **WHEN** the rider stars a workout in the Library tab
- **THEN** the Favourites count goes up by one and the workout is listed in the Favourites tab

#### Scenario: Empty tab
- **WHEN** the rider opens My workouts with nothing imported, built or saved
- **THEN** the list says how to add one ("Build one with New workout, import a .zwo, .erg, .mrc or .fit file, or save your own version of a workout.")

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
