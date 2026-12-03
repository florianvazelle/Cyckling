"""Checks that the rider's body deforms cleanly in every clip of rider.glb; exits 1 if not.

For every frame of every clip: no edge stretches past MAX_STRETCH of its rest length (a bone pair names the joint),
at most MAX_INSIDE_OUT of the triangles face against their rest normal as turned by their dominant bone (inside out), and the left and right upper
arms twist about their own length within MAX_ARM_TWIST_GAP degrees of each other with both hands on the bars.

Run: blender --background --factory-startup --python tools/check_rider_deform.py -- assets/models/rider.glb
"""
import collections
import math
import sys

import bpy

path = sys.argv[sys.argv.index("--") + 1]
MAX_STRETCH = 2.2  # length / rest
MAX_INSIDE_OUT = 0.005  # share of triangles in one frame: a deep bend folds a few, hidden in the fold
MAX_ARM_TWIST_GAP = 15.0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = max((o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups), key=lambda o: len(o.data.vertices))
mesh = body.data
groups = {g.index: g.name for g in body.vertex_groups}
dominant = [groups[max(v.groups, key=lambda g: g.weight).group] if v.groups else "-" for v in mesh.vertices]
rest = [v.co.copy() for v in mesh.vertices]
edges = [(a, b, (rest[a] - rest[b]).length) for a, b in (e.vertices for e in mesh.edges)]
edges = [e for e in edges if e[2] > 1e-4]  # capsule poles give meaningless ratios
mesh.calc_loop_triangles()


def normal(points, tri):
    a, b, c = (points[i] for i in tri)
    return (b - a).cross(c - a)


tris = [(tuple(t.vertices), dominant[t.vertices[0]]) for t in mesh.loop_triangles]
tris = [(t, bone, normal(rest, t)) for t, bone in tris if normal(rest, t).length > 1e-9]


def twist(parent, child):
    """Degrees the child bone turns about its own Y axis relative to the parent, against the rest pose."""
    p, c = rig.pose.bones[parent], rig.pose.bones[child]
    posed = (p.matrix.inverted() @ c.matrix).to_quaternion()
    at_rest = (p.bone.matrix_local.inverted() @ c.bone.matrix_local).to_quaternion()
    return abs(math.degrees((at_rest.inverted() @ posed).to_swing_twist("Y")[1]))


rig.animation_data.action = None
tracks = list(rig.animation_data.nla_tracks)
failed = False
for track in tracks:
    for other in tracks:
        other.mute = other is not track
    stretch, flips, arm = collections.defaultdict(float), collections.Counter(), {"l": 0.0, "r": 0.0}
    gap = most_inside_out = 0
    for frame in range(int(track.strips[0].action.frame_range[1]) + 1):
        bpy.context.scene.frame_set(frame)
        evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
        points = [v.co.copy() for v in evaluated.to_mesh().vertices]
        evaluated.to_mesh_clear()
        for a, b, length in edges:
            joint = "|".join(sorted({dominant[a], dominant[b]}))
            stretch[joint] = max(stretch[joint], (points[a] - points[b]).length / length)
        turn = {b.name: (b.matrix @ b.bone.matrix_local.inverted()).to_3x3() for b in rig.pose.bones}
        inside_out = [bone for tri, bone, n in tris if normal(points, tri).dot(turn[bone] @ n) < 0]
        flips.update(inside_out)
        most_inside_out = max(most_inside_out, len(inside_out))
        frame_twist = {side: twist("clavicle_" + side, "upperarm_" + side) for side in arm}
        for side in arm:
            arm[side] = max(arm[side], frame_twist[side])
        gap = max(gap, abs(frame_twist["l"] - frame_twist["r"]))
    joint, worst = max(stretch.items(), key=lambda kv: kv[1])
    mirrored = gap <= MAX_ARM_TWIST_GAP or track.name == "arm_up"  # one hand leaves the bars there
    ok = worst <= MAX_STRETCH and most_inside_out <= MAX_INSIDE_OUT * len(tris) and mirrored
    failed |= not ok
    print(f"{'ok  ' if ok else 'FAIL'} {track.name}: stretch {worst:.2f}x at {joint}, "
          f"inside out at most {most_inside_out} of {len(tris)} in a frame {dict(flips.most_common(4))}, "
          f"arm twist l {arm['l']:.0f} r {arm['r']:.0f} (gap {gap:.0f})")
sys.exit(1 if failed else 0)
