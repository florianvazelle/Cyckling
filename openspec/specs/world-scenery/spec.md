# world-scenery Specification

## Purpose

Defines how the 3D world beside the road looks: a detailed, colourful, stylized landscape with PS2-era charm and Zwift-like density. It covers the terrain, roadside, vegetation, buildings, props, the distant backdrop and lighting, and how detail fades with distance.

## Requirements

### Requirement: Detailed stylized look
Scenery SHALL be smooth-shaded and textured, with natural proportions and silhouettes, and SHALL not be built from bare primitive shapes or flat-shaded facets. Colours SHALL be saturated and stylized rather than photographic.

#### Scenario: Close-up of a tree
- **WHEN** the rider passes a broad tree in the close-up view
- **THEN** it shows a trunk and branches with bark texture and a leafy, irregular crown, not a cone or ball on a cylinder

### Requirement: Shaped terrain
The ground beside the road SHALL have organic, varied contours. It SHALL rise above the road in banks, cuts and rock faces as well as fall away, and its shape SHALL come from the route, so the same route always has the same terrain. The road surface, the rider's position and the recording SHALL be unchanged.

#### Scenario: Cutting on a climb
- **WHEN** the rider climbs through a mountain stretch
- **THEN** the ground rises above the road on at least one side in places, showing a rock face or grassy bank

#### Scenario: Same terrain
- **WHEN** the rider rides the same route twice
- **THEN** the hills and banks are in the same places both times

### Requirement: Terrain surfaces
The ground SHALL blend grass, dirt and rock surfaces. Steep slopes SHALL show rock and gentle ones grass. The repeat of the surface textures SHALL not be visible as a regular pattern from the far view.

#### Scenario: Steep bank
- **WHEN** the terrain beside the road rises steeply
- **THEN** the steep part shows rock and the flatter ground around it shows grass

#### Scenario: No tiling grid
- **WHEN** the rider looks across an open field in the far view
- **THEN** the grass shows large-scale colour variation and no visible repeating grid

### Requirement: Roadside
Outside villages, the road SHALL have a narrow gravel or dirt shoulder between the asphalt and the verge. In villages it SHALL have raised kerbs, gutters and sidewalks on both sides. None of these SHALL cover the road markings or change the rideable road width.

#### Scenario: Country road
- **WHEN** the rider rides through fields
- **THEN** a strip of gravel shoulder runs between the edge line and the grass

#### Scenario: Village street
- **WHEN** the rider rides through a village crossing
- **THEN** kerbs and sidewalks run along both sides of the road

### Requirement: Vegetation
Trees and bushes SHALL have leafy crowns with irregular, see-through edges that sway gently in the wind. Grass SHALL grow densely near the road. There SHALL be at least four kinds of tree and two kinds of bush across the areas.

#### Scenario: Wind
- **WHEN** the rider is paused beside trees
- **THEN** the leaves move gently while the trunks stay still

#### Scenario: Roadside grass
- **WHEN** the rider rides through fields on Medium or High
- **THEN** grass blades cover the verge near the road

### Requirement: Buildings
Buildings SHALL have recognisable architecture with textured walls and roofs, windows with shutters, doors, chimneys and varied materials (stone, plaster, timber, tile). There SHALL be at least five building kinds, including farmhouses and a village church. Buildings SHALL be closed from every side the rider can see (no see-through faces or slits), their chimneys, doors and balconies SHALL sit on the roof, ground and wall they belong to, they SHALL keep their modelled size, they SHALL reach below the ground so they never float over a slope, and each far version SHALL stand on the same footprint as the near model.

#### Scenario: Farmhouse
- **WHEN** the rider passes a farmhouse in the close-up view
- **THEN** its walls, roof tiles, windows and shutters are distinct and textured

#### Scenario: Gable ends are solid
- **WHEN** the rider looks at either gable end of any building, near or far
- **THEN** the gable is drawn, with no gap or line between it and the wall below

#### Scenario: Building on a slope
- **WHEN** a building stands where the ground falls away from its centre by up to 2 m
- **THEN** its walls reach the ground on every side

#### Scenario: Chunk turns near
- **WHEN** a chunk switches a building from its far model to its near one
- **THEN** the building stays where it was, within half a metre

### Requirement: Village crossings
In lowland areas, the road SHALL now and then pass through a village of 300 to 500 m, with houses on both sides, sidewalks and village props such as lamp posts, benches and planters. Villages SHALL be placed from the route alone. There SHALL be at most one village in any 5 km.

#### Scenario: Village on a long route
- **WHEN** the rider rides a flat 30 km route
- **THEN** the road passes through at least one village

#### Scenario: Same village
- **WHEN** the rider rides the same route twice
- **THEN** each village starts and ends at the same distance both times

### Requirement: Roadside props
The roadside SHALL show varied props that suit each area, such as signposts, field gates, power poles, bollards and flower patches, as well as the kilometre stones. No prop SHALL stand on the asphalt.

#### Scenario: Props clear of the road
- **WHEN** any chunk of any area is built
- **THEN** no prop instance lies on the asphalt between the road edges

### Requirement: Distant backdrop
Beyond the terrain, the world SHALL show layered distant hills or mountains, with nearer layers darker and farther layers paler and closer to the haze colour. The backdrop SHALL follow the area, so mountain stretches show peaks and lowland stretches show rolling hills.

#### Scenario: Layered horizon
- **WHEN** the rider looks toward the horizon on a lowland stretch
- **THEN** two or more layers of hills are visible, each fainter than the one in front

### Requirement: Lighting and shadows
Scenery SHALL be lit by the sun from the sky palette, with soft ambient occlusion in the creases of models (under eaves, inside tree crowns, at wall bases). On Medium and High, the rider and nearby scenery SHALL cast sun shadows. On Low, the rider SHALL show a soft contact shadow on the road.

#### Scenario: Shadows on High
- **WHEN** the rider rides on High on a sunny morning
- **THEN** the rider and roadside trees cast shadows on the road

#### Scenario: Low preset
- **WHEN** the rider rides on Low
- **THEN** a soft dark patch under the bike grounds the rider on the road

### Requirement: Detail fades with distance
Distant scenery SHALL switch to simpler versions and dense grass SHALL thin out with distance, without visible popping in the middle of the view. On every preset, the scenery SHALL stay dense to the fog.

#### Scenario: Riding toward a forest
- **WHEN** the rider rides along a straight road toward a forest 1 km away
- **THEN** the trees are visible all the way, and no tree switches to a different shape when nearer than 400 m
