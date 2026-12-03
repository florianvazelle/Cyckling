# Spec Delta

## ADDED Requirements

### Requirement: Ride state prompts
The HUD banner SHALL say "Start pedalling to begin" before the ride starts, "Paused · Start pedalling to resume" while auto-paused, and "Your power meter went quiet" whenever the trainer or power meter is disconnected or quiet, in place of the pedalling prompts. Otherwise the banner shows its usual context.

#### Scenario: Waiting for the first stroke
- **WHEN** a workout ride screen opens and the rider has not pedalled yet
- **THEN** the banner reads "Start pedalling to begin" and there is no Start button

#### Scenario: Data stops
- **WHEN** the power meter goes quiet during a ride
- **THEN** the banner reads "Your power meter went quiet", not "Start pedalling"

#### Scenario: Back to the context
- **WHEN** the rider resumes pedalling after an auto-pause on a route
- **THEN** the banner shows the route progress again
