# Spec Delta

## MODIFIED Requirements

### Requirement: Chosen numbers
The rider SHALL be able to choose up to 4 numbers among distance, moving time, average power, training load, normalized power, average heart rate, average cadence and max power. Choosing a 5th number SHALL be refused while 4 are chosen. Numbers the ride lacks SHALL not be offered.

#### Scenario: Fifth number
- **WHEN** 4 numbers are chosen and the rider taps a fifth
- **THEN** it stays unselected and the preview keeps 4 numbers

#### Scenario: No heart rate
- **WHEN** a ride has no heart rate
- **THEN** average heart rate is not offered

#### Scenario: No cookies
- **WHEN** the rider opens the card for a 30 km ride
- **THEN** no "Cookies" number is offered
