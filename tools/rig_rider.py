"""Rigs rider_body.glb with mesh2motion's human skeleton (CC0) and automatic distance-based weights.

Stands in for fitting the skeleton in the mesh2motion web app, which has no scripted entry point: the body is built
on the template's joints (tools/make_models.py), so fitting only turns the arms down into the body's A-pose.
Finger bones are dropped (the hands are mittens).

Run: blender --background --factory-startup --python tools/rig_rider.py -- assets/source/rider_body.glb assets/source/rider_rigged.glb
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector

body_path, out_path = sys.argv[sys.argv.index("--") + 1:][:2]
SKELETON = "assets/source/mesh2motion_human_skeleton.glb"
A_POSE = math.radians(45)
FINGERS = ("thumb", "index", "middle", "ring", "pinky")
EXPONENT = 2  # weight 1/d^EXPONENT: low enough that a joint blends over the rings around it

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SKELETON)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for o in list(bpy.data.objects):
    if o is not rig:
        bpy.data.objects.remove(o)
rig.name = "Rider"
# Merged: the export splits vertices at UV and baked-AO seams, and split halves would smooth to different weights
bpy.ops.import_scene.gltf(filepath=body_path, merge_vertices=True)
body = next(o for o in bpy.data.objects if o.type == "MESH")

bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
bones = rig.data.edit_bones
for b in [b for b in bones if b.name.startswith(FINGERS)]:
    bones.remove(b)
for side, sign in (("l", 1), ("r", -1)):  # arms from the T-pose down to the body's A-pose, around the shoulder
    pivot = bones["upperarm_" + side].head.copy()
    turn = Matrix.Translation(pivot) @ Matrix.Rotation(sign * A_POSE, 4, "Y") @ Matrix.Translation(-pivot)
    for name in ("upperarm_", "lowerarm_", "hand_"):
        b = bones[name + side]
        b.head, b.tail = turn @ b.head, turn @ b.tail
bpy.ops.object.mode_set(mode="OBJECT")

# Blender's bone heat finds no solution on a body made of separate overlapping parts, so the weights come from the
# distance to each bone instead: each vertex follows its nearest bone, blended with that bone's parent and children
# (never a bone across the body, so one thigh cannot pull the other), then smoothed so joints bend over a few rings.
DEFORM = [b for b in rig.data.bones if b.name != "root" and not b.name.endswith("leaf") and "_leaf_" not in b.name]


def distance(p, bone):
    """Distance to the bone, doubled for points before its head: a hip vertex lies above the thigh's head, closer to
    it than to the pelvis bone down the middle, but must follow the pelvis (likewise the shoulder and upper arm).
    Not for the pelvis itself: the crotch lies below its head and must blend with it, or the shorts tear between
    the thighs. Likewise doubled for an upper arm at points nearer the middle than the shoulder joint: in the A-pose
    the arm hangs beside the chest, and chest skin that followed it tore across the back when the arm was raised."""
    a, b = rig.matrix_world @ bone.head_local, rig.matrix_world @ bone.tail_local
    along = (p - a).dot(b - a) / max((b - a).length_squared, 1e-9)
    t = max(0.0, min(1.0, along))
    medial = bone.name.startswith("upperarm") and abs(p.x) < abs(a.x)
    return (a + (b - a) * t - p).length * (2.0 if along < 0 and bone.name != "pelvis" or medial else 1.0)


for bone in DEFORM:
    body.vertex_groups.new(name=bone.name)
for v in body.data.vertices:
    p = body.matrix_world @ v.co
    nearest = min(DEFORM, key=lambda bone: distance(p, bone))
    near = [bone for bone in DEFORM if bone in (nearest, nearest.parent) or bone.parent == nearest]
    weights = {bone.name: 1.0 / max(distance(p, bone), 1e-4) ** EXPONENT for bone in near}
    weights = {name: w for name, w in weights.items() if w / sum(weights.values()) >= 0.05}
    for name, w in weights.items():
        body.vertex_groups[name].add([v.index], w / sum(weights.values()), "REPLACE")
body.parent = rig
body.modifiers.new("Armature", "ARMATURE").object = rig
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.5, repeat=1)
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
bpy.ops.object.mode_set(mode="OBJECT")
unweighted = [v.index for v in body.data.vertices if not v.groups or sum(g.weight for g in v.groups) < 1e-4]
print("unweighted vertices:", len(unweighted))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", use_selection=True, export_animations=False,
                          export_vertex_color="ACTIVE", export_image_format="NONE")  # keep the baked AO
print("exported", out_path)
