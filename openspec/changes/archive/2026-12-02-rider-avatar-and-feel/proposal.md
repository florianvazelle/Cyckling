# Proposal

## Why

The rider in the 3D world is a single static mesh (`assets/models/cyclist.glb`, built by `tools/make_models.py`): legs are frozen in one pose, wheels and cranks don't turn, and nothing reacts to effort, cadence or success. The world feels like a moving diorama rather than a ride. Riders also can't make the cyclist their own, and the bike is a generic frame while riders care about bikes they know. Animating the rider, adding game-feel feedback, offering recognisable bikes and letting the rider dress their cyclist makes every session more alive and personal, with no accounts or online features.

## What Changes

- **Animated rider (mesh2motion):** the cyclist body is split from the bike, rigged and skinned with mesh2motion's human skeleton, and exported as `rider.glb`. A pedalling cycle authored on that skeleton plays at the rider's cadence; legs stop when coasting, the rider rises out of the saddle on hard efforts or steep grades, the body sways a little with effort, and a foot goes down when the ride is paused. A short arms-up celebration plays on success moments.
- **Moving bike:** wheels turn with speed and the crank turns with cadence.
- **Game feel ("juice"):** a small field-of-view kick with speed, wind streaks at high speed, a subtle camera shake on sprints, HUD numbers that pop when a lap, personal best or interval changes, an interval countdown pulse, and confetti on summits, personal bests and finished workouts. A "Reduce motion" switch turns shake, field-of-view changes and confetti off.
- **Bikes of real brands:** a bike catalogue of downloadable-licence 3D bikes (CC0 or CC-BY only), each with its brand, model, author, source and licence on file, normalised to a common scale with saddle, handlebar and crank markers so the rider fits every bike. A credits screen lists every author as CC-BY requires. The generic bike stays as the default.
- **Rider customisation:** a "My rider" screen with a turning 3D preview to choose helmet, cap or beanie, glasses, jersey colour and pattern, shorts colour, shoes, skin tone, and bike with its colour (for the generic bike). The look is saved on the device and used in every ride.

## Capabilities

### New Capabilities
- `rider-animation`: the rigged rider and bike moving with cadence, speed, effort, pauses and success moments.
- `game-feel`: visual feedback effects in the ride and the "Reduce motion" setting.
- `bike-catalog`: the bundled bikes, their licence records, fitting to the rider and the credits screen.
- `rider-customisation`: choosing, previewing and saving the rider's look and bike.

### Modified Capabilities
- None. `free-ride`'s "Stylized world and route display" requirement is unchanged; the new behaviour lives in the new capabilities.

## Impact

- `tools/make_models.py`: export the bike (with separate wheel and crank nodes) and an unposed rider body for rigging; author the pedal, out-of-saddle, foot-down and celebrate clips on the mesh2motion skeleton in a new `tools/make_rider_anims.py` (Blender).
- New assets: `assets/models/rider.glb`, `assets/models/bike_generic.glb`, `assets/rider/` (helmets, caps, glasses, shoes), `assets/bikes/<id>/` (bike.glb + `asset.json`).
- `scenes/free_ride_world.gd`: rider + bike assembly, `AnimationTree` driven by cadence, power and pause state, wheel/crank spin, juice effects.
- New `scripts/rider_look.gd` (saved look), `scripts/bike_catalog.gd`, `scenes/my_rider.gd`/`.tscn`, `scenes/credits.gd`/`.tscn`; Home gets "My rider".
- `scenes/ride_screen.gd` and HUD helpers for number pops and countdown pulse.
- `assets/i18n/strings.csv`, tests in `tests/`.
- Asset sizes grow; the web build's download size must stay reasonable (budget in design).
