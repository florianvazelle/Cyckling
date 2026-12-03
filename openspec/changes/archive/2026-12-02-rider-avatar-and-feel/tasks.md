# Tasks

## 1. Split the rider and the bike

- [x] 1.1 `tools/make_models.py`: export `bike_generic.glb` with separate `WheelFront`, `WheelRear`, `Crank` nodes and `Saddle`, `Bars`, `Crank`, wheel-centre markers; export `rider_body.glb` (body, jersey, shorts, shoes, skin as named surfaces, A-pose, no helmet).
- [x] 1.2 Keep `cyclist.glb` until the new rider replaces it in the world, then delete it and its import file.

## 2. Rig with mesh2motion and author cycling clips

- [x] 2.1 Run mesh2motion locally (clone, `npm install`, `npm run dev`), load `rider_body.glb`, fit the human skeleton, export the skinned model; commit as `assets/source/rider_rigged.glb` with its licence note. (Done with the mesh2motion CC0 skeleton template in Blender: see design.md Deviations.)
- [x] 2.2 `tools/make_rider_anims.py` (Blender headless): import the rigged rider and the generic bike's markers, key `pedal`, `pedal_standing`, `coast`, `foot_down`, `arm_up`; export `assets/models/rider.glb`.
- [x] 2.3 Check in Godot that the imported skeleton has `head`, both foot bones and the upper-body bones the `arm_up` filter needs.

## 3. Rider and bike in the world

- [x] 3.1 `scripts/bike_catalog.gd`: list bikes from `assets/bikes/*/asset.json` plus the generic bike, load one as a node with markers, refuse incomplete records.
- [x] 3.2 `scenes/rider_rig.gd`: rider + bike assembly, placed and scaled from the markers; `AnimationTree` with cadence time scale, standing blend, coast/foot-down, `arm_up` one-shot; crank and wheel rotation from cadence and speed.
- [x] 3.3 `scenes/free_ride_world.gd`: use `rider_rig` instead of `cyclist.glb`; feed cadence (or the speed estimate), power vs FTP, grade, pause state and success moments; keep first person hiding and the night headlight.

## 4. Game feel

- [x] 4.1 `scenes/ride_feel.gd`: FOV kick, effort shake, wind streaks, confetti with a 10 s cooldown; Low graphics uses a quarter of the particles.
- [x] 4.2 HUD pops for new lap, best lap and interval start, and the 3-2-1 target pulse, in `ride_screen.gd`.
- [x] 4.3 "Reduce motion" switch on the profile screen, saved in the profile, read by every effect.

## 5. Bikes of real brands

- [x] 5.1 Search Sketchfab and similar sites for CC0 / CC-BY models of current road, aero, gravel and TT bikes from real brands; keep a shortlist with links and licences in this change's notes.
- [x] 5.2 For up to 4 picks: download, decimate to ≤ 20k triangles, 1024 px textures, split wheels if merged, add markers, write `asset.json`. (None qualified: see bike-shortlist.txt; zero brand bikes bundled.)
- [x] 5.3 `tests/test_bikes.gd`: every record complete, licence is CC0-1.0 or CC-BY-4.0, markers present, wheels separate.
- [x] 5.4 Credits screen from the records plus mesh2motion, reachable from Home.

## 6. Rider customisation

- [x] 6.1 `data/rider_items.json` and item GLBs in `assets/rider/`: 3 helmets, cap, beanie, 2 glasses, shoes; colour and pattern lists.
- [x] 6.2 `scripts/rider_look.gd`: load/save `user://look.json`, per-field fallback, apply a look to a `rider_rig`. Per profile (change `multiple-profiles`): give it an overridable path var and re-point it in `RiderProfile.use_profile` beside the others; `look.json` is already in `RiderProfile.PROFILE_FILES`.
- [x] 6.3 `scenes/my_rider.gd`/`.tscn`: turntable preview in a `SubViewport`, chips per choice, bike list, save on leave; "My rider" on Home.

## 7. Text, tests and checks

- [x] 7.1 French rows for all new text; update `tests/test_language.gd` word lists.
- [x] 7.2 Tests: cadence → clip time scale and crank phase, wheel turns per second at 36 km/h, standing rule with its 2 s hysteresis, confetti cooldown, Reduce motion disables FOV/shake/confetti, look fallback for a removed bike, item attachments follow head and feet.
- [x] 7.3 Driven check: screenshots of the rider pedalling, standing, foot down and celebrating on each bike, and of My rider in English and French at 800×480; measure frame time with and without effects.
