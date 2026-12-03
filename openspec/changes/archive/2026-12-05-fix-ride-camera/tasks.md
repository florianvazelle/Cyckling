# Tasks

## 1. Heading

- [x] 1.1 `Route.direction_at` returns a heading that turns smoothly between samples; `test_heading_smooth_across_samples` in `tests/test_routes.gd` checks no sample boundary of Alpe d'Huez jumps by 1° or more (it was 100°).

## 2. Camera placement (`scenes/free_ride_world.gd`)

- [x] 2.1 Eye point on the route `back` metres behind (or ahead); checked with after shots at Chianti 19.46 km and the hairpins.
- [x] 2.2 Ease the offset from the rider with `1 - exp(-10 * delta)`; `_place(true)` still snaps (bench shots stay sharp).
- [x] 2.3 Headlight on in first person at night; checked with a night first-person shot at Chianti 3 km.

## 3. Verify

- [x] 3.1 `just test` (unit suite, HUD fit check, UI check): 0 failures.
- [x] 3.2 After shots of every view at the same spots as before, compared side by side.
