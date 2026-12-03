# Tasks

## 1. Areas as data

- [x] 1.1 Add `scripts/areas.gd` (`Areas`): `DEFS` for fields, forest, vineyard and mountain (ground colours, `hill`, optional `bands`, `props`), and `Areas.along(route)` (one area per 500 m chunk, cached). Mountain comes from climbs with ≥ 150 m gain or ≥ 400 m above the lowest point. Lowland stretches are 6–12 chunks seeded by `hash(route.name)`, a leftover under 6 chunks joins the previous stretch, there are no back-to-back repeats, and mountain runs under 2 chunks are absorbed. Verify with tests in `tests/test_routes.gd`: the same route gives the same list twice. A flat 40 km route gives ≥ 7 stretches of 3–6 km (the last up to 9 km) with no repeats. A route with a 700 m climb is mountain along it. The generated road and a route without elevation have no mountain.
- [x] 1.2 Move `Scenery.PROPS` into `Areas.DEFS[...].props`, and give `GraphicsService.prop_count` an `area` argument. Update `tests/test_models.gd`: every prop of every area has a budget, the chunk budget is checked per area, and there are ≥ 8 kinds per area with the km stone. Verify that `test_graphics.gd` and `test_models.gd` pass with the old models before any new ones exist (fields uses only today's models).

## 2. New models

- [x] 2.1 Add `vine_row`, `plane_tree`, `poplar`, `chalet`, `stone_hut` and `peak` to `tools/make_models.py`, with budgets in `test_models.gd` (300, 600, 300, 1500, 600, 200). Export them to `assets/models/`. Verify that `test_models_within_budget` passes, and render one thumbnail per model.

## 3. Areas in the world

- [x] 3.1 `_build_chunk` uses the chunk's area: its props, `hill` scale and ground colours as vertex colours (`vertex_color_use_as_albedo`), and colour bands for fields. Verify with screenshots of one chunk of each area in the far view at morning.
- [x] 3.2 Add the line placer (plane trees and poplars at ±5.5 m, every 12–15 m over 100–300 m runs) and the row placer (vine rows parallel to the road, fixed offsets, capped per preset as in the design). Verify with a test that no instance of any area lies within 4 m of the road centre at its own sample, and with a vineyard screenshot.
- [x] 3.3 Transition chunks: mix the counts of both areas, put area b's props in the far half, and lerp the ground colour and `hill`. Verify with a screenshot sequence riding from forest into fields, which shows no hard line.
- [ ] 3.4 Distant peaks in mountain chunks (3–5 per chunk, 600–1500 m off, within 1100 m on Low). Verify with a morning and a golden-hour screenshot on a mountain route, with no z-fighting on the web export.
- [x] 3.5 Re-run `test_chunk_within_budget` for all four areas on High, and tune counts until it passes. Verify the demo ride holds 60 fps on Low through all four areas.

## 4. Area name on the HUD

- [x] 4.1 Add `HudFormat.area_name(area)`, `ride_screen.gd show_area(name)` (a 5 s card in the climb-cards row) and the area-change check in `FreeRideWorld` (on change, and once at the first pedal stroke). Verify with a test of `area_name` in `tests/test_layout.gd`, screenshots at 1280×720 and 800×480 with `tests/layout_check.gd` clean, and a driven ride that shows "Vineyards" when crossing into a vineyard stretch.
- [x] 4.2 Add French rows in `assets/i18n/strings.csv` (Champs, Forêt, Vignes, Montagne). Verify that `test_language.gd` and `test_ui_text_glyphs` pass.

## 5. Checks

- [x] 5.1 Run `godot --headless -s tests/run_tests.gd`, and verify that all suites pass.

## Workflow follow-up

- Apply after `road-polish`.
- Ride one real alpine GPX and one flat route on a trainer to judge stretch lengths and the mood before archiving.
- Sync specs and archive after the tasks pass.
