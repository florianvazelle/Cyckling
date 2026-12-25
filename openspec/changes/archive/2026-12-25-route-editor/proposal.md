# Proposal

## Why

Map packs now carry the real road network of France, but the game only reads their heights: a rider can ride only bundled routes or a GPX made elsewhere. A route editor that draws on the pack's roads, the way the workout editor builds workouts, lets riders plan their own real rides offline in the app.

## What Changes

- New route editor, opened from the routes screen ("New route", and "Edit" on a drawn route): an offline map with relief shading from the pack's heights, the pack's cities and towns, zoom and pan by touch, mouse wheel, keyboard and controller.
- The rider taps points; each leg between two points follows real roads, chosen by a shortest-path search that prefers paved, quiet roads, keeps off tracks and paths unless nothing else joins the points, and respects one-way roads.
- Two levels of detail chosen by zoom: zoomed out, only the big roads are shown and legs follow them; zoomed in to about a département, the roads of the tiles in view are shown and legs follow any road. A leg keeps the level it was drawn with.
- Live distance, climbing and elevation profile while drawing; undo the last point, clear, save under a name. A saved route is listed in the library like an imported GPX, can be edited again, and rides on real terrain.
- **BREAKING** Pack format 2: the single `roads.bin` is replaced by a whole-area big-road graph and one road graph per 1°×1° tile. The game still reads format 1 packs for heights, but the editor asks for a rebuilt pack. The France pack attached to releases is rebuilt.
- The road search runs in Rust in a new GDExtension crate (`native/router`), separate from the Bluetooth one, built for desktop and Android.
- Not offered on web, like pack import.

## Capabilities

### New Capabilities
- `route-editor`: drawing a route on the offline map: map display and level of detail, road-snapped legs, editing, totals, saving and riding.

### Modified Capabilities
- `map-packs`: pack format 2 (big-road graph and tiled road graphs), format 1 packs still accepted for heights.
- `pack-builder`: writes format 2 roads.
- `route-library`: drawn routes are listed, edited and deleted alongside imported GPX routes.

## Impact

- `native/ridepack` (builder, `FORMAT.md`): new road encoding and its tests; France pack rebuild in `.github/workflows/build.yml`.
- New `native/router` crate and `bin/roulibrr_router.gdextension` (desktop and Android builds in `.github/workflows/native.yml`, downloaded in `build.yml`, shipped by the Nix package and the AppImage); `native/ble` is unchanged. The Android export no longer excludes `bin/`.
- `scripts/ride_packs.gd` (format 2 reading, towns, road tiles, shading), new `scripts/route_draft.gd`, `scripts/route_library.gd`, `scenes/routes_screen.gd`, new `scenes/route_editor.*` and `scenes/route_draw_map.gd`, `assets/i18n/*`.
- Tests: Rust unit tests for encoding and routing, `tests/test_ride_packs.gd`, `tests/test_route_draft.gd`, `tests/ui_check.gd`, the regenerated `tests/fixtures/tiny.ridepack`.
