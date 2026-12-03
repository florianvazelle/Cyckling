# Spec Delta

## MODIFIED Requirements

### Requirement: Stylized world and route display
The system SHALL render the road around the rider with the ground following the road height and scattered mid-poly, flat-shaded scenery of at least 12 kinds (trees, bushes, grass, rocks, buildings, farm and roadside objects), and SHALL show distance done and left, current grade, altitude and an elevation profile with the rider's position.

#### Scenario: HUD on a climb
- **WHEN** the rider is 3.2 km into a 15.2 km route on a 7.5 % section
- **THEN** the display shows 3.2 km done, 12.0 km left, 7.5 % and the rider's mark on the elevation profile

#### Scenario: Varied scenery
- **WHEN** the rider rides any 2 km of a route
- **THEN** the scenery built along those 2 km includes at least 10 different kinds of objects

#### Scenario: Same scenery on every ride
- **WHEN** the same stretch of the same route is ridden twice
- **THEN** the same objects appear at the same places

#### Scenario: Roadside objects follow the road
- **WHEN** fences, stone walls or kilometre stones are placed
- **THEN** walls and fences run along the road and kilometre stones stand at the road edge facing the road, and none of them sits on the road surface

## ADDED Requirements

### Requirement: Scenery performance budget
Every scenery model and the rider model SHALL stay within its triangle budget, and the scenery of one 500 m stretch SHALL total at most 40,000 triangles, so a ride keeps its frame rate on the supported Android devices.

#### Scenario: Model over budget
- **WHEN** a model is rebuilt with more triangles than its budget
- **THEN** the automated test suite fails and names the model and its triangle count

#### Scenario: Stretch total
- **WHEN** the scenery of one 500 m stretch is built
- **THEN** the sum of the triangles of all its placed objects is 40,000 or fewer
