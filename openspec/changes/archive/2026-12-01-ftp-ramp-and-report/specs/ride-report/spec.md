# Spec Delta

## MODIFIED Requirements

### Requirement: Report content
The ride report SHALL show the ride's title (workout or route name, or "Free ride") and date, 4 big numbers (distance, moving time, average power, TSS), a power and heart rate chart (with the workout target when there was one), a laps table with the best lap marked, and time in each power zone. The other numbers (normalized power, intensity factor, max power, average cadence, average heart rate, elapsed time) SHALL sit in a "More numbers" section that is collapsed when the report opens.

#### Scenario: Workout ride report
- **WHEN** a workout ride with 7 laps is finished
- **THEN** the report shows the workout name, the 4 numbers, the chart with the target line, 7 laps with the fastest marked "Best", and time in zones

#### Scenario: More numbers
- **WHEN** the report opens
- **THEN** "More numbers" is collapsed, and opening it shows NP, IF, max power, average cadence, average heart rate and elapsed time
