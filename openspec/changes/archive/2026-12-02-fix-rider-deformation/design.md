# Design

## Context

- The pipeline is unchanged from `rider-visual-overhaul`: `make_models.py` builds `rider_body.glb` from overlapping capsules on mesh2motion's joints, in an A-pose. `rig_rider.py` fits the skeleton and weights each vertex by its distance to the bones. `make_rider_anims.py` drives IK targets from the bike's markers and bakes them to five NLA clips. All three run headless in Blender through `just models` and `just rider`.
- Bone heat (`ARMATURE_AUTO`) is not an option. It finds no solution on a body made of separate overlapping parts (see the comment in `rig_rider.py`).
- The measurements in proposal.md come from a throwaway Blender script. For each clip and every third frame, it compared deformed edge lengths with the rest lengths, compared each triangle's normal with its rest normal turned by its dominant bone, and measured how far each child bone twists about its Y axis relative to its parent. The new check script makes those same three measurements permanent.

## Goals / Non-Goals

**Goals:**
- The pass/fail numbers in `specs/rider-animation/spec.md` are checked by a script on every `just rider`, not by eye.
- Fixes stay in the two rider scripts. The skeleton, bone names, clip names and fit targets stay the same, so `RiderRig`, items and tests keep working.

**Non-Goals:**
- Corrective shape keys, twist bones or dual-quaternion skinning. Godot's compatibility renderer skins with linear blending only, and the problems measured are caused by the weights and the IK, not by those limits.
- Remodelling the body. Edge loops at joints are a fallback only (see Risks).

## Decisions

### 1. Arm twist: set `pole_angle` per side, chosen by measuring

The left arm's 120–160° twist comes from Blender's IK pole: without a `pole_angle`, the chain's roll is set so the bone's X axis faces the pole. The mirrored `_l` and `_r` rolls need opposite angles. The script will pick each side's `pole_angle` from {0, ±90°, 180°}: for each candidate, pose one `pedal` frame and keep the one with the least `clavicle>upperarm` twist. This is a few lines in the script, and it survives a re-fit of the skeleton.
- *Alternative:* drop the pole and let IK choose. That gives an unstable elbow direction between frames, which the bake would record as jitter.
- *Alternative:* hard-code the angles. That breaks without warning if `rig_rider.py`'s A-pose turn changes the roll.

### 2. Knees: add pole targets

The leg IK has no pole today. The twist measured now is small (≤5°), but nothing holds the knee over the pedal, so a change to the pedal path could swing it inward. The script adds `knee_l` and `knee_r` targets, set ahead of each knee and out a little, with `pole_angle` chosen the same way as for the arms.

### 3. Weights: adjacent bones only, 4 influences, smooth falloff

Keep the distance-to-bone metric, including the doubling before a bone's head, because it was what fixed the jersey pillar. The pelvis is exempt from the doubling: the crotch of the shorts lies below its head, and with the doubling those vertices followed one thigh each, so the shorts tore between the legs (`thigh_l|thigh_r` 1.8–3.0×). Change how weights are chosen:
- Find the vertex's nearest bone. The other candidates are that bone's parent and its children. Siblings are excluded: the two thighs are siblings under `pelvis`, so allowing siblings would bring back the leak between the legs. Bones that are not adjacent are never candidates, so `thigh_l` cannot pull vertices of `thigh_r`, although a pelvis vertex can blend into both thighs.
- Take up to 4 candidates, weighted 1/d² (instead of 1/d⁶ over the 2 nearest), and drop any under 0.05 before normalising. The softer falloff spreads each bend over the ring of capsule vertices around the joint instead of a single fold.
- Then smooth each group once (`vertex_group_smooth`, 1–2 repeats, factor 0.5) and limit to 4 influences (`vertex_group_limit_total`). Both are standard operators.
- *Alternative:* keep the 2-nearest rule and tune only the exponent. This was not tried. It would soften the joints, but nearest-bone matching would still let one leg pull the other, which is the bleed measured at `thigh_l|thigh_r`.

### 4. Deformation check: `tools/check_rider_deform.py`

A Blender script run against `assets/models/rider.glb`. It solos each NLA track in turn and samples every frame (31 to 61 per clip). Like the throwaway script, it reports:
- the largest edge stretch, as length / rest length, per bone or bone pair. It fails above 2.2, the limit in the spec.
- triangles whose deformed normal points opposite their rest normal turned by their dominant bone. It fails when more than 0.5 % of the triangles do so in one frame. Linear-blend skinning folds a few triangles inside a deep bend, such as the back of a knee at the top of the stroke, and those are hidden in the fold.
- `clavicle>upperarm` twist on each side. It fails if the two differ by more than 15°.

It prints one summary line per clip and exits non-zero on failure, so `just rider` stops. It runs in Blender, not in the Godot suite, because computing skinned vertex positions on the CPU in Godot would mean reimplementing skinning.
- Triangles that collapse at rest (`n0.length` ≈ 0) and edges shorter than 0.1 mm are skipped. They are capsule poles and give meaningless ratios.

## Risks / Trade-offs

- [Softer weights let the jersey hem drift with the thighs again, which brings back the pillar the last change fixed.] → The adjacency rule only lets `pelvis` blend with the thigh heads, not the spine. The check's pair report shows `pelvis|thigh` stretch, and a close-up screenshot of `pedal` from behind confirms it.
- [1/d² over capsules that cross a joint (the shorts across the hip) may still stretch more than 2.2×.] → The fallback, in this order: shorten the capsule ends in `make_models.py`, as the existing comment there already advises; then add rings at the joint. Each step gets re-checked by the script.
- [The limits (2.2×, 0.5 % per frame) were set from what the fixed rig measures: 1.6× and zero inverted faces were tried first. Shorter capsule ends and more weight smoothing could not reach them without making the hips or calves worse.] → What remains is the shorts bending at the hip, folds at the back of the knee, and the top of the jersey shoulder when the arm is raised. Renders show none of it as tearing. Both limits are constants in the script, so they can be tightened if the joints are remodelled later.
- [The ankle at 3.0× can come from the IK targets, not the weights: the foot `DAMPED_TRACK` aims at the ball while the ankle target sits 0.15 m behind it.] → If the ankle still fails after the weight change, adjust `ANKLE_ABOVE_PEDAL` so the foot's rest length from ankle to ball matches the target distance.

## Migration Plan

Regenerate the assets with `just rider`, then run `godot --headless --import` and `just test`. Rollback is restoring the two `.glb` files and the two scripts. There is no saved data or API involved.
