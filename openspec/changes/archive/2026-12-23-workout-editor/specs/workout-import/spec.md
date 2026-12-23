## MODIFIED Requirements

### Requirement: Preview before saving
After a file is read, the system SHALL show a preview card with the workout name (editable), total time, training load, intensity, peak target in watts, the chart and the number of blocks, with "Save workout" as the primary action and "Cancel" as the secondary one. Nothing SHALL be stored until "Save workout" is pressed.

#### Scenario: Cancel the preview
- **WHEN** the rider imports a file and presses "Cancel" in the preview
- **THEN** the library is unchanged

#### Scenario: Save the preview
- **WHEN** the rider renames the workout to "Coach Tuesday" and presses "Save workout"
- **THEN** "Coach Tuesday" is listed under My workouts and is selected

### Requirement: Imported workouts are kept and can be deleted
Saved imported workouts SHALL be stored on the device, listed after a restart, ridden, favourited and shown with the same stats and chart as other workouts. Their blocks SHALL follow the current FTP. The rider SHALL be able to edit an imported workout in the workout editor, and to delete it after confirming.

#### Scenario: Import survives a restart
- **WHEN** the rider saves an imported workout and restarts the app
- **THEN** the workout is still listed under My workouts with the same blocks

#### Scenario: FTP change
- **GIVEN** an imported block at 90 % FTP
- **WHEN** the rider's FTP changes from 200 W to 250 W
- **THEN** the block is shown as 225 W

#### Scenario: Delete
- **WHEN** the rider deletes an imported workout and confirms
- **THEN** it is no longer listed and is removed from favourites
