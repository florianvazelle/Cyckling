# Proposal

## Why

The ride camera snaps on bends, trails further behind the rider the lower the frame rate, can leave the road at hairpins, and loses the night headlight in first person. Shots on Chianti and Alpe d'Huez (all six views; climb, descent, corner, hairpin) plus a code read and route probes found these issues:

| # | Issue | Evidence |
|---|-------|----------|
| 1 | **Heading snaps every 10 m.** `Route.direction_at` returned the direction of the whole sample segment, so the rider's heading and every camera offset built from it jumped at each sample. On Chianti 1522 of 5968 sample boundaries jump by more than 5° (worst 180° at the 30.09 km turn); on Alpe d'Huez 464 of 1520 (worst 100°). At the 19.46 km corner the rider still points down the old segment. | probe of `direction_at(d ± 0.01)`; `cam_before/sheet_chianti_19460.png` vs `cam_after/` |
| 2 | **Frame-rate dependent smoothing and lag.** `_place` eased the camera with `lerp(eye, 0.15)` per frame. The camera trails its target by about `speed / fps × 5.7`: at 40 km/h that is 1 m at 60 fps and 2 m at 30 fps, so the rider looks smaller (far, close-up) or bigger (back view) on slow machines and the web, and the first-person eye sits behind the rider. | `scenes/free_ride_world.gd` `_place` (bench stills snap, so this one has no screenshot) |
| 3 | **Chase eye off the road at hairpins.** The eye was placed at `rider − direction × back`, a straight line that leaves the road on a hairpin: up to 6.4 m off the road centre in the far view (Chianti 30.08 km; 5 spots on Chianti, 2 on Alpe d'Huez past the ditch), and 24 m in the helicopter view. | route probe |
| 4 | **No headlight in first person at night.** The headlight was a child of the rider, and first person hides the rider, so the road goes dark. | `cam_night/sheet.png` (left far, right first person); after: `cam_night_after/before_after_v3.png` |

Screenshots are in `/tmp/claude-1000/-home-florian-cyckling-project/d517e89f-5cdd-42e1-b0c8-f5c17bbf9212/scratchpad/` (`cam_before/`, `cam_after/`, `cam_night/`, `cam_night_after/`).

Checked and fine: framing on the steepest climb (17 %, Chianti 17.76 km) and descent (13 %, 19.46 km) in every view, no horizon tilt (the camera only rolls with the existing effort shake), near plane in first person (the rider is hidden), view cycling order and snap on switching.

**Not camera issues** (out of scope, for the terrain owner): at the Alpe d'Huez hairpins (3.4 km, 5.85 km) and the Chianti U-turn (30.09 km) the ground mesh folds over the road: rock and grass slabs hang above the rider and fill the far, close-up, side and back views. The side camera at 5 m out is always above the local ground there (that ground is the ditch, −0.29 m at most on all bundled routes), so the slabs come from neighbouring samples' columns crossing on the inside of the bend. No camera placement avoids them. Evidence: `cam_before/sheet_alpe-dhuez_3400.png`, `cam_before/sheet_alpe-dhuez_5850.png`, `cam_before/sheet_chianti_30090.png` (same in `cam_after/`).

## What Changes

- `Route.direction_at` takes the heading over one sample around the distance, so it turns smoothly (fixes 1 for the rider, the rival and every view).
- The camera eases its offset from the rider, not its world position, with a frame-rate independent factor `1 − exp(−10·delta)`: no lag behind a moving rider, the same feel at any fps (fixes 2).
- The chase, back and helicopter views take their eye point on the route itself, `back` metres behind (or ahead), instead of along a straight line (fixes 3).
- The headlight is a child of the world and follows the rider's transform, so it stays on in first person (fixes 4).

## Capabilities

### New Capabilities
- none

### Modified Capabilities
- `free-ride`: the Camera views requirement gains smooth following on bends and at any frame rate, following the road at hairpins, and the headlight in first person.

## Impact

- `scripts/route.gd` (`direction_at`), `scenes/free_ride_world.gd` (`_place`, headlight).
- `tests/test_routes.gd`: a check that the heading is continuous across samples.
- No change to saved data, the HUD, keys or presets.
