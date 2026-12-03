# Design

## Context

- `assets/models/cyclist.glb` is one static mesh built by `tools/make_models.py` (Blender, run headless): bike, wheels, crank, legs posed with `knee()`, torso, head and helmet, all merged. `scenes/free_ride_world.gd` loads it as `_rider`, places it on the road, hides it in first person, and adds a headlight at night.
- Camera views, time of day and climbs come from `riding-hud-extras` (being applied); graphics levels and the "?" key table come from `performance-platforms-sharing` (not applied yet); auto-pause and success moments (summit, best lap, finished workout) already exist or arrive with those changes.
- Blender, Node and npm are installed locally. mesh2motion (github.com/scottpetrovic/mesh2motion-app) is an open-source web app that fits a template skeleton (human, quadruped, bird) to a model, auto-skins it, and exports GLB with clips from its animation library. Its library is made of standing/locomotion clips; it has no cycling motion.
- Bikes of real brands: manufacturers don't publish game-ready models. Sketchfab and similar sites list user-made models of real bikes under various licences; trademarks on frames are the brand's.

## Goals / Non-Goals

**Goals:**
- A rigged rider whose legs, body and arms move from live ride data, on any bundled bike.
- Cheap, switchable game-feel effects that respect Reduce motion and the graphics level.
- A small catalogue of real-brand bikes with clean licences and credits.
- A saved, previewable rider look.

**Non-Goals:**
- Unlocking items with the reward loop, a shop, or any online catalogue.
- Facial animation, cloth simulation, other riders.
- Downloading bikes at runtime.
- Rider body shape (height, build) beyond skin tone.

## Decisions

1. **mesh2motion for the rig and skin, Blender for cycling clips.** `make_models.py` exports `rider_body.glb` (unmerged body in an A-pose, no bike). It is loaded in mesh2motion (run locally from its repo with `npm install && npm run dev`, or the hosted app), fitted to the human skeleton, skinned, and exported with its rest pose plus the "Idle" clip. The result is committed as `assets/source/rider_rigged.glb`. A new `tools/make_rider_anims.py` (Blender, headless) imports it and keys the cycling clips on that skeleton: `pedal` (one crank turn, 1 s, loop), `pedal_standing` (same, out of saddle), `coast` (cranks level), `foot_down`, `arm_up` (upper body only), then exports `assets/models/rider.glb`. Alternative: procedural two-bone IK in Godot — fewer files but hand and foot targets per frame, harder to keep natural; baked clips with markers are simpler and cheap at runtime.
2. **Clips driven by an `AnimationTree`.** A blend tree: `pedal`/`pedal_standing` blended by a 0–1 "standing" value (eased over 0.4 s), `TimeScale` = cadence / 60 so one clip loop equals one crank turn; `coast` and `foot_down` through a transition; `arm_up` as a one-shot filtered to spine, shoulder, arm and hand bones. The crank node rotates from the same accumulated phase so feet and pedals stay locked.
3. **Bike as its own scene with markers.** Every bike GLB is wrapped by `scripts/bike_catalog.gd` into a node with `Saddle`, `Bars`, `Crank`, `WheelFront`, `WheelRear` markers (empties named in Blender, or entered in `asset.json` as offsets when the source model has none). The rider is placed so its pelvis sits on `Saddle` and scaled from the saddle–crank distance against the generic bike's; hands snap to `Bars` with a `BoneAttachment3D`-free offset in the clip (bar reach is similar across road bikes; flagged in risks). Wheels named or split in the source turn around their centres; a bike whose wheels are merged into the frame is rejected by the asset test.
4. **Licences as data and a test.** `assets/bikes/<id>/asset.json` holds `brand, model, author, source, licence, title, saddle/bars/crank/wheel offsets`. `tests/test_bikes.gd` fails for a missing field or a licence other than `CC0-1.0` / `CC-BY-4.0`. Credits are generated from these files plus fixed lines for mesh2motion and the font. Brand names appear in the UI as written in the record; logos stay only if the source model includes them under its licence. Sourcing is a maintainer task with a searched shortlist; up to 4 bikes in this change (road, aero, gravel, TT) to keep the web download under +15 MB.
5. **Look as small data.** `scripts/rider_look.gd` saves `user://look.json`: `{head, glasses, jersey, pattern, shorts, shoes, skin, bike, bike_color}` with ids from `data/rider_items.json`. Items are small GLBs in `assets/rider/` attached with `BoneAttachment3D` to the `head` and foot bones; colours are applied with material overrides on named surfaces (`jersey`, `shorts`, `skin`, `shoes`, `frame`). Unknown ids fall back per field.
6. **Juice in one place.** `scenes/ride_feel.gd`, a child of the world, owns FOV kick (lerp on the camera), shake (noise offset on the camera's local rotation, capped at 1°), wind streaks and confetti (`GPUParticles3D`, `CPUParticles3D` on web/compatibility if needed). HUD pops use a `Tween` on the label's scale via `HudFormat`/`ride_screen` helpers. All read `Profile.data.reduce_motion` and the graphics level (defaulting to High until `performance-platforms-sharing` lands).
7. **My rider screen.** A `SubViewportContainer` with its own small world: rider on bike, slow turntable, studio light. Choices as chips (≤ 8 options) or a dropdown for bikes if more than 8. Saved on leaving the screen.

## Risks / Trade-offs

- [mesh2motion is an interactive web tool] Rigging cannot run in CI; the rigged source is committed and the Blender step that follows is scripted and repeatable. If its export format changes, the committed file still works.
- [Licence check depends on honest metadata] The test checks fields, not the truth of the source page; each bike's source URL is reviewed by hand when added.
- [Trademarks] Even under CC-BY, a brand's name and logo stay its trademarks. Shown as a factual model name, not as endorsement; a bike can be removed by deleting its folder (the look falls back to generic).
- [Bar reach differs between bikes] Hands may float a few centimetres on some bikes; per-bike `bars` offsets in `asset.json` correct it.
- [Download size and frame rate] Each real bike model is decimated to ≤ 20k triangles and textures to 1024 px; effects scale with the graphics level.
- [Overlaps] `free_ride_world.gd` is also edited by `riding-hud-extras` and `performance-platforms-sharing`; apply this change after both.

## Deviations (recorded while applying)

- **mesh2motion was not driven interactively.** The app was cloned (commit 342da14, MIT code, CC0 assets) and
  `npm install` ran, but fitting a skeleton is drag work in a WebGL viewport with no scripted entry point (the engine
  is not exposed on `window`), and this machine has no Chromium or virtual display for a headless browser. Instead
  `tools/rig_rider.py` uses mesh2motion's own CC0 human skeleton template (`assets/source/mesh2motion_human_skeleton.glb`)
  in Blender: `rider_body.glb` is built on the template's joints, so fitting is turning the arms into the A-pose;
  finger bones are dropped (mitten hands). Blender's bone-heat automatic weights fail on a body made of separate
  overlapping parts, so weights are automatic by distance to the nearest two bones. The result is
  `assets/source/rider_rigged.glb`, the input the design expected from mesh2motion. `assets/source/` has a
  `.gdignore`, so none of it ships.
- **Clip lock by TimeSeek, not TimeScale.** The AnimationTree seeks the pedal clips to the crank phase every frame
  (`RiderRig.phase`), which advances at cadence / 60 turns a second; feet and pedals cannot drift apart.
  At 0 rpm the crank finishes its turn to level (at most 1 s) before the coast pose, so the legs never jump.
- **Shoes**: the shoe uppers are a `shoes` surface of the body (recoloured); `assets/rider/shoes.glb` is the dark
  sole and cleat, attached to both foot bones.
- **Jersey patterns** (plain, hoops, stripe) are a triplanar band texture tinted by the jersey colour; on a skinned
  mesh the bands slide a little as the torso bends.
- **Particles** are `CPUParticles3D` on every platform (same look on the web's compatibility renderer).
- **Finished workout**: the ride ends and the report opens at once, so no celebration is visible there; summits,
  new best laps and new best sprints celebrate.
- **Brand bikes**: none qualified (see `bike-shortlist.txt`); zero are bundled, the web download grows by about
  0.5 MB (rider, bike, items).
- **Hands** hold the bars through the clips authored on the generic bike; other bikes would be fitted by the
  saddle-crank scale only (no per-bike bar offset is applied yet, since no other bike is bundled).
