# Proposal

## Why

Opening a ride builds the whole 3D world in one go. `UI.go` calls `change_scene_to_file("free_ride")`, and `FreeRideWorld._ready` then loads every prop model, the textures and shaders, the two rider rigs, the HUD and the first chunks within one frame. In the browser this takes several seconds. The web build has `thread_support=false`, so nothing else runs meanwhile, and the first frames also compile shaders. All that time the rider sees a frozen, blank navy cover, which looks like the app has hung.

## What Changes

- Opening a ride shows a loading screen on the navy cover: the route name, a progress bar and a short label for each stage ("Loading scenery", "Building the road"…).
- The world is built in stages, with frames rendered in between, so the bar and the label move on during the load instead of freezing.
- The cover stays up until the world has been drawn for a few frames, so shaders are compiled behind it. It fades out to show a finished world, never a half-built one.
- This works on every platform. On fast desktops the screen shows only briefly.
- The existing rule that a screen change takes under 0.5 s no longer applies when opening a ride. It still applies to every menu-to-menu change.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `ui-motion`: "Screen transitions" gains an exception for opening the ride world, and a new "Ride loading screen" requirement covers what the rider sees while the world builds.

## Impact

- `scenes/ui.gd` (`UI.go`, the cover): shows the loading content and waits for the world to say it is ready before uncovering.
- `scenes/free_ride_world.gd` (`_ready`): split into stages that yield a frame between them, plus a `loaded` signal or flag.
- `scripts/bench.gd`, `scripts/demo.gd`, the world-screenshots and design-canvas-sync probe scripts: these must wait for the world to finish loading, not just for `current_scene` to exist.
- No new dependencies and no export preset change. Threads stay off on the web.
