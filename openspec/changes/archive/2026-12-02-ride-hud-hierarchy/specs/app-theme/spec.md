# Spec Delta

## MODIFIED Requirements

### Requirement: Readable numbers
Live and summary numbers SHALL use tabular figures with the unit as a smaller suffix sitting on the number's baseline and a small label above, so values don't jiggle as they change.

#### Scenario: Power changes
- **WHEN** power goes from 199 W to 200 W during a ride
- **THEN** the digits keep the same width and the unit stays in place

#### Scenario: Unit on the baseline
- **WHEN** power is shown at its large focal size
- **THEN** the bottom of the "W" lines up with the bottom of the digits, not below them
