# Spec Delta

## MODIFIED Requirements

### Requirement: Camera views
During a ride in the 3D world, the V key and a Camera button on the HUD SHALL cycle the camera through far, close, side, first person, back and helicopter views, in that order, starting at far. The camera SHALL keep following the rider in every view. It SHALL turn smoothly with the road, with no jump where the route's points meet, and frame the rider the same way at any frame rate. Views behind or ahead of the rider SHALL follow the road through bends rather than cut across them. At night the rider's headlight SHALL stay on in every view, first person included.

#### Scenario: Cycling views
- **WHEN** the rider presses V twice from the start of a ride
- **THEN** the view goes from far to close to side, and the HUD names the view briefly

#### Scenario: Touch screen
- **WHEN** the rider taps the Camera button
- **THEN** the view changes exactly as with V

#### Scenario: Riding a bend
- **WHEN** the rider rides through a bend in any view
- **THEN** the rider's heading and the camera turn smoothly, with no snap every few metres

#### Scenario: Slow machine
- **WHEN** the same ride runs at 30 fps and at 60 fps in the far view
- **THEN** the rider appears the same size on screen

#### Scenario: Hairpin
- **WHEN** the rider rounds a hairpin in the far or close-up view
- **THEN** the camera stays above the road behind the rider instead of crossing the inside of the bend

#### Scenario: First person at night
- **WHEN** the rider rides at night in the first person view
- **THEN** the headlight still lights the road ahead
