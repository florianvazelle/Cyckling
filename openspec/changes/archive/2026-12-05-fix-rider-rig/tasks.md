# Tasks

## 1. Clips

- [x] 1.1 `tools/make_rider_anims.py`: bake `foot_down` at crank turn 0, pelvis at saddle height, ground foot under the hip
- [x] 1.2 `tools/make_rider_anims.py`: `arm_up` hand target up and forward
- [x] 1.3 `just rider` passes with the existing limits, then `godot --headless --import`

## 2. Game

- [x] 2.1 `scenes/rider_rig.gd`: the cheer one-shot filters the left arm only (`CHEER_BONES`), and `tests/test_rider.gd` follows
- [x] 2.2 `just test`: no FAIL or failure

## 3. Verify

- [x] 3.1 Before/after Blender renders of every clip (side, front, three-quarter, top) and the measured numbers in design.md
- [x] 3.2 In-game close view with the `world-screenshots` skill
