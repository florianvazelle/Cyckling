# Design

## Context

All placement happens in `FreeRideWorld._place(snap)`, called every frame from `_process` and with `snap = true` on view changes and by the screenshot bench. See proposal.md for the issues.

## Goals / Non-Goals

**Goals:** the smallest changes in `_place` and `Route.direction_at` that fix the four issues.

**Non-Goals:** terrain folding at hairpins (terrain generation, not the camera); new views; collision tests against scenery meshes; touching the rider or building models.

## Decisions

- **Smooth heading in `Route.direction_at`**: the horizontal direction from `position_at(d - step/2)` to `position_at(d + step/2)`. `position_at` is piecewise linear, so this chord turns continuously. Only `FreeRideWorld` calls `direction_at`, so the change reaches the rider, the rival and the camera at once. Alternative: smooth the heading over time in `_place`, which still steps at low speed and adds state.
- **Ease the offset, not the position**: keep `_cam_offset` (eye minus rider) and ease it with `1 - exp(-10 * delta)` (about the old 0.15 per frame at 60 fps). The eye is `rider + offset`, so steady riding has no lag at any speed or fps; turns and grade changes are still softened. Alternative: keep easing the position with a delta-based factor, which fixes the fps dependence but keeps the speed-dependent lag.
- **Eye on the route**: `position_at(distance - back)` replaces `rider - direction * back` (negative `back` for the back view lands ahead). The eye stays over the road through bends and follows the road's grade.
- **No ground clamp for the side view**: tried lifting the eye above `Terrain.height` at its offset, but 5 m out is always the ditch (−0.29 m at most on every bundled route), so it never triggered; dropped. What the side view runs into at hairpins is the folded ground mesh, a terrain fix.
- **Headlight**: add it to the world instead of the rider and set its position from the rider's transform in `_place`, so hiding the rider in first person leaves it on.

## Risks / Trade-offs

- [At a hairpin the far view's look-ahead point is round the bend, so the rider is off-centre] → acceptable while the rider stays in frame; checked by screenshot.
- [The smoothed heading follows a 10 m chord, so the rider points slightly inside a tight bend] → under a metre over a sample, not visible.
