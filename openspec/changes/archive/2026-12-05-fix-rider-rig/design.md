# Design

## Evidence

Measured with Blender scripts: `rider.glb` is loaded next to `bike_generic.glb`, and the Crank is turned to the clip time as `RiderRig.update` turns it (pedal clips: phase = clip time; `coast`, `foot_down` and `arm_up`: level, phase 0). Note that the glTF importer starts NLA strips at frame 1, so clip frame f is scene frame f + 1.

| Issue | Before | After |
|---|---|---|
| `foot_down` right ankle off its pedal | 0.340 m | 0.000 m |
| `foot_down` body into the top tube | 3.6 cm (thigh/crotch) | 0.7 cm |
| `arm_up` worst stretch / upper-arm twist | 2.19× / 71° | 1.90× / 33° |
| Cheer while standing: right wrist off the bars | 0.111 m | 0.000 m |

`pedal`, `pedal_standing` and `coast` were not changed and still measure the same (feet ≤ 1 mm off the pedals, hands on the bars).

## Decisions

- **`foot_down` at turn 0, not 0.5.** `RiderRig` rounds the phase up to a whole turn before it switches to `foot_down`, so the clip must use the same crank. With the right pedal behind, the right foot rests on the rear pedal, the way you stop with one foot down.
- **Raising the pelvis takes the ground foot forward.** Raising the pelvis 3 cm clears the top tube. The ground ankle moves 12 cm forward, under the hip, so the left leg reaches as far as before (it lands about 5 cm short of the target, as it did before, with the sole on the ground).
- **A fist pump, not a clavicle shrug.** Turning the clavicle toward the raised hand (a damped track) made the stretch worse (2.63×). A sweep of hand targets showed that up and forward is what relieves the shoulder. With the existing elbow pole, `chest + (0.2, -0.45, 0.45)` gives 1.87× and a 3° twist when held.
- **Cheer filter = left arm.** The one-shot replaces filtered bones with arm_up's seated pose. Anything beyond the raised arm overwrites the live posture, and arm_up's spine is the same as `coast` anyway.

## Risks

- The raised hand now sits ahead of the head instead of straight above it, so the cheer reads as a fist pump.
