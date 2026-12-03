# Spec Delta

## MODIFIED Requirements

### Requirement: Stylized world and route display
The system SHALL render the road around the rider with the ground following the road height and detailed, textured stylized scenery (see `world-scenery`), and SHALL show distance done and left, current grade, altitude and an elevation profile with the rider's position.

#### Scenario: HUD on a climb
- **WHEN** the rider is 3.2 km into a 15.2 km route on a 7.5 % section
- **THEN** the display shows 3.2 km done, 12.0 km left, 7.5 % and the rider's mark on the elevation profile

### Requirement: Time of day
Before the first pedal stroke of a ride in the 3D world, the rider SHALL be able to choose morning, golden hour or night with chips on the HUD. The sky, clouds, sun or moon, haze and light SHALL change together to match (see `sky-and-atmosphere`), the road and HUD SHALL stay readable at night, and the choice SHALL be remembered for the next ride.

#### Scenario: Night ride
- **WHEN** the rider picks Night before the first pedal stroke
- **THEN** the sky turns dark, the road around the rider stays visible, and the next ride starts at night

#### Scenario: Default
- **WHEN** the rider has never chosen
- **THEN** rides start in the morning

### Requirement: Asphalt surface
The road surface SHALL look like asphalt: a dark grey tint lighter than the night sky, with fine grain and occasional darker patches and repaired cracks, all of which stay steady (no shimmer or swimming) as the rider moves. Patches and cracks SHALL not repeat in a visible pattern along the road.

#### Scenario: Close-up view
- **WHEN** the rider switches to the close-up view while riding
- **THEN** the road shows a fine grain that moves with the road, not with the camera

#### Scenario: Long straight
- **WHEN** the rider rides a 2 km straight in the far view
- **THEN** the asphalt shows irregular patches and cracks with no regular repeat
