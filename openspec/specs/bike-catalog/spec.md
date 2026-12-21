# bike-catalog Specification

## Purpose

Offers recognisable bikes of real brands as 3D models, only under licences that allow bundling, fitted to the rider and credited to their authors.

## Requirements


### Requirement: Licensed bike assets only
Every bundled bike SHALL have a record with its brand, model, author, source URL and licence. Only CC0 and CC-BY licences SHALL be accepted; a bike without a complete record or with another licence SHALL NOT be listed.

#### Scenario: Missing licence
- **WHEN** a bike folder has a model but no licence in its record
- **THEN** the bike is not offered and the asset test fails naming that folder

### Requirement: Bikes fit the rider
Every bike SHALL be scaled to real size and SHALL provide saddle, handlebar, crank centre and both wheel centre markers. The rider SHALL sit on the saddle marker, hold the handlebar marker, and pedal around the crank marker on every bike, and the wheels SHALL touch the road.

#### Scenario: Switching bikes
- **WHEN** the rider changes from the generic bike to another bike
- **THEN** the rider sits on its saddle, holds its bars and pedals its cranks with no floating or sinking parts

### Requirement: Credits
The app SHALL have a credits screen, reachable from Home, listing every bundled bike with its author, source and licence, and the rig and animation sources.

#### Scenario: CC-BY attribution
- **WHEN** a CC-BY bike is bundled
- **THEN** the credits screen shows its title, author, source and "CC BY 4.0"

### Requirement: Generic bike stays default
The generic low-poly bike SHALL remain available and SHALL be the bike of a new profile.

#### Scenario: First launch bike
- **WHEN** the app starts with no saved look
- **THEN** the rider rides the generic bike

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
