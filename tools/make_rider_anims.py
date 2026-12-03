"""Keys the cycling clips on the rigged rider and exports assets/models/rider.glb.

Feet follow the pedals of the generic bike, the pelvis sits on its Saddle marker and the hands hold the hoods either
side of its Bars marker, through IK constraints baked to keys. The back is posed bone by bone (each spine bone aims
at a set angle from vertical), so it keeps one clean line from the saddle to the shoulders, the neck extends and the
eyes look up the road. Clips: pedal (one crank turn, 1 s), pedal_standing, coast (cranks level),
foot_down (left foot on the ground), arm_up (2 s, used on the upper body only).
At clip time t the crank angle is t turns: the rider's left (+X) pedal is forward at t = 0, like the bike's Crank node.

Run: blender --background --factory-startup --python tools/make_rider_anims.py -- assets/source/rider_rigged.glb assets/models/bike_generic.glb assets/models/rider.glb
"""
import math
import sys

import bpy
from mathutils import Vector

rigged_path, bike_path, out_path = sys.argv[sys.argv.index("--") + 1:][:3]
FPS = 30
CRANK_RADIUS = 0.17
PEDAL_X = 0.13
ANKLE_ABOVE_PEDAL = Vector((0, 0.14, 0.11))  # ankle behind and above the pedal spindle, ball of the foot on it
HOOD = Vector((0.204, -0.085, 0.005))  # rider's left hood from the Bars marker, where the palm rests
WRIST_FROM_HOOD = Vector((0, 0.065, 0.03))  # wrist straight in line with the forearm, behind and above the hood
BACK = ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=bike_path)
bike = {o.name: o.matrix_world.translation.copy() for o in bpy.data.objects}
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
SADDLE, BARS, BB = bike["Saddle"], bike["Bars"], bike["Crank"]
bpy.ops.import_scene.gltf(filepath=rigged_path)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
pb = rig.pose.bones


def empty(name):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    return obj


def constrain(bone, kind, target, **settings):
    c = pb[bone].constraints.new(kind)
    c.target = target
    for key, value in settings.items():
        setattr(c, key, value)
    return c


T = {name: empty(name) for name in ("pelvis", "ankle_l", "ankle_r", "ball_l", "ball_r", "wrist_l", "wrist_r",
                                     "elbow_l", "elbow_r", "knee_l", "knee_r") + tuple(b + "_aim" for b in BACK)}
constrain("pelvis", "COPY_LOCATION", T["pelvis"])
for bone in BACK:
    constrain(bone, "DAMPED_TRACK", T[bone + "_aim"])
for side in ("l", "r"):
    constrain("calf_" + side, "IK", T["ankle_" + side], chain_count=2, pole_target=T["knee_" + side])
    constrain("foot_" + side, "DAMPED_TRACK", T["ball_" + side])
    constrain("lowerarm_" + side, "IK", T["wrist_" + side], chain_count=2, pole_target=T["elbow_" + side])


def pedal(side_sign, turns):
    """Pedal spindle of the +X (side_sign 1) or -X crank after `turns` crank turns."""
    a = math.tau * turns
    return BB + Vector((side_sign * PEDAL_X, -side_sign * CRANK_RADIUS * math.cos(a), -side_sign * CRANK_RADIUS * math.sin(a)))


# Forward lean of each BACK bone from vertical, in degrees. Seated on the hoods: the pelvis rolled forward, the back
# flattening a little toward the shoulders, the neck tipped back up from it and the head near level, eyes ahead.
SEATED = (36, 39, 44, 49, 22, 10)
STANDING = (38, 40, 44, 50, 24, 14)  # out of the saddle the hips ride over the cranks and the back is more upright
STOPPED = (24, 24, 26, 30, 14, 6)  # foot down, sat back on the saddle nose


def seated(turns, sway):
    """Targets for a seated rider, crank at `turns`, swaying `sway` metres toward the pushing leg."""
    s = math.cos(math.tau * turns) * sway
    return {"pelvis": SADDLE + Vector((s * 0.3, 0.03, 0.085)), "back": SEATED, "sway": s}


def standing(turns, sway):
    a = math.tau * turns
    s = math.cos(a) * sway
    return {"pelvis": SADDLE + Vector((s * 0.6, -0.17, 0.1 + 0.015 * math.cos(2 * a))), "back": STANDING, "sway": s}


def pose(body, turns, foot_down=False, arm_up=0.0):
    """Places every target for one frame."""
    T["pelvis"].location = body["pelvis"]
    for i, (bone, lean) in enumerate(zip(BACK, body["back"])):
        lean = math.radians(lean)
        side = body.get("sway", 0.0) * i * 0.5  # the shoulders rock a little more than the hips
        # Far off, so the aim is a direction whatever the bone's head does
        T[bone + "_aim"].location = body["pelvis"] + Vector((side, -math.sin(lean), math.cos(lean))) * 100
    for side, sign in (("l", 1), ("r", -1)):
        spindle = pedal(sign, turns)
        if foot_down and side == "l":
            spindle = Vector((0.24, SADDLE.y - 0.22, 0.0))
            T["ankle_l"].location = spindle + Vector((0, 0.15, 0.09))
            T["ball_l"].location = spindle + Vector((0, -0.02, 0.0))
        else:
            T["ankle_" + side].location = spindle + ANKLE_ABOVE_PEDAL
            T["ball_" + side].location = spindle + Vector((0, -0.04, 0.0))
        # Knee pole ahead of the leg and a little out, so the knee stays over the pedal
        T["knee_" + side].location = (body["pelvis"] + T["ankle_" + side].location) / 2 + Vector((sign * 0.05, -0.5, 0.15))
        wrist = BARS + Vector((sign * HOOD.x, HOOD.y, HOOD.z)) + WRIST_FROM_HOOD
        if side == "l" and arm_up > 0.0:
            # Up, forward and out beside the head, a fist pump: higher overhead the upper arm twists past 100 degrees and drags the back
            wrist = wrist.lerp(BARS + Vector((0.45, -0.1, 0.6)), arm_up)
        T["wrist_" + side].location = wrist
        elbow = Vector((sign * 0.12, 0.45, -0.45))  # elbows soft, back and a little out
        if side == "l":
            elbow = elbow.lerp(Vector((0.4, -0.4, 0.25)), arm_up)  # the least twist found by a search
        T["elbow_" + side].location = wrist + elbow
    for obj in T.values():
        obj.keyframe_insert("location")


def twist(parent, child):
    """Degrees the child bone turns about its own Y axis relative to the parent, against the rest pose."""
    p, c = pb[parent], pb[child]
    posed = (p.matrix.inverted() @ c.matrix).to_quaternion()
    at_rest = (p.bone.matrix_local.inverted() @ c.bone.matrix_local).to_quaternion()
    return abs(math.degrees((at_rest.inverted() @ posed).to_swing_twist("Y")[1]))


def fit_pole(chain_end, parent, child):
    """Sets the pole angle of chain_end's IK to the one that twists child least against parent, seated with the
    cranks level. The _l and _r bone rolls are mirrored, so one fixed angle spins one side's limb about its length."""
    ik = pb[chain_end].constraints["IK"]
    pose(seated(0.0, 0.0), 0.0)
    best = None
    for degrees in range(-180, 180, 5):
        ik.pole_angle = math.radians(degrees)
        bpy.context.view_layer.update()
        if best is None or twist(parent, child) < best[0]:
            best = (twist(parent, child), ik.pole_angle)
    ik.pole_angle = best[1]
    print(f"{chain_end} pole angle {math.degrees(best[1]):.0f}, twist {best[0]:.0f}")


for side in ("l", "r"):
    fit_pole("lowerarm_" + side, "clavicle_" + side, "upperarm_" + side)
    fit_pole("calf_" + side, "pelvis", "thigh_" + side)


def bake(name, frames, at):
    """Keys the targets with at(frame) for each frame, then bakes the bones to an action called `name`."""
    for obj in T.values():
        obj.animation_data_clear()
    for f in range(frames + 1):
        bpy.context.scene.frame_set(f)
        at(f)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.select_all(action="SELECT")
    bpy.ops.nla.bake(frame_start=0, frame_end=frames, only_selected=True, visual_keying=True, clear_constraints=False,
                     use_current_action=False, bake_types={"POSE"})
    bpy.ops.object.mode_set(mode="OBJECT")
    action = rig.animation_data.action
    action.name = name
    action.use_fake_user = True
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, action)
    rig.animation_data.action = None
    print("baked", name)


bake("pedal", FPS, lambda f: pose(seated(f / FPS, 0.012), f / FPS))
bake("pedal_standing", FPS, lambda f: pose(standing(f / FPS, 0.05), f / FPS))
bake("coast", FPS, lambda f: pose(seated(0.0, 0.0), 0.0))
bake("foot_down", FPS, lambda f: pose({"pelvis": SADDLE + Vector((0.03, -0.2, 0.0)), "back": STOPPED}, 0.0,
                                      foot_down=True))  # cranks level as RiderRig stops them
raise_at = lambda f: min(1.0, f / 9.0, max(0.0, (2 * FPS - f) / 12.0))  # up in 0.3 s, held, down in the last 0.4 s
bake("arm_up", 2 * FPS, lambda f: pose(seated(0.0, 0.0), 0.0, arm_up=raise_at(f)))

for bone in pb:
    while bone.constraints:
        bone.constraints.remove(bone.constraints[0])
for obj in T.values():
    bpy.data.objects.remove(obj)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", use_selection=True, export_animation_mode="NLA_TRACKS",
                          export_force_sampling=True, export_optimize_animation_size=True,
                          export_vertex_color="ACTIVE", export_image_format="NONE")  # keep the baked AO
print("exported", out_path)
