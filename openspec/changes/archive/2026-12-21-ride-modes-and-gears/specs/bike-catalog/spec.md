## ADDED Requirements

### Requirement: Bike weight
Every bike SHALL have a weight used as the bike part of the ride's total mass. The generic bike SHALL weigh 9 kg. A bundled bike's record MAY give its weight in kg (3–30 kg); a record without one, or with one out of range, SHALL weigh 9 kg. The bike chosen in My rider SHALL be the one whose weight rides use.

#### Scenario: Generic bike
- **WHEN** a rider of 75 kg rides the generic bike
- **THEN** the ride's total mass is 84 kg

#### Scenario: Bike with its own weight
- **WHEN** a bundled bike's record gives 7.2 kg and the rider picks it in My rider
- **THEN** rides use 7.2 kg for the bike

#### Scenario: Record without a weight
- **WHEN** a bundled bike's record gives no weight
- **THEN** rides use 9 kg for that bike

### Requirement: Bike weight in the picker
When the offered bikes do not all weigh the same, the My rider bike choice SHALL show each bike's weight, in kg or lb following the profile's units. When they all weigh the same, no weight SHALL be shown.

#### Scenario: Only the generic bike
- **WHEN** the generic bike is the only bike offered
- **THEN** the bike choice shows no weight

#### Scenario: Bikes that differ
- **WHEN** the generic bike (9 kg) and a 7.2 kg bike are offered and the profile uses metric units
- **THEN** the bike choice shows "9 kg" and "7.2 kg" beside the bikes
