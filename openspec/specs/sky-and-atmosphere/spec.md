# sky-and-atmosphere Specification

## Purpose

Gives the ride world a rich, colourful sky and atmosphere: a scattering gradient, sun, stylized clouds, haze and fog that tie the sky to the land at every time of day, at a cost a browser can afford.

## Requirements

### Requirement: Scattering sky gradient
In the 3D world, the sky SHALL be drawn procedurally with a colour gradient from the zenith to the horizon that brightens and warms toward the sun. It SHALL not be a flat colour or a fixed skybox image.

#### Scenario: Morning sky
- **WHEN** the rider looks ahead on a morning ride
- **THEN** the sky is deep blue overhead, pales toward the horizon, and is brighter on the side of the sun

#### Scenario: Golden hour
- **WHEN** the rider picks golden hour
- **THEN** the horizon near the sun turns orange and gold, and the sky opposite the sun stays blue

### Requirement: Sun disc and glow
The sky SHALL show a sun disc with a soft glow around it in the direction of the scene's sun light, so shadows fall away from the visible sun. At night it SHALL show a moon disc instead, with a fainter glow.

#### Scenario: Sun matches shadows
- **WHEN** the sun is visible ahead of the rider in the far view
- **THEN** the rider's and trees' shadows fall toward the camera

#### Scenario: Night
- **WHEN** the rider rides at night
- **THEN** no bright sun disc is shown, and a pale moon with a faint glow is visible

### Requirement: Stylized clouds
The sky SHALL show soft, stylized clouds with lit tops and shaded undersides that drift slowly, at most a few degrees per minute. Clouds SHALL thin out toward the horizon haze, and SHALL take the colours of the time of day.

#### Scenario: Drifting clouds
- **WHEN** the rider waits paused for one minute in the far view
- **THEN** the clouds have moved slightly, with no visible tiling pattern

#### Scenario: Golden hour clouds
- **WHEN** the rider picks golden hour
- **THEN** cloud edges facing the sun are tinted warm orange

### Requirement: Horizon haze and distance fog
Distant terrain, scenery and the backdrop SHALL fade into a haze whose colour matches the sky at the horizon, so there is no visible seam between land and sky in any view or at any time of day.

#### Scenario: Far view at the far plane
- **WHEN** the rider looks down a long straight road in the far view
- **THEN** the land fades smoothly into the horizon sky, with no hard edge where the terrain ends

#### Scenario: Helicopter view
- **WHEN** the rider switches to the helicopter view
- **THEN** the edge of the generated terrain is hidden in haze

### Requirement: Sky colours light the scene
The ambient light, the sun's colour and strength, and the fog SHALL come from the same palette as the sky for each time of day, so the scenery is tinted by the sky it sits under.

#### Scenario: Golden hour tint
- **WHEN** the rider switches from morning to golden hour before the first pedal stroke
- **THEN** the sky, fog, sunlit surfaces and shadowed surfaces all shift to warmer colours together

### Requirement: Lightweight sky
The sky and clouds SHALL be drawn in a single pass, with no ray-marched or volumetric rendering. Their cost SHALL be the same at every preset, except that Low SHALL draw one cloud layer instead of two.

#### Scenario: Low preset
- **WHEN** the rider rides on Low
- **THEN** the sky still has its gradient, sun and clouds, with one cloud layer
