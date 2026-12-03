# Spec Delta

## ADDED Requirements

### Requirement: Library screen layout
The workouts screen SHALL show a filterable list next to a detail panel. Goal and length filters SHALL be chips, with a result count and a "Reset filters" action. Each row SHALL show the name, goal, length, TSS, a mini chart and a favourite star. The detail panel SHALL show the description, total time, training load, intensity and peak target in watts, the chart, the block list, and a "Start workout" button that stays visible.

#### Scenario: Filter by chips
- **WHEN** the user taps the "VO2max" goal chip and the "45 min" length chip
- **THEN** the list shows only matching workouts and the count updates

#### Scenario: Long block list
- **WHEN** a workout with 40 blocks is selected
- **THEN** the block list scrolls and "Start workout" stays visible
