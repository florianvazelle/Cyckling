# route-editor Specification

## Purpose

Lets the rider draw their own route on an offline map of an installed map pack, following real roads, and ride it on real terrain.

## Requirements

### Requirement: Opening the editor
The routes screen SHALL offer "New route" beside "Import GPX" when at least one format 2 pack is installed. A drawn route SHALL offer "Edit", which opens its points and saves over it. "New route" SHALL not be offered on web.

#### Scenario: New route
- **GIVEN** the France format 2 pack is installed
- **WHEN** the rider presses "New route"
- **THEN** the editor opens on the whole pack area with no points and the name "My route"

#### Scenario: Only old packs
- **GIVEN** only a format 1 pack is installed
- **WHEN** the rider opens the routes screen
- **THEN** "New route" is disabled and says the map pack must be rebuilt to draw routes

#### Scenario: Edit a drawn route
- **WHEN** the rider edits a drawn route, adds a point at the end and saves
- **THEN** the same route, under the same name, now ends at the new point

### Requirement: Offline map
The map SHALL show relief shading from the pack's heights, the pack's roads at the current level of detail, and city names. Towns SHALL also show once zoomed in. Villages SHALL not show. Smaller roads SHALL appear as the rider zooms in, tracks and paths only in close views. The map SHALL use no network.

#### Scenario: Whole France
- **WHEN** the map shows all of France
- **THEN** the Alps and Pyrenees stand out in the shading, big roads are drawn, and cities such as Paris, Lyon and Marseille are named, with no town names

#### Scenario: Zoomed in
- **WHEN** the rider zooms in on Annecy until the view is about 10 km wide
- **THEN** every road there is drawn, tracks and paths dimmer than paved roads, and Annecy is named

### Requirement: Zoom and pan
The rider SHALL zoom with pinch, the mouse wheel, +/− or the controller's shoulder buttons, and pan by dragging, between the whole pack area and about a 5 km wide view. With the keyboard or a controller, Enter takes the map: the arrows or the stick then pan, Enter adds a point at the crosshair, and Esc gives the arrows back to moving between controls.

#### Scenario: Wheel zoom
- **WHEN** the rider turns the mouse wheel over Grenoble
- **THEN** the map zooms around Grenoble, which stays under the pointer

#### Scenario: Keyboard
- **WHEN** the rider focuses the map, presses Enter, then Enter, three times Right and Enter
- **THEN** two points are added, the second east of the first, with the leg between them

### Requirement: Points and road legs
A tap SHALL add a point snapped to the nearest road at the current level of detail. From the second point on, each leg SHALL follow roads from the previous point, preferring paved and quieter roads, using tracks and paths only when they save a long detour, never against a one-way road. Legs SHALL never cross land with no road.

#### Scenario: Two points in a valley
- **WHEN** the rider taps Annecy then Thônes, zoomed in
- **THEN** the leg follows the road through the valley, not a straight line over the mountain

#### Scenario: One-way street
- **WHEN** a leg's shortest way would go against a one-way street
- **THEN** the leg takes another way

#### Scenario: No road joins the points
- **WHEN** the rider taps a point that no road from the previous point reaches
- **THEN** the point is not added and the editor says no road joins it

### Requirement: Level of detail
With a view larger than about three square degrees, only big roads SHALL be used and a new leg SHALL follow big roads. With a smaller view (about a département), the roads of the tiles in view SHALL be used and a new leg SHALL follow any road. The map SHALL say which level is in use. A drawn leg SHALL keep its way when the zoom changes. A big-road leg whose start is off the big roads SHALL first reach the nearest big road by small roads.

#### Scenario: Zoomed-out leg
- **WHEN** the rider, viewing all of France, taps Lyon then Grenoble
- **THEN** the leg follows big roads only

#### Scenario: Zoom keeps legs
- **WHEN** the rider draws a leg zoomed out, then zooms in
- **THEN** the leg is drawn along the same roads

#### Scenario: Mixed levels
- **GIVEN** a last point on a small road near Annecy, placed zoomed in
- **WHEN** the rider zooms out and taps Lyon
- **THEN** the leg goes by small roads to the nearest big road, then by big roads to Lyon

### Requirement: Leg limits
A zoomed-in leg SHALL stay within the tiles in view. A zoomed-out leg SHALL be at most about 300 km by road. A tap beyond a limit SHALL not be added, and the editor SHALL say to zoom out or add a point in between.

#### Scenario: Too far
- **WHEN** the rider taps Lille then Nice, zoomed out
- **THEN** no leg is added and the editor says to add a point in between

### Requirement: Editing and totals
The editor SHALL offer undo last point and clear (after confirmation). While drawing it SHALL show the total distance, total climbing from the pack's heights, and the elevation profile, updated after each change. A leg SHALL be added within 2 seconds of the tap on the target phone.

#### Scenario: Undo
- **WHEN** the rider presses Undo after the third point
- **THEN** the third point and its leg go away, and distance and climbing drop back

### Requirement: Saving and riding
"Save" SHALL be refused with the reason shown for fewer than two points or an empty name. A saved route SHALL be listed with the library routes, marked as drawn and on real terrain, and selected. "Ride" SHALL save, then start a free ride on it. "Back" with unsaved changes SHALL ask before discarding them.

#### Scenario: Save and ride
- **WHEN** the rider draws three points and presses "Ride"
- **THEN** the route is saved, listed in the library, and a free ride starts at its first point on real terrain

#### Scenario: One point
- **WHEN** the rider presses "Save" with one point
- **THEN** nothing is stored and the editor says the route needs at least two points

### Requirement: Editor layout
The editor SHALL be usable with touch, mouse, keyboard and game controllers, with "Save" and "Ride" always visible. It SHALL fit a 593×356 logical window, and all of its text except place names SHALL be translated.

#### Scenario: Small window
- **WHEN** the editor is shown in a 593×356 window
- **THEN** the map, totals, profile and buttons fit with no overflow
