# Spec Delta

## ADDED Requirements

### Requirement: Camera views
During a ride in the 3D world, the V key and a Camera button on the HUD SHALL cycle the camera through far, close, side, first person, back and helicopter views, in that order, starting at far. The camera SHALL keep following the rider in every view.

#### Scenario: Cycling views
- **WHEN** the rider presses V twice from the start of a ride
- **THEN** the view goes from far to close to side, and the HUD names the view briefly

#### Scenario: Touch screen
- **WHEN** the rider taps the Camera button
- **THEN** the view changes exactly as with V

### Requirement: Time of day
Before the first pedal stroke of a ride in the 3D world, the rider SHALL be able to choose morning, golden hour or night with chips on the HUD. The sky, sun and light SHALL change to match, the road and HUD SHALL stay readable at night, and the choice SHALL be remembered for the next ride.

#### Scenario: Night ride
- **WHEN** the rider picks Night before the first pedal stroke
- **THEN** the sky turns dark, the road around the rider stays visible, and the next ride starts at night

#### Scenario: Default
- **WHEN** the rider has never chosen
- **THEN** rides start in the morning
