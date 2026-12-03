# Proposal

## Why

Every kilometre of every ride looks the same today: the same green ground, the same mix of trees, bushes and barns. A long ride has no sense of travelling anywhere. French landscapes, such as wheat fields lined with plane trees, deep forest, vineyards on rolling slopes and mountains, give a ride moods that change and the feeling of a journey, without accounts, network or map data.

## What Changes

- **Four areas**: fields, forest, vineyard and mountain. Each has its own ground colours, hill shape, scenery mix and roadside, all outside the road edges.
  - *Fields*: open land with bands of wheat-gold and sunflower-yellow ground, hay bales, rows of plane trees or poplars along the road, a farmhouse now and then.
  - *Forest*: dense pines and broad trees close to the road, darker ground, rocks, few buildings.
  - *Vineyard*: neat rows of vines on gentle slopes, low stone walls, a small stone hut.
  - *Mountain*: deeper valleys, rocks and pines, chalets, and a ring of distant peaks on the horizon.
- **The route decides the journey**: stretches on high ground or long climbs become mountain. The rest of the route is a seeded sequence of fields, forest and vineyard stretches, 3 to 6 km each, never the same area twice in a row. The same route always gives the same journey, including the generated indoor road (which has no mountains, since it is flat).
- **Gentle transitions**: between two areas, one 500 m stretch mixes the scenery of both and blends the ground colours.
- **Area name on entry**: on entering a new area, the HUD shows its name ("Vineyards") for a few seconds in the contextual card row.
- **Same performance budget**: every area keeps within today's per-chunk triangle budget and scales with the graphics preset, as scenery does now.
- **New low-poly models** built by `tools/make_models.py`: vine row, plane tree, poplar, chalet, stone hut, distant peak.
- Out of scope: area sounds, real land-cover or region data from GPS coordinates, the rider choosing areas, villages and towns, lavender or other regional areas, snow and weather, ground rising above the road (cliffs).

## Capabilities

### New Capabilities
- `route-areas`: how a route is split into areas, what each area shows beside the road, the transitions, and the area name on the HUD.

### Modified Capabilities
- None. The `free-ride` "Stylized world and route display" requirement still holds, and areas refine what the scattered scenery is.

## Impact

- New `scripts/areas.gd` (`Areas`): area definitions as data, and `Areas.along(route)`, which gives one area per 500 m chunk. It is pure and testable.
- `scripts/scenery.gd`: `PROPS` becomes per area. `ALONG_ROAD` gains vine rows and roadside trees.
- `scenes/free_ride_world.gd`: `_build_chunk` uses the chunk's area (and the next one, for blending) for props, ground vertex colours and `_hill`. Distant peaks are added in mountain chunks. The HUD is told when the area changes.
- `scenes/ride_screen.gd`: a short area card in the contextual card row.
- `tools/make_models.py` and `assets/models/*.glb`: 6 new models.
- `tests/test_models.gd`: budgets per new model, chunk budget and variety per area. New tests for `Areas.along`.
- French rows in `assets/i18n/strings.csv` for the area names.
- Depends on `road-polish` (the indexed ground grid with vertex colours).
