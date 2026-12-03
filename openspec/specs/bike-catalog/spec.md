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
