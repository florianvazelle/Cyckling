# Spec Delta

## Purpose

Gives every ride without a route a 3D world to ride through: a generated road that looks like a route ride's but never changes how the trainer behaves.

## ADDED Requirements

### Requirement: 3D world for rides without a route
When the rider starts a ride with no route (the indoor ride from Home or any workout), the system SHALL show the rider on a generated road in the same stylized 3D world as route rides, with the ride HUD over it.

#### Scenario: Workout in 3D
- **WHEN** the rider starts a workout from the workouts screen
- **THEN** the ride opens in the 3D world with the rider on a road and the workout HUD over it

#### Scenario: Indoor ride in 3D
- **WHEN** the rider taps "Ride" on Home
- **THEN** the ride opens in the 3D world with the rider on a road

### Requirement: Winding, repeatable road
The generated road SHALL curve left and right without crossing itself, with ground and low-poly scenery beside it, and the same seed SHALL always give the same road and scenery.

#### Scenario: Same road twice
- **WHEN** two roads are generated with the same seed
- **THEN** their positions are identical

#### Scenario: No crossing
- **WHEN** a road is generated
- **THEN** it keeps heading broadly forward and no two parts of it more than 200 m apart along the road come within 20 m of each other

### Requirement: Flat road leaves the trainer alone
The generated road SHALL be flat (0 % grade), and riding it SHALL NOT change the trainer's mode or send it a grade: a workout keeps ERG, and an indoor ride keeps the ERG or level mode the rider chose.

#### Scenario: ERG workout
- **WHEN** a workout is in an ERG block on the generated road
- **THEN** the trainer stays in ERG at the block's target and receives no grade

#### Scenario: Indoor ride mode card
- **WHEN** the rider uses the ERG/level card during an indoor ride on the generated road
- **THEN** the trainer follows the card as it does without the 3D world

### Requirement: Speed and movement on the generated road
On the generated road, speed SHALL come from the rider's power and mass on a 0 % grade with the same physics as route rides, and the rider SHALL move along the road by the distance travelled.

#### Scenario: Riding at steady power
- **WHEN** the rider holds 200 W on the generated road
- **THEN** the speed settles at the same value as 200 W on a flat section of a route

### Requirement: Endless road
The generated road SHALL be long enough that no ride reaches its end, and reaching any distance on it SHALL NOT finish the ride. A workout SHALL still finish when the workout completes.

#### Scenario: Long indoor ride
- **WHEN** the rider rides 150 km on the generated road
- **THEN** the road continues ahead and the ride keeps recording

### Requirement: No position recorded on the generated road
Rides on the generated road SHALL NOT record latitude or longitude, so exports carry no map track, and the ride SHALL NOT be labelled with a route name.

#### Scenario: Export of a workout
- **WHEN** a workout ridden on the generated road is exported as FIT
- **THEN** the records contain no positions
