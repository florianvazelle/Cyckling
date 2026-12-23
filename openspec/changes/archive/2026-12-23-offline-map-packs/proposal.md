# Proposal

## Why

The plan "addon Godot de cartes hors ligne pour home trainer" (https://claude.ai/artifact/9ZoY6DR4Mpbq1idaA7kKTs) wants rides on real terrain and real roads, with no network at all in the game. Today the ground beside a route is entirely procedural, and a GPX without elevation is ridden flat. This change covers the plan's stages 1 and 2: the country pack and its builder, then a GPX ridden on real heights. The random route (stage 3), Android (stage 4) and web (stage 5) are separate changes that build on it.

## What Changes

- **Country pack (`.ridepack`)**: a ZIP holding a manifest, real heights (Copernicus GLO-90, one point every 90 m), the road network (OpenStreetMap) and the start towns. Packs live in `user://packs/`. The road network and the towns are written now so the pack size can be measured, but the game reads them only from stage 3 on.
- **Pack builder**: a command-line Rust program in `native/ridepack/`, separate from the game. It is the only piece that downloads anything. It builds a pack for one département, and then for France. Building France gives the real pack size.
- **Pack library in the game**: the routes screen imports, lists and deletes map packs. A pack is checked before use: format version, expected entry names only, and tile sizes. Its credits (OpenStreetMap, Copernicus) show on the routes screen and the credits screen.
- **Real terrain around a route**: when an installed pack covers a route (imported or bundled), the ground beyond the shoulder follows the real heights:
  - it joins the road smoothly, so the road neither floats nor sinks;
  - it is shifted to fit the route's own elevation where the two disagree;
  - procedural detail is added on top of the 90 m grid;
  - beyond the 400 m strip, real ground carries on out to the camera's far plane, replacing the procedural distant peaks.
  The shoulder, ditch and the rule that keeps other parts of the route above the ground stay as they are. Without a pack, the terrain stays procedural.
- **GPX without elevation**: takes its elevation from an installed pack that covers it, and is listed with real climbing. With no pack it is still ridden flat with the warning, as today. Installing a pack later also fixes GPX files imported earlier, because the elevation is filled each time the route loads.
- The routes list marks a route ridden on real terrain.
- Non-goals: bundling the France pack with the game, DLC distribution, the random route and its roads and towns in the game, map packs on web, Android checks beyond "nothing breaks", bridge and tunnel handling for GPX files without elevation, real heights for the painted backdrop ring beyond the far plane, water for lakes.

## Capabilities

### New Capabilities

- `map-packs`: the `.ridepack` format, importing, listing, checking and deleting packs in the game, and their credits.
- `pack-builder`: the offline Rust tool that downloads the source data and writes a pack for an area.
- `real-terrain`: the ground around a route follows a pack's real heights, fitted to the road.

### Modified Capabilities

- `route-library`: "Missing elevation". A GPX without elevation takes it from a covering pack, and is flat only when no pack covers it.

## Impact

- New: `native/ridepack/` (a Rust crate, plus `ridepack` in `flake.nix` and the Justfile), `scripts/ride_packs.gd` (pack reading and height sampling), `tests/test_ride_packs.gd`, and a small fixture pack in `tests/fixtures/`.
- Changed:
  - `scripts/route.gd`: fills missing elevation from a height source;
  - `scripts/route_library.gd`: fills elevation when a route loads, stores the start point, and adds the pack credits;
  - `scripts/terrain.gd`: blends in the real heights;
  - `scenes/routes_screen.gd`: imports and lists packs and marks routes on real terrain;
  - `scenes/credits.gd`: the pack credits.
- Strings: new routes screen and import messages, each with a French row.
- The "Trainer Ride HUD" design canvas: the routes board.
- No new Godot dependency: the game reads packs with Godot's built-in `ZIPReader`.
