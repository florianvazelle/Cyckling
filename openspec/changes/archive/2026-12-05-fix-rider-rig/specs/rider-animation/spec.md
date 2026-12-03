# Spec Delta

## MODIFIED Requirements

### Requirement: Paused and success poses
When the ride is paused or auto-paused, the rider SHALL stop and put one foot down; the other foot SHALL stay on its pedal where the stopped crank holds it, and the body SHALL NOT pass through the frame. On a success moment (a summit, a personal best lap or climb, or a finished workout) the rider SHALL raise one arm for about 2 seconds without stopping the legs; only that arm SHALL move, so the rider keeps their posture (seated or out of the saddle) and the other hand stays on the bars.

#### Scenario: Auto-pause
- **WHEN** the ride auto-pauses
- **THEN** the bike stops and the rider puts a foot down, the other foot rests on its pedal, and pedals again on resume

#### Scenario: Summit
- **WHEN** the rider reaches a climb's summit
- **THEN** the rider raises an arm for about 2 seconds while the legs keep their cadence

#### Scenario: Summit out of the saddle
- **WHEN** the rider reaches a summit while standing on the pedals
- **THEN** the rider stays out of the saddle, raises one arm, and the other hand stays on the bars
