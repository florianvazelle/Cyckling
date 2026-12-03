# Proposal

## Why

Only route rides show the 3D world. The plain "Ride" from Home and every workout show a flat dark page with the HUD, which feels empty compared with a route ride. Every ride should have something to look at, even without a route.

## What Changes

- A ride with no route (Home "Ride" and every workout) opens the 3D world instead of the plain HUD page.
- The world rides a procedurally generated road: a winding, flat road with the same low-poly ground and scenery as route rides. The same seed always gives the same road.
- The generated road is visual only: it is flat (0 % grade), so it never changes what the trainer does. A workout keeps ERG, and an indoor ride keeps its ERG/level mode card.
- The generated road never ends during a ride, so it never finishes the ride. Workouts still end when the workout completes.
- Rides on the generated road record no latitude or longitude, since the road is not a real place. Exports carry no map track for them.
- Speed on the generated road comes from the free-ride physics on a 0 % grade, so the rider moves at a speed that matches their power.
- The HUD has no opaque page background in any ride: its translucent panels sit over the world, as they already do for route rides.

## Capabilities

### New Capabilities
- `procedural-road`: the generated road ridden when a ride has no route: how it looks, that it is flat and endless, what it records and how it leaves trainer control alone.

### Modified Capabilities
- `ride-hud`: "Readable over the 3D world" now applies to every ride, not only free rides.

## Impact

- `scenes/free_ride_world.gd`: accepts a ride with no route; skips simulation mode, the grade, lat/lon recording, the route panel and the end-of-route finish for the generated road.
- `scripts/route.gd`: a way to build a generated road as a `Route` so the world's chunk builder is reused unchanged.
- `scenes/main_menu.gd`, `scenes/workouts_screen.gd`: open `free_ride` instead of `ride_screen`.
- `scenes/ride_screen.gd`: drop the opaque background now that it always sits over the world; its own scene stays for the layout tests.
- `tests/test_routes.gd`: tests for the generated road.
- No new dependency. GPU cost on Android and web is the same as a route ride today.
