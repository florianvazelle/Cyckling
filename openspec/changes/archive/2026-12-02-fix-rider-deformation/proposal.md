# Proposal

## Why

The rider's body deforms badly while riding. Measured on the current `assets/models/rider.glb`, in every clip:

- **The left upper arm is twisted 118–177° about its own axis**, against about 30° on the right. The arm IK in `tools/make_rider_anims.py` sets a pole target but no pole angle, and the mirrored bone rolls make only the left side spin. This tears the left shoulder: edges between `clavicle_l` and `upperarm_l` stretch to 3.8–4.3× their rest length, and 350–1000 triangles there turn inside out.
- **Hips and ankles pinch.** Edges stretch to 2.7× at `pelvis|thigh` and up to 3.0× at `calf|foot`, and about 280 triangles at the pelvis turn inside out over a `pedal` turn.
- **Weights are too hard and bleed across limbs.** `tools/rig_rider.py` gives each vertex at most its 2 nearest bones with a 1/d⁶ falloff (932 of 2504 vertices follow one bone only), so joints fold like hinges. Nearest-bone matching also lets one thigh pull vertices of the other (`thigh_l|thigh_r` edges stretch 2.4× in `foot_down`).

The last change (`rider-visual-overhaul`) flagged pinching as a risk but checked it only by eye. Nothing measures it, so it came back.

## What Changes

- Fix the arm IK so both arms bend without twisting the upper arm. Same rule for the knees: give the legs a pole so the knees stay over the pedals.
- Rebuild the skin weights: up to 4 influences, a soft falloff across each joint, and a vertex may only blend bones that are next to each other in the skeleton (a bone, its parent and its children), so a leg never pulls on the other leg.
- Add a scripted deformation check (`tools/check_rider_deform.py`) that loads `rider.glb`, plays every clip and fails if a triangle turns inside out, an edge stretches past a limit, or the left and right arms twist differently. Run it from `just rider`.
- Re-export `rider_rigged.glb` and `rider.glb`. Clip names, lengths, bone names and the targets the clips are fitted to (saddle, pedals, bars) do not change.

Out of scope: a new skeleton, new clips, a new body mesh (edge loops at joints only if the weights alone cannot pass the check), and any change to `RiderRig` or how the game blends the clips.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `rider-animation`: adds a requirement that the rider body deforms cleanly in every clip (no inverted faces, bounded stretch at joints, mirrored arms).

## Impact

- `tools/rig_rider.py`: new weight rule.
- `tools/make_rider_anims.py`: pole angles for the arms, pole targets for the legs.
- New `tools/check_rider_deform.py`, called from the `rider` recipe in `Justfile`.
- Regenerated: `assets/source/rider_rigged.glb`, `assets/models/rider.glb` (then `godot --headless --import`).
- Every place that shows the rider changes: the ride, the rival, and the My rider preview. Item attachment on `head`, `foot_l` and `foot_r` keeps working, because the bones stay the same.
