# Design

## Context

- `UI.go(tree, "free_ride")` fades in a navy `ColorRect` cover. It lives on a `CanvasLayer` at layer 128 on the root, so it survives scene changes. Then it calls `change_scene_to_file` and uncovers on `scene_changed`.
- `free_ride.tscn` is a bare `Node3D` with `free_ride_world.gd`. All the cost is in `FreeRideWorld._ready`, which runs in one frame:
  - the environment and materials;
  - about 30 `.glb` loads through `Scenery.mesh_of`, plus their `_far` variants;
  - the rider and rival rigs;
  - the camera, backdrop and HUD (`ride_screen.tscn`);
  - `_place(true)`, which builds every chunk from `KEEP_BEHIND` to `Graphics.current().ahead`.
- Then the first drawn frames compile shaders, which happens on first draw in the Compatibility renderer.
- The web export has `thread_support=false`. GitHub Pages can't send the COOP/COEP headers that a threaded build needs.
- These callers open the world: `main_menu.gd`, `workouts_screen.gd`, `routes_screen.gd`, `profile_screen.gd` and `demo.gd` through `UI.go`; `bench.gd` (used by world-screenshots) through `UI.go`; and the design-canvas-sync `probe.gd`, which instantiates the scene directly.

## Goals / Non-Goals

**Goals:**
- The cover shows the route name, a stage label and a progress bar that moves on during the load, in the browser too.
- The cover fades away only after the world and HUD have been drawn.
- Every existing caller keeps working, with no change to how a ride is chosen.

**Non-Goals:**
- Making the load faster: smaller `.glb` files, fewer models or caching meshes between rides. Worth doing later. `just bench` can measure stage times once stages exist.
- Spreading chunk builds over frames during the ride. Chunks built mid-ride stay as they are.
- A loading screen for any other screen. Menu screens load fast enough.

## Decisions

### 1. Stage `_ready` with frame yields, not threads
`_ready` becomes a sequence of stages with `await get_tree().process_frame` between them. Each stage reports a fraction and a label first.

The stages are:
- set-up and materials;
- props, a few models per frame so the bar moves during the longest stage;
- riders;
- camera and backdrop;
- HUD;
- first chunks, one per frame.

Each frame between stages draws the cover, so the bar updates.

- *Alternative: `ResourceLoader.load_threaded_request`.* Rejected. Without thread support it runs on the main thread when polled, so the UI doesn't update any sooner. Most of the cost is also not resource loading but mesh extraction and chunk building in GDScript.
- *Alternative: enable web threads.* Rejected. Pages can't serve COOP/COEP, and threads would break Safari and embedded hosts.

### 2. The loading content lives on the existing `UI.go` cover
The route name, the label and the bar are children of the persistent cover in `ui.gd`, hidden by default. `UI.go` shows them when the target scene is `free_ride`, and waits one frame after the fade so they're painted before the blocking `change_scene_to_file`. This reuses the cover's layer, its colour and its survival across scene changes. No new scene is needed.

### 3. The world tells the cover when it is done, through signals
`FreeRideWorld` gets `signal load_progress(fraction: float, label: String)`, `signal loaded` and a `is_loaded` flag.

On `scene_changed`, `UI.go` checks the new scene. If it has a `loaded` signal and `is_loaded` is false, `UI.go` connects to it and keeps the cover up. Otherwise it uncovers as before. The world stays unaware of the UI, and any future heavy scene can opt in the same way.

### 4. Shader warm-up before `loaded`
After the last stage, the world calls `_place(true)` and then waits three rendered frames with the camera in its ride position, behind the opaque cover, before it emits `loaded`. In Compatibility, shaders compile when first drawn, and the cover sits on a canvas layer above the 3D view, so the 3D scene is still drawn behind it. Three frames is enough for the opaque, transparent and shadow passes.

### 5. Nothing rides until loaded
- `_process` returns early while `is_loaded` is false. Physics, the trainer grade and `Recorder.set_values` all wait.
- The HUD is built in a late stage, so the demo's self-starting ride and the start button can't fire before then.
- `_exit_tree` stays safe if the rider leaves mid-load, for example when the window closes. Any stage that resumes after the node has left the tree stops: each `await` is followed by an `is_inside_tree()` check.

### 6. Progress weights
Each stage gets a fixed share of the bar, roughly matched to its cost: props are the largest share, then chunks. The shares are constants next to the stages. They're tuned once from `just bench` timings in Chrome, not measured at run time.

### 7. Reduced motion and language
- The bar's value is tweened only when `UI.motion_ok()`. Otherwise it is set directly.
- The final uncover uses the existing `_uncover` timings.
- Labels go through `tr()` and get French entries in the existing translation file.

## Risks / Trade-offs

- [A single model or chunk still blocks for longer than a frame, so the bar stalls on it] → Split props into small batches. The spec asks only that the bar moves at least once per stage, not that it moves smoothly.
- [Async `_ready` changes the order other code relies on, because `scene_changed` now fires before the HUD and rider exist] → Callers that touch the world (`bench.gd`, `probe.gd`) wait for `loaded`. A grep for `current_scene` and `free_ride` finds the rest. `bench.gd` already checks `world.route`; it will check `is_loaded`.
- [Three warm-up frames may not cover every shader, such as night lights, rain or village props that are off screen at the start] → Accepted. The visible start is what counts. Later hitches are a separate topic.
- [Headless runs (`--headless`) don't render, so the warm-up frames pass instantly] → Fine for tests. Frame yields still happen.
