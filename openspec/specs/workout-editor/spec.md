# workout-editor Specification

## Purpose

TBD - created by archiving change workout-editor. Update Purpose after archive.

## Requirements

### Requirement: Opening the editor
The workouts screen SHALL offer "New workout" beside "Import workout", which opens an empty editor. A workout in the rider's own tab, imported or built, SHALL offer "Edit", which opens its blocks and saves over it. A library workout or a saved variant SHALL offer "Edit a copy", which opens its blocks at the parameters shown and saves as a new workout, leaving the original unchanged.

#### Scenario: New workout
- **WHEN** the rider presses "New workout"
- **THEN** the editor opens with no blocks and the name "My workout"

#### Scenario: Edit a copy of a library workout
- **GIVEN** "Sweet Spot 3x12" with sets set to 4
- **WHEN** the rider presses "Edit a copy", changes the last block and saves
- **THEN** a new workout named "Sweet Spot 3x12 (copy)" with 4 sets is listed in My workouts, and "Sweet Spot 3x12" in the library is unchanged

#### Scenario: Edit an imported workout
- **WHEN** the rider edits an imported workout, changes a block from 90 % to 95 % and saves
- **THEN** the same workout, under the same name and favourite state, now has the 95 % block

### Requirement: Block rows
The editor SHALL show one row per block. A block SHALL be steady (one target), ramp (start and end targets) or free ride (no target). Each row SHALL set its duration and targets in % FTP, show the watts at the current FTP, and offer move up, move down, duplicate and delete. The rider SHALL be able to add a block of each kind at the end, and change a block's kind.

#### Scenario: Add a steady block
- **GIVEN** an FTP of 250 W
- **WHEN** the rider adds a steady block and sets it to 5:00 at 90 %
- **THEN** the row reads 5:00 at 90 %, 225 W

#### Scenario: Ramp
- **WHEN** the rider sets a ramp from 50 % to 75 % over 10:00
- **THEN** the chart shows a rising block over 10 minutes

#### Scenario: Reorder
- **WHEN** the rider moves the third block up
- **THEN** it becomes the second block and the chart follows

### Requirement: Repeat groups
The rider SHALL be able to put one or more consecutive blocks in a repeat group and set its count from 2 to 30. Groups SHALL NOT nest. A saved workout SHALL ride the group's blocks that many times in a row. When a built workout is opened again, its groups SHALL come back as they were saved. When an imported or copied workout is opened, repeated runs of up to three blocks SHALL be shown as groups, as the block list folds them.

#### Scenario: Intervals
- **WHEN** the rider groups a 5:00 block at 105 % and a 3:00 block at 55 % and sets the count to 4
- **THEN** the workout has those two blocks 4 times in a row, and the totals count all of them

#### Scenario: Groups kept
- **WHEN** the rider saves a workout with a 5-block group repeated 3 times and edits it again
- **THEN** the editor shows the same 5-block group with a count of 3

#### Scenario: Ungroup
- **WHEN** the rider ungroups a group with a count of 3
- **THEN** its blocks remain once, in place

### Requirement: Live totals
While editing, the editor SHALL show the chart of the whole workout and its total time, TSS and IF, computed as for every other workout, and update them on each change.

#### Scenario: Totals follow
- **WHEN** the rider changes a 10:00 block at 100 % to 20:00
- **THEN** the total time goes up by 10 minutes and the TSS goes up

### Requirement: Limits and saving
Durations SHALL be between 0:10 and 4:00:00 in steps of 5 seconds. Targets SHALL be between 20 % and 300 % FTP in steps of 1 %, and the whole workout SHALL last at most 10 hours. "Save" SHALL be refused, with the reason shown, for a workout with no blocks or an empty name. Saved workouts SHALL be stored on the device and listed in My workouts, and the saved workout SHALL be selected. "Back" with unsaved changes SHALL ask before discarding them.

#### Scenario: Empty workout
- **WHEN** the rider presses "Save" with no blocks
- **THEN** nothing is stored and the editor says the workout needs at least one block

#### Scenario: Out of range
- **WHEN** the rider sets a target above 300 %
- **THEN** the value is limited to 300 %

#### Scenario: Leave without saving
- **WHEN** the rider changes a block and presses "Back"
- **THEN** a confirmation asks before the changes are discarded, and nothing is stored if the rider discards them

### Requirement: Editor layout
The editor SHALL be usable with touch, mouse, keyboard and game controllers, with "Save" always visible. It SHALL fit a 593×356 logical window: the block rows SHALL scroll, and each row SHALL wrap its controls onto a second line rather than overflow. All of its text SHALL be translated.

#### Scenario: Small window
- **WHEN** the editor holds 20 blocks in an 800×480 window
- **THEN** the rows scroll, no control leaves the window, and "Save" stays visible

#### Scenario: Keys only
- **WHEN** the rider builds a 3-block workout with the arrow keys and Enter
- **THEN** every control can be reached and changed, and the workout saves
