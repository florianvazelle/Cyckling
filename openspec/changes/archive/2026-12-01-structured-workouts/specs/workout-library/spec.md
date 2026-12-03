# Spec Delta

## Purpose

Provides structured workouts as parameterized templates (targets in % of FTP) that riders can adjust, filter, sort, favourite and save as their own variants, all on the device.

## ADDED Requirements

### Requirement: Parameterized templates
The system SHALL ship at least 12 workout templates covering Endurance, Tempo/Sweet Spot, Threshold, VO2max, Sprint, Climbing and Recovery, plus an FTP ramp test. Each template SHALL expose its parameters (such as repetitions, work and rest duration, work and rest intensity, warm-up length) with a default, minimum and maximum.

#### Scenario: Fractionné 30/30
- **WHEN** the user opens "Fractionné 30/30" and sets repetitions to 12 and work intensity to 125 %
- **THEN** the workout has 12 blocks of 30 s at 125 % FTP, each followed by a rest block

#### Scenario: Out-of-range parameter
- **WHEN** the user sets a parameter above its maximum
- **THEN** the value is limited to the maximum

### Requirement: Computed duration, intensity and load
For any parameter values, the system SHALL compute the total duration, the intensity factor (normalized power of the targets divided by FTP) and TSS, update them as parameters change, and show every block's target in watts from the profile FTP.

#### Scenario: Steady hour at FTP
- **WHEN** a workout is a single 60-minute block at 100 % FTP
- **THEN** its duration is 60 min, IF 1.00 and TSS 100

#### Scenario: Targets in watts
- **GIVEN** an FTP of 250 W
- **WHEN** a block targets 90 % FTP
- **THEN** it is shown as 225 W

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
