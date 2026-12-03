# Proposal

## Why

The user reported "rider rig issues" with no list. Every clip of `assets/models/rider.glb` was rendered on the generic bike (side, front, three-quarter, top, at 3–4 frames each, crank turned as `RiderRig` turns it) and measured against the bike's markers. `just rider` passed, but three things were wrong:

1. **`foot_down`: the right foot is 34 cm off its pedal.** The clip is posed at half a crank turn (right pedal forward), but `RiderRig` stops the cranks level at a whole turn (right pedal back) before it plays `foot_down`. In the side render the right shoe floats ahead of the bottom bracket while the right pedal sits behind it. The same clip also pushed the crotch 3 cm into the top tube.
2. **`arm_up`: the raised shoulder pinches.** The hand goes straight overhead, so the shoulder skin stretches to 2.19× (the limit is 2.2×) at `clavicle_l|spine_03` and the upper arm twists 71° about its length. The front render shows a sharp fold in the sleeve at the armpit.
3. **Cheering out of the saddle lifts the right hand off the bars.** The `arm_up` one-shot overrides the spine, neck, head and both arms with the seated pose. On a summit the rider is often standing, so the torso snaps to seated and the right hand ends 11 cm off the bars.

Checked and fine: feet follow the pedals within 1 mm in `pedal` and `pedal_standing`, hands hold the bars in every clip, knees track over the pedals without crossing the top tube, `pedal` and `coast` match at the level crank (no pop), and the seat sinks at most 2 cm into the saddle.

## What Changes

- `foot_down` is posed with the cranks level the way the game stops them, the pelvis 3 cm higher, and the ground foot 12 cm further forward (under the hip, so the leg still reaches the ground).
- `arm_up` raises the hand up and forward (a fist pump) instead of straight up. The worst stretch drops from 2.19× to 1.90×, and the upper arm twists 33° at most, down from 71°.
- The cheer one-shot only moves the raised arm (left clavicle, upper arm, forearm, hand). The torso, head, right arm and legs keep the current posture.
- `rider.glb` is re-exported. Clip names, lengths and bones don't change. The deformation limits don't change.

Out of scope: skin weights, the body mesh, new clips, camera code.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `rider-animation`: the paused pose keeps the raised foot on its pedal, and the success pose leaves the posture and the other hand alone.

## Impact

- `tools/make_rider_anims.py`: `foot_down` crank phase, pelvis and ground foot, and the `arm_up` hand target.
- `scenes/rider_rig.gd`: `UPPER_BODY` becomes `CHEER_BONES` (left arm only). `tests/test_rider.gd` follows the rename.
- Regenerated `assets/models/rider.glb`. `rider_rigged.glb` comes out byte-identical.
