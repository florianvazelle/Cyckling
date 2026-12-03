# Spec Delta

## Purpose

Shows a finished or saved ride as one clear report, so the rider sees what they did and can save, discard or export it.

## ADDED Requirements

### Requirement: Report content
The ride report SHALL show the ride's title (workout or route name, or "Free ride") and date, 4 big numbers (distance, moving time, average power, TSS), a power and heart rate chart (with the workout target when there was one), a laps table with the best lap marked, and time in each power zone.

#### Scenario: Workout ride report
- **WHEN** a workout ride with 7 laps is finished
- **THEN** the report shows the workout name, the 4 numbers, the chart with the target line, 7 laps with the fastest marked "Best", and time in zones

### Requirement: Report actions
After a ride, the report SHALL offer Save (primary), Discard (with confirmation) and Export (FIT, and GPX when the ride has positions). Opened from the history, it SHALL offer Export and Delete, and Close as the primary action.

#### Scenario: From the history
- **WHEN** the user opens a saved ride from the history
- **THEN** the same report is shown with Export, Delete and Close
