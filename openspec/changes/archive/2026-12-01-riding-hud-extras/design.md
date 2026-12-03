# Design

## Context

Every ride runs in `scenes/free_ride_world.gd`, which instantiates `scenes/ride_screen.tscn` as its HUD and pushes route progress through `update_route(text, distance)`. Indoor rides and workouts ride a generated flat road (`Route.generated`), and the HUD's `_route` stays null for them. `ui-ux-polish` already built (and this change keeps): the metrics card, control stack, mode card, banner text (`HudFormat.workout_banner`, which already produces "Sweet spot 1 of 2 · Next: 5:00 easy at 138 W" and appends "on feel"), the lap card with lap and best lap (`HudFormat.lap_times`), `WorkoutGraph`, and `PowerStrip` (which already has an unused `hr` array drawn on a fixed 60–200 scale). `ElevationProfile` draws the whole route. The profile already stores `max_hr`.

## Goals / Non-Goals

**Goals:**
- Fill exactly the gap in the 7 "Riding experience" items, reusing the existing HUD, charts and world.
- Keep the new logic that can go wrong (climb detection, bests, HR range) pure and unit-tested.

**Non-Goals:**
- Reward loop, other riders, saving the camera view, a separate pre-ride settings screen, street lights or night scenery models.

## Decisions

### Climbs are found from `Route.ele`, lazily
`Route.climbs() -> Array` (cached) walks the smoothed elevation: start at a local low, follow the rise, keep a running peak, and end the climb when the road drops 10 m below that peak or the route ends. The climb is low→peak and is kept if it is ≥ 500 m, ≥ 30 m gain, ≥ 3 % average. Each climb is `{"start": m, "end": m, "gain": m}`. Empty when `has_elevation` is false (this covers generated roads). Rejected: storing climbs in the GPX or a sidecar file; the bundled routes are already in memory and the walk is O(samples).

### Climb time counts recorded seconds
`FreeRideWorld` connects `Recorder.ticked` and adds a second while `distance` is inside the current climb, so pauses never count. Entering a climb resets the count. Climbs entered part way (not possible today since rides start at 0 m, but cheap to guard) are not timed for a best.

### Personal bests: `scripts/climb_bests.gd`
A static class like `RideHistory`: `user://climbs.json` holds `{key: seconds}` via `JsonFile`. `ClimbBests.record(key, seconds) -> {"best": int, "new_best": bool}` and `ClimbBests.best(key) -> int (-1 if none)`. Key: `"<route name>@<start in whole 100 m>"`. Assumption: route names are stable enough; two imported routes with the same name and the same climb start would share a best, which is acceptable. The `dir` var is overridable for tests, like `RideHistory.dir`.

### HUD cards come from the world, like `update_route`
`ride_screen.gd` gets `show_climb(climb, distance, seconds)` (shows the climb card under the banner, hides it when `climb` is empty) and `show_summit(seconds, best, new_best)` (a card that hides after 10 s with a `get_tree().create_timer`). The climb profile is `ElevationProfile` with two new properties: `from`/`to` (metres, defaulting to the whole route) and `by_grade` (fill each column with a grade colour: < 3 % green, < 6 % yellow, < 9 % orange, else red, reusing `WorkoutGraph.ZONES` colours). Text helpers go in `HudFormat` (`climb_line(left_m, height_left, seconds)`) so they are testable.

### Lap card: distance left and `scenes/route_map.gd`
`RouteMap` (Control) draws `route.pos` x/−z projected and scaled to fit (decimated to ~300 points) and a dot at `route.position_at(distance)`. It is added to the lap card only when `_route` is set, at 120×90 (compact: 90×70; it stays visible as the lessons require). `update_route` already receives `distance`; it also sets a "12.3 km left" label in the lap card.

### Heart rate on both charts
`HudFormat.hr_range(max_hr) -> Vector2i`: `(round(max_hr*0.5), max_hr)` or `(60, 200)` when unset. `PowerStrip` uses `hr_range` instead of its fixed scale and labels it "HR %d–%d bpm" at the top right when it has any heart rate. `WorkoutGraph` gets the same `hr` array, `hr_range` and line, drawn only when non-empty (mini charts in the library never set it). `ride_screen._process` feeds `s.hr` to both.

### Banner hides without context
In `_process`, the indoor free-ride branch sets the text to "" once started, and `_banner_panel.visible = _banner.text != ""`. Routes and workouts always have text.

### On-feel badge
A label in the metrics card (`UI.status(card, "On feel", "warn")`), visible while `_player` is running an on-feel block (`WorkoutPlayer.is_on_feel(_player.current())`). The power sub-line is replaced by "Ride by effort" during that block. The banner's "target on feel" stays.

### Camera views
`FreeRideWorld.VIEWS` is an array of `[name, back, up, side, look_ahead]` used by `_place`: far (7, 3, 0, 25 — today's camera), close (3.5, 1.6, 0, 15), side (0, 1.4, 5, 0, looking at the rider), first person (eye at 1.6 m on the rider, rider model hidden), back (−6, 2.5, 0, looking back at the rider's face), helicopter (25, 40, 0, 30). V in `FreeRideWorld._unhandled_input` and a "Camera" button in the HUD control stack (signal `camera_pressed` on the ride screen, connected by the world) call `next_view()`, which snaps the camera and flashes the view name for 2 s in the HUD message label.

### Time of day
`Profile.data.time_of_day` in `DEFAULTS` ("morning"), validated in `set_value` against `["morning", "golden", "night"]` like `units`. `FreeRideWorld.LIGHTING` maps each to sky top/horizon colours, sun rotation, colour and energy, ambient energy and fog colour; `apply_time_of_day()` updates the existing `WorldEnvironment` and sun. Night adds an `OmniLight3D` headlight parented to the rider (range ~25 m) so the road stays visible; HUD panels are already on dark translucent backgrounds. The chips (Morning / Golden hour / Night) sit in the HUD control stack and are visible only while idle (before Start), next to Back; picking one calls `Profile.set_value` and emits `time_of_day_changed`, which the world applies at once.

Assumption: the "ride panel" in `TODO.md` means the HUD's control stack before Start, since there is no separate pre-ride panel; a sibling change may add ride settings later and can move the chips.

## Risks / Trade-offs

- `ride_screen.gd` grows; it already has the same build-in-code style, so no split is planned. Sibling changes (`ride-start-and-recovery`, `performance-platforms-sharing`) edit the same file: merge by hand.
- Climb thresholds are a guess tuned on the 4 bundled routes (Alpe d'Huez and Ventoux must give one main climb each); the test pins them.
- Night lighting is judged by eye: a screenshot per time of day is part of the verification.
- First-person view hides the rider model; if the model gets other children later they hide with it.
