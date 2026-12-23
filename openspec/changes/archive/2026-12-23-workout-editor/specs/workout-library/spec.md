## MODIFIED Requirements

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
