# Tasks

## 1. Deformation check

- [x] 1.1 Write `tools/check_rider_deform.py` (design §4). It takes the `.glb` path after `--`, solos each NLA track, samples every frame, prints one line per clip (worst stretch with its bone pair, inverted triangle count by bone, left and right `clavicle>upperarm` twist), and exits 1 on any failure. Verify by running it on the current `assets/models/rider.glb`: it must fail, with the numbers the proposal reports (left shoulder about 3.8–4.3×, left arm twist 118–177° against about 30° on the right, flips at `clavicle_l` and `pelvis`).
- [x] 1.2 Add the script as a third line of the `rider` recipe in `Justfile`, run on `assets/models/rider.glb`. Verify that `just rider` stops with a non-zero exit while the check fails.

## 2. IK poles

- [x] 2.1 In `tools/make_rider_anims.py`, pick each arm's `pole_angle` by measuring (design §1) and set it on the arm IK constraints. Verify with `just rider`: the check's twist line shows the left and right arms within 15° of each other in every clip, and `clavicle_l|upperarm_l` stretch drops to the right side's level.
- [x] 2.2 Add `knee_l` and `knee_r` pole targets to the leg IK, set ahead of each knee and out a little, keyed in `pose()`, with `pole_angle` chosen the same way (design §2). Verify with the check: `thigh>calf` twist stays at 5° or less, and a front-view render of one `pedal` frame shows both knees over the pedals.

## 3. Weights

- [x] 3.1 In `tools/rig_rider.py`, replace the 2-nearest, 1/d⁶ rule with the adjacent-bones rule (design §3): nearest bone plus its parent and children, up to 4 at 1/d², drop weights under 0.05, then smooth once and limit the total to 4. Keep the doubled distance before a bone's head. Verify that the script prints `unweighted vertices: 0`, and with `just rider` that the check passes in all five clips (at most 0.5 % of triangles inside out per frame, stretch ≤ 2.2×, twist within 15°).
- [x] 3.2 (Not needed: 3.1 passes at the revised limits. The capsule-end trials made the hips worse, see design Risks.) Only if 3.1 still fails at a joint: shorten the capsule end that crosses it in `tools/make_models.py`, then add rings at that joint if needed (design, Risks). Fix the ankle through `ANKLE_ABOVE_PEDAL` if `calf|foot` is the one failing. Re-run `just models` and `just rider` after each step. Verify that the check passes.

## 4. In game

- [x] 4.1 Run `godot --headless --import`, then `just test`. Verify that `tests/test_rider.gd` (bones, clips, items on `head` and feet) and `test_rider_sits_on_the_bike` pass, and that grepping the log for `FAIL|failure` finds nothing.
- [x] 4.2 (`pedal`, `arm_up` and My rider checked in the game; `pedal_standing` and `foot_down` in Blender renders of the same `rider.glb`, because the bench cannot force those clips.) Take close-up screenshots of the ride in `pedal`, `pedal_standing`, `foot_down` and `arm_up`, from the side and from behind, plus a My rider preview. Verify by looking at them: no pinching or tearing at the shoulders, hips, knees or ankles; no jersey pillar behind the shoulders; the elbows mirrored on the bars. Any scripted ride follows the demo-mode rule in `.claude/rules/godot-gotchas.md`.

## Workflow follow-up

- Archive the change after review, which syncs the `rider-animation` delta into the main spec.
