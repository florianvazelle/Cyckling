# Tasks

## 1. Shared finish

- [x] 1.1 Paint `assets/textures/rider_detail.png` (512²) in `tools/make_textures.py` with the cells in design §1 (fabric, carbon, vent mesh, rubber, skin, plain, hoops, stripe, lens gradient), with hoops and stripe in the same row as plain. Verify by importing headless and viewing the PNG: every cell is grey (light, so the tint stays true) except the lens gradient.
- [x] 1.2 In `make_models.py`, make `finish()` and `group()` for material parts smooth with weighted normals and `SHARP` edges, add cell UV helpers for the detail texture, and bake AO into `COLOR_0` for the rider, items and bike. Add rider, item and bike triangle budgets (design §8) to `tests/test_models.gd`, and a test that the body has the `jersey`, `shorts`, `shoes` and `skin` surfaces and the bike `Frame` has `frame`. Verify that the tests pass on a test export of the current shapes.

## 2. Items

- [x] 2.1 Rebuild `helmet_road` (classic reference) and `helmet_aero` (aero reference) with their fixed colourways, straps and vents, and no branding. Verify with a thumbnail render of each beside the reference, that they sit on `rider_body`'s head with no gap or clipping in a side view, and that the budget test passes.
- [x] 2.2 Rebuild `glasses_sport` (shield lens, clear frame, black arms) and `glasses_round` in the same finish. Verify with thumbnails, a fit check on the head (the lens clears the face and the arms reach the ears), and the budget test.
- [x] 2.3 Rebuild `helmet_urban`, `cap` and `beanie` in the same finish, keeping their shapes and colours. Verify with thumbnails and the budget test.
- [x] 2.4 Rebuild the `shoes` item as the rigid sole, heel pad and cleat (design §4), keeping the `Left` and `Right` nodes. Verify that `test_items_follow_head_and_feet` passes.

## 3. Rider body

- [x] 3.1 Rebuild `rider_body` smooth on the same joint table (design §3), with a shoe upper that matches the new soles and mitten hands with a thumb. Verify with a front and side thumbnail in the A-pose, and with `test_models` budgets.
- [x] 3.2 Re-run `rig_rider.py` and `make_rider_anims.py`, then `godot --headless --import`. Verify that `tests/test_rider.gd` and `test_rider_sits_on_the_bike` pass, and with a close-up screenshot sequence of pedalling, standing, foot down and arm up with no pinching at hips, knees or shoulders.

## 4. Generic bike

- [x] 4.1 Rebuild `bike_generic` around the unchanged `BB`, `Saddle`, `Bars`, wheel centres and wheel radius (design §5): aero tubes, deep rims with bladed spokes, integrated bars, and the `frame` material on `Frame`. Verify that `tests/test_bikes.gd` and `tests/test_rider.gd` pass, and with a side thumbnail showing the hands on the bars and the feet on the pedals.

## 5. Recolouring

- [x] 5.1 In `RiderRig`, set vertex colour as albedo on loaded rider, bike and item materials, and replace the triplanar `_pattern` with a `uv1_offset` to the pattern cell. Add a test that `set_color("jersey", red, "hoops")` keeps the detail texture, sets a non-zero offset, and does not change another `RiderRig`'s jersey. Verify that the tests pass and with a My rider screenshot of a red hooped jersey (the `rider-customisation` "Red jersey with hoops" scenario).

## 6. Integration checks

- [x] 6.1 Run `just test` and verify that all suites pass.
- [x] 6.2 Run `just bench low` and `just bench high` on Chianti, and verify that draw calls and fps stay within the `graphics-and-display` budgets.
- [ ] 6.3 Take screenshots of the far and close-up views with the rider and the rival, at morning, golden hour and night, on Low and High. Compare them against `~/Downloads/cycle-refs/hud`, and save them in `openspec/changes/rider-visual-overhaul/shots/` for review.

## Workflow follow-up

- Apply after `world-visual-overhaul` task 10.1 (shadows and the Low blob shadow).
- Sync specs and archive after the tasks pass.
