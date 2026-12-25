"""Builds the world models and exports them as .glb, and the rider and bike.

Run after tools/make_textures.py (it paints the impostor cells into its atlas):
blender --background --factory-startup --python tools/make_models.py -- assets/models
Then rig and animate the rider: tools/rig_rider.py, then tools/make_rider_anims.py (see their docstrings).

World models are smooth, textured from the shared atlas (assets/textures/atlas.png) and have baked ambient
occlusion in their vertex colours. Each part names an atlas cell instead of a material; the parts end up on two
material slots, "solid" and "foliage", which the game swaps for its shared materials. Trees, bushes and buildings
also export a simple "<name>_far" mesh for distant chunks. The bike, rider and rider items keep one named colour
material per surface (the game tints jersey, shorts, shoes, skin and frame by name); they are smooth with baked AO
too, and their UVs map into the cell of tools/make_textures.py's RIDER_CELLS that the material names. The game puts
rider_detail.png on them, so the .glb files carry no images.
"""
import math
import os
import sys

import random

import bmesh
import bpy
from mathutils import Matrix, Vector, geometry

args = sys.argv[sys.argv.index("--") + 1:]
out_dir = args[0]
## --only a,b builds and exports just those models (and their _far); --thumbs <dir> renders a thumbnail of each.
only = set(args[args.index("--only") + 1].split(",")) if "--only" in args else set()
thumbs = args[args.index("--thumbs") + 1] if "--thumbs" in args else None
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_textures import ATLAS, CELLS, GRID, IMPOSTORS, PAD, RIDER_CELLS, RIDER_SIZE, cell_uv  # noqa: E402

ATLAS_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "atlas.png")
## Which impostor cell each model's far cards show.
IMPOSTOR_OF = ["tree_round", "tree_pine", "tree_birch", "bush", "plane_tree", "poplar", "bush_flowering"]
## Cells drawn with alpha-tested cards and wind sway.
FOLIAGE = {"broadleaf", "pine", "birch_leaves", "leaves_dark", "vine_leaves", "flowers", "grass_blades"}
## Metres of the world one cell's painted area covers; bigger faces are cut into panels this size, so the seamless
## cell repeats through geometry and UVs never tile across a cell.
PANEL = {1: 1.2, 2: 2.4}
SHARP = math.radians(50)  # edges sharper than this stay crisp under smooth shading


def material(name, color, cell="plain", uv="wrap"):
    """A rider or bike colour material. Its parts map into `cell` of the rider detail texture: "wrap" goes round the
    material's vertical axis (hoops ring the body), "box" projects each face along its main axis."""
    assert cell in RIDER_CELLS, cell
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat["cell"], mat["uv"] = cell, uv
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def finish(obj, mat):
    """A world part passes an atlas cell name: its UVs and slot are set on export. Rider and bike parts pass a material."""
    if isinstance(mat, str):
        assert mat in CELLS, mat
        obj["cell"] = mat
        obj.data.materials.append(slot("foliage" if mat in FOLIAGE else "solid"))
        return obj
    obj.data.materials.append(mat)
    uv_layer(obj)  # every part, so joins keep one UV layer
    return obj


def slot(name):
    """The solid or foliage material: the atlas times the baked colour, alpha-clipped for foliage. Only impostor
    renders use its nodes; the game swaps it for its own shared material of the same name."""
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.9
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.abspath(ATLAS_PATH), check_existing=True)
    tex.interpolation = "Closest"
    shade = nodes.new("ShaderNodeVertexColor")
    shade.layer_name = "Col"
    mul = nodes.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    links.new(tex.outputs["Color"], mul.inputs["A"])
    links.new(shade.outputs["Color"], mul.inputs["B"])
    links.new(mul.outputs["Result"], bsdf.inputs["Base Color"])
    if name == "foliage":
        links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    return mat


def atlas_uv(obj):
    """Cuts the part into panels no bigger than its cell covers, then maps each face into the cell, projected
    along the face's main axis. Cards (obj["card"]) map whole instead: their UVs are already 0..1 over the card.
    Parts marked obj["whole"] (windows, doors, signs) stretch the whole cell over each face."""
    cell = obj["cell"]
    uv_layer(obj)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    uv = bm.loops.layers.uv.verify()
    if obj.get("card"):
        for face in bm.faces:
            for loop in face.loops:
                s, t = loop[uv].uv
                loop[uv].uv = cell_uv(cell, min(max(s, 0.0), 1.0), min(max(t, 0.0), 1.0))
        bm.to_mesh(obj.data)
        bm.free()
        return
    whole = bool(obj.get("whole"))
    size = PANEL[CELLS[cell][2]]
    lo = [min(v.co[k] for v in bm.verts) for k in range(3)]
    hi = [max(v.co[k] for v in bm.verts) for k in range(3)]
    for k in range(0 if whole else 3):
        cut = math.floor(lo[k] / size) * size + size
        while cut < hi[k] - 0.01:
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            normal = [0.0, 0.0, 0.0]
            normal[k] = 1.0
            co = [0.0, 0.0, 0.0]
            co[k] = cut
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=normal)
            cut += size
    for face in bm.faces:
        n = face.normal
        axis = max(range(3), key=lambda k: abs(n[k]))
        a, b = [(1, 2), (0, 2), (0, 1)][axis]  # side faces read up the wall, top faces along X and Y
        if whole:
            oa, ob = min(v.co[a] for v in face.verts), min(v.co[b] for v in face.verts)
            sa = max(max(v.co[a] for v in face.verts) - oa, 1e-6)
            sb = max(max(v.co[b] for v in face.verts) - ob, 1e-6)
        else:
            centre = face.calc_center_median()
            oa, ob = math.floor(centre[a] / size) * size, math.floor(centre[b] / size) * size
            sa = sb = size
        for loop in face.loops:
            s = (loop.vert.co[a] - oa) / sa
            t = (loop.vert.co[b] - ob) / sb
            loop[uv].uv = cell_uv(cell, min(max(s, 0.0), 1.0), min(max(t, 0.0), 1.0))
    bm.to_mesh(obj.data)
    bm.free()


def sky(color):
    """The world light for bakes and renders: Blender 5 worlds always use nodes, so set the Background node."""
    scene = bpy.context.scene
    if scene.world is None:
        scene.world = bpy.data.worlds.new("world")
    scene.world.use_nodes = True
    background = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    background.inputs["Color"].default_value = (*color, 1.0)
    background.inputs["Strength"].default_value = 1.0


def uv_layer(obj):
    """Every part's UVs in a layer named like the primitives', so joining parts keeps them all."""
    if not obj.data.uv_layers:
        obj.data.uv_layers.new(name="UVMap")
    obj.data.uv_layers.active.name = "UVMap"


def smooth(obj):
    """Smooth shading with edges sharper than SHARP kept crisp, and face-area weighted normals so flat faces stay flat."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for edge in bm.edges:
        edge.smooth = not (edge.is_manifold and edge.calc_face_angle(0.0) > SHARP)
    for face in bm.faces:
        face.smooth = True
    bm.to_mesh(obj.data)
    bm.free()
    mod = obj.modifiers.new("weighted", "WEIGHTED_NORMAL")
    mod.keep_sharp = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)


def bake_ao(obj, wind, ao=True):
    """Ambient occlusion into the colour attribute's RGB (white without ao); its alpha is the wind weight: 0 on
    solid parts, rising with height on foliage so crowns sway and trunks stay still."""
    attr = obj.data.color_attributes.get("Col") or obj.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    obj.data.color_attributes.active_color = attr
    if not ao:
        for c in attr.data:
            c.color = (1.0, 1.0, 1.0, 0.0)
        return
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 64
    scene.cycles.device = "CPU"
    sky((1, 1, 1))
    scene.render.bake.target = "VERTEX_COLORS"
    scene.render.bake.use_clear = True
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    scene.world.light_settings.distance = 1.5  # occlusion from nearby geometry only: creases, not the whole crown
    bpy.ops.object.bake(type="AO")
    top = max(v.co.z for v in obj.data.vertices) or 1.0
    foliage = [obj.data.materials[p.material_index].name == "foliage" for p in obj.data.polygons]
    leaves = [obj.data.vertices[v].co for p in obj.data.polygons if foliage[p.index] for v in p.vertices]
    if leaves:  # baked AO on thin crossing cards comes out black: shade the crown by depth instead
        reach = max(Vector((v.x, v.y)).length for v in leaves) or 1.0
        low, high = min(v.z for v in leaves), max(v.z for v in leaves)
    for poly in obj.data.polygons:
        for li in poly.loop_indices:
            co = obj.data.vertices[obj.data.loops[li].vertex_index].co
            c = list(attr.data[li].color)
            if foliage[poly.index]:
                depth = 0.45 + 0.35 * Vector((co.x, co.y)).length / reach + 0.25 * (co.z - low) / max(high - low, 0.01)
                c[:3] = [min(depth, 1.0)] * 3
                c[3] = min(max(co.z / top, 0.0), 1.0) * wind
            else:
                c[:3] = [0.45 + 0.55 * c[0]] * 3  # soft: a crease shades its panel, so full-strength AO blotches walls
                c[3] = 0.0
            attr.data[li].color = c


def rider_uv(obj):
    """Maps each face into its material's cell of the rider detail texture (see material())."""
    uv_layer(obj)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    uv = bm.loops.layers.uv.verify()
    by_mat = {}
    for face in bm.faces:
        by_mat.setdefault(face.material_index, []).append(face)
    for index, faces in by_mat.items():
        mat = obj.data.materials[index]
        cell = mat.get("cell", "plain")
        verts = {v for f in faces for v in f.verts}
        lo = [min(v.co[k] for v in verts) for k in range(3)]
        hi = [max(v.co[k] for v in verts) for k in range(3)]
        size = [max(hi[k] - lo[k], 1e-6) for k in range(3)]
        cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
        for face in faces:
            if mat.get("uv") == "box":
                axis = max(range(3), key=lambda k: abs(face.normal[k]))
                a, b = [(1, 2), (0, 2), (0, 1)][axis]
                st = [((l.vert.co[a] - lo[a]) / size[a], (l.vert.co[b] - lo[b]) / size[b]) for l in face.loops]
            else:  # angle round the vertical axis, 0 at the back (+Y), so the seam is at the front where no one looks
                c = face.calc_center_median()
                fa = math.atan2(c.x - cx, c.y - cy)
                st = []
                for l in face.loops:
                    a = math.atan2(l.vert.co.x - cx, l.vert.co.y - cy)
                    a += math.tau * round((fa - a) / math.tau)  # keep a face crossing the seam on one side
                    st.append(((a + math.pi) / math.tau, (l.vert.co.z - lo[2]) / size[2]))
            for l, (s, t) in zip(face.loops, st):
                l[uv].uv = cell_uv(cell, min(max(s, 0.0), 1.0), min(max(t, 0.0), 1.0), RIDER_CELLS, RIDER_SIZE)
    bm.to_mesh(obj.data)
    bm.free()


def rider_finish(obj):
    """A rider, item or bike mesh: detail UVs, smooth shading and baked AO (no wind)."""
    rider_uv(obj)
    smooth(obj)
    bake_ao(obj, 0.0)


def rider_gltf(path):
    """Exports the selection with its baked AO and without images: the game adds rider_detail.png."""
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_image_format="NONE")


def world_export(name, fit=None, far=None, wind=1.0, ao=True):
    """Exports the scene's world parts as one smooth, atlas-mapped, AO-baked mesh, then its far version:
    far="impostor" renders the model into its impostor cell and exports crossed cards; a callable builds
    the far mesh (a building's shell) in an empty scene and exports it the same way."""
    bpy.ops.object.select_all(action="SELECT")
    if only and name.removesuffix("_far") not in only:
        bpy.ops.object.delete()
        return
    for obj in bpy.context.selected_objects:
        if name.endswith("_far"):
            obj["whole"] = True  # stretched cells are fine that far away, and panel cuts would multiply triangles
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.convert(target="MESH")  # apply bevels
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        atlas_uv(obj)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    if fit:  # stretch to an exact (min, max) box so the footprint stays what the world was tuned for
        verts = obj.data.vertices
        lo = [min(v.co[i] for v in verts) for i in range(3)]
        hi = [max(v.co[i] for v in verts) for i in range(3)]
        for v in verts:
            v.co = [fit[0][i] + (v.co[i] - lo[i]) / (hi[i] - lo[i]) * (fit[1][i] - fit[0][i]) for i in range(3)]
    smooth(obj)
    bake_ao(obj, wind, ao)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{out_dir}/{name}.glb", export_format="GLB", use_selection=True,
                              export_apply=True, export_vertex_color="ACTIVE",
                              export_image_format="NONE")  # Scenery.mesh_of adds the atlas: a copy per model is 30 MB
    print("exported", name)
    if thumbs:
        thumbnail(obj, f"{thumbs}/{name}.png")
    if far == "impostor":
        cell = impostor(obj, IMPOSTOR_OF.index(name))
        bpy.ops.object.delete()
        cards(obj_bounds, cell)
        world_export(name + "_far", wind=0.0, ao=False)  # crossed cards would darken each other
    else:
        bpy.ops.object.delete()
        if callable(far):
            far()
            world_export(name + "_far", wind=0.0)


obj_bounds = None


def thumbnail(obj, path):
    """A 3/4 view of the model in sunlight, to check its look."""
    verts = [obj.matrix_world @ v.co for v in obj.data.vertices]
    lo = Vector([min(v[i] for v in verts) for i in range(3)])
    hi = Vector([max(v[i] for v in verts) for i in range(3)])
    centre, size = (lo + hi) / 2, (hi - lo).length
    cam = bpy.data.objects.new("thumb", bpy.data.cameras.new("thumb"))
    bpy.context.collection.objects.link(cam)
    cam.location = centre + Vector((size * 0.55, -size * 0.75, size * 0.3))
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    bpy.context.collection.objects.link(sun)
    scene = bpy.context.scene
    scene.camera = cam
    scene.render.resolution_x = scene.render.resolution_y = 384
    scene.render.film_transparent = False
    sky((0.55, 0.65, 0.8))
    scene.cycles.samples = 32
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    bpy.data.objects.remove(sun)


def impostor(obj, index):
    """Renders the model from the side, with even sky light, into its impostor cell of the atlas."""
    global obj_bounds
    import numpy as np
    verts = [obj.matrix_world @ v.co for v in obj.data.vertices]
    lo = Vector([min(v[i] for v in verts) for i in range(3)])
    hi = Vector([max(v[i] for v in verts) for i in range(3)])
    obj_bounds = (lo, hi)
    size = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
    cam_data = bpy.data.cameras.new("impostor")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = size
    cam = bpy.data.objects.new("impostor", cam_data)
    bpy.context.collection.objects.link(cam)
    centre = (lo + hi) / 2
    cam.location = (centre.x, lo.y - 50.0, lo.z + size / 2)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    scene = bpy.context.scene
    scene.camera = cam
    side = GRID - 2 * PAD
    scene.render.resolution_x = scene.render.resolution_y = side
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.cycles.samples = 64
    sky((1, 1, 1))
    scene.view_settings.view_transform = "Standard"
    path = os.path.join(bpy.app.tempdir, "impostor.png")
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    shot = bpy.data.images.load(path)
    pixels = np.array(shot.pixels[:], dtype=np.float32).reshape(side, side, 4)[::-1]  # rows top down
    bpy.data.images.remove(shot)
    opaque = pixels[..., 3] > 0.5
    pixels[..., 3] = opaque
    if opaque.any():  # see-through pixels take the average colour, so mipmaps fringe green, not black
        pixels[~opaque, :3] = pixels[opaque, :3].mean(axis=0)
    padded = np.pad(pixels, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
    atlas = bpy.data.images.load(os.path.abspath(ATLAS_PATH), check_existing=True)
    atlas.reload()
    grid = np.array(atlas.pixels[:], dtype=np.float32).reshape(ATLAS, ATLAS, 4)[::-1].copy()
    col, row = IMPOSTORS[index]
    grid[row * GRID:(row + 1) * GRID, col * GRID:(col + 1) * GRID] = padded
    atlas.pixels.foreach_set(np.ascontiguousarray(grid[::-1]).ravel())
    atlas.filepath_raw = os.path.abspath(ATLAS_PATH)
    atlas.file_format = "PNG"
    atlas.save()
    name = "impostor_%d" % index
    CELLS[name] = (col, row, 1, 1)
    FOLIAGE.add(name)
    return name


def cards(bounds, cell, count=3):
    """Crossed vertical cards through the model's middle, each showing the impostor: count quads at even angles."""
    lo, hi = bounds
    centre = (lo + hi) / 2
    half = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z) / 2  # the render was square, so the card is too
    bottom = lo.z
    for k in range(count):
        a = math.pi * k / count
        dx, dy = math.cos(a) * half, math.sin(a) * half
        obj = mesh([(centre.x - dx, centre.y - dy, bottom), (centre.x + dx, centre.y + dy, bottom),
                    (centre.x + dx, centre.y + dy, bottom + 2 * half), (centre.x - dx, centre.y - dy, bottom + 2 * half)],
                   [(0, 1, 2, 3)], cell, recalc=False)
        card(obj)


def card(obj):
    """Marks a quad (or quads) as a card: UVs 0..1 over each face, in vertex order bottom-left, bottom-right,
    top-right, top-left; atlas_uv then maps them whole into the part's cell."""
    obj["card"] = True
    uv_layer(obj)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    uv = bm.loops.layers.uv.verify()
    for face in bm.faces:
        for loop, st in zip(face.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            loop[uv].uv = st
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def cylinder(radius, depth, location, mat, vertices=6, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location, rotation=rotation)
    return finish(bpy.context.object, mat)


def cone(radius, depth, location, mat, vertices=7, rotation=(0, 0, 0), top=0.0):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=top, depth=depth, location=location,
                                    rotation=rotation)
    return finish(bpy.context.object, mat)


def strut(a, b, radius, mat, vertices=6):
    """Cylinder running from point a to point b."""
    a, b = Vector(a), Vector(b)
    rot = (b - a).to_track_quat("Z", "Y").to_euler()
    return cylinder(radius, (b - a).length, (a + b) / 2, mat, vertices, rot)


def mesh(verts, faces, mat, recalc=True):
    data = bpy.data.meshes.new("part")
    data.from_pydata(verts, [], faces)
    if recalc:  # cards are two-sided, so their winding is left as given
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)  # Godot culls back faces, so winding must point out
        bm.to_mesh(data)
        bm.free()
    obj = bpy.data.objects.new("part", data)
    bpy.context.collection.objects.link(obj)
    return finish(obj, mat)


def ico(radius, location, mat, subdivisions=1, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=radius, location=location)
    obj = bpy.context.object
    obj.scale = scale
    return finish(obj, mat)


def cube(size, location, mat, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_cube_add(size=size, location=location)
    obj = bpy.context.object
    obj.scale = scale
    return finish(obj, mat)


def torus(major, minor, location, mat, rotation, major_segments=16, minor_segments=4):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=major_segments,
                                     minor_segments=minor_segments,
                                     location=location, rotation=rotation)
    return finish(bpy.context.object, mat)


def bevel(obj, width, segments=1):
    obj.data.transform(Matrix.Diagonal((*obj.scale, 1)))  # bake the scale so the bevel is even on every edge
    obj.scale = (1, 1, 1)
    mod = obj.modifiers.new("bevel", "BEVEL")  # applied on export by export_apply
    mod.width, mod.segments = width, segments
    mod.limit_method = "ANGLE"
    return obj


def jitter(obj, amount, rng):
    """Moves each vertex up to `amount` (a fraction of its distance from the object origin) for an uneven shape."""
    for v in obj.data.vertices:
        v.co *= 1 + rng.uniform(-amount, amount)
    return obj


def export(name, fit=None, folder=None):
    bpy.ops.object.select_all(action="SELECT")
    if only and name not in only:
        bpy.ops.object.delete()
        return
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.convert(target="MESH")  # apply bevels: join keeps only the active object's modifiers
    bpy.ops.object.join()  # one mesh per model, so Godot can instance it with a MultiMesh
    bpy.context.object.name = name
    # The game takes only the mesh, not the node's transform, so bake in the active part's scale and position.
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if fit:  # stretch to an exact (min, max) box so irregular shapes keep the footprint the world was tuned for
        verts = bpy.context.object.data.vertices
        lo = [min(v.co[i] for v in verts) for i in range(3)]
        hi = [max(v.co[i] for v in verts) for i in range(3)]
        for v in verts:
            v.co = [fit[0][i] + (v.co[i] - lo[i]) / (hi[i] - lo[i]) * (fit[1][i] - fit[0][i]) for i in range(3)]
    obj = bpy.context.object
    rider_finish(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    rider_gltf(f"{folder or out_dir}/{name}.glb")
    if thumbs:
        thumbnail(obj, f"{thumbs}/{name}.png")
    bpy.ops.object.delete()
    print("exported", name)


def tier(radius, height, z, sides, rng, mat, turn=0.0):
    """One pine tier: a cone with a star-shaped, drooping rim and a hollow underside."""
    ring = lambda r, h, k: (r * math.cos(turn + math.tau * k / sides), r * math.sin(turn + math.tau * k / sides), h)
    verts = [(0, 0, z + height)]
    verts += [ring(radius * 0.5 * rng.uniform(0.9, 1.1), z + height * 0.5, k) for k in range(sides)]
    verts += [ring(radius * (1.0 if k % 2 == 0 else 0.78) * rng.uniform(0.92, 1.05), z - (0.15 if k % 2 == 0 else 0), k)
              for k in range(sides)]
    verts += [ring(radius * 0.45, z + height * 0.15, k) for k in range(sides)]
    verts.append((0, 0, z + height * 0.2))
    mid, rim, under, centre = 1, 1 + sides, 1 + 2 * sides, 1 + 3 * sides
    faces = []
    for k in range(sides):
        n = (k + 1) % sides
        faces += [(0, mid + k, mid + n), (mid + k, rim + k, rim + n, mid + n),
                  (rim + k, under + k, under + n, rim + n), (under + k, centre, under + n)]
    return mesh(verts, faces, mat)


def whole(obj):
    """A part that shows its whole cell on each face: a window, door or sign."""
    obj["whole"] = True
    return obj


def leaf_cards(centre, radius, count, cell, rng, size=(1.3, 1.8), squash=1.0, inner=0):
    """A leafy crown cluster: count cards on a shell around centre, each facing roughly outward with a random roll,
    plus `inner` darker cards near the middle that fill the crown so it never looks hollow."""
    for k in range(count + inner):
        deep = k >= count
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1) + 0.3)).normalized()
        reach = radius * (0.3 if deep else rng.uniform(0.55, 0.85))
        p = Vector(centre) + Vector((d.x * reach, d.y * reach, d.z * reach * squash))
        normal = (d + Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5)))).normalized()
        t = normal.cross(Vector((0, 0, 1)))
        t = t.normalized() if t.length > 0.01 else Vector((1, 0, 0))
        b = normal.cross(t)
        roll = rng.uniform(0, math.tau)
        t, b = t * math.cos(roll) + b * math.sin(roll), b * math.cos(roll) - t * math.sin(roll)
        w = rng.uniform(*size) * (1.2 if deep else 1.0) / 2
        corners = [p - t * w - b * w, p + t * w - b * w, p + t * w + b * w, p - t * w + b * w]
        card(mesh(corners, [(0, 1, 2, 3)], "leaves_dark" if deep else cell, recalc=False))


def knee(hip, foot, length):
    """Knee of a leg with two equal bones, bent forward (-Y)."""
    hip, foot = Vector(hip), Vector(foot)
    mid, span = (hip + foot) / 2, foot - hip
    out = Vector((0, -span.z, span.y)).normalized()  # perpendicular in the y-z plane
    if out.y > 0:
        out = -out
    return mid + out * math.sqrt(max(length ** 2 - (span.length / 2) ** 2, 0.0))


bpy.ops.wm.read_factory_settings(use_empty=True)
metal = material("metal", (0.45, 0.47, 0.50), "metal")
jersey = material("jersey", (0.12, 0.30, 0.70), "jersey")
skin = material("skin", (0.85, 0.65, 0.50), "skin")
dark = material("dark", (0.08, 0.08, 0.09), "rubber")
frame = material("frame", (0.85, 0.20, 0.20), "shell")

# World models. Each part names its atlas cell (see tools/make_textures.py). Godot is Y-up; the glTF exporter
# converts Z-up. Every model has its own fixed seed, so it comes out the same on every build.

# Pine: a tapering trunk and five drooping tiers of needle cards, about 7.4 m tall.
rng = random.Random(1)
cone(0.35, 0.4, (0, 0, 0.2), "bark", vertices=10, top=0.22)
cone(0.24, 6.8, (0, 0, 3.4), "bark", vertices=8, top=0.04)
for k, (radius, z) in enumerate(((2.2, 1.9), (1.85, 3.0), (1.5, 4.0), (1.1, 5.0), (0.7, 6.0))):
    count = 9 - k
    for j in range(count):
        a = math.tau * (j + 0.5 * (k % 2)) / count + rng.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-math.sin(a), math.cos(a), 0))
        droop = Vector((0, 0, -0.45 * radius))
        w = 0.55 * radius
        root = Vector((0, 0, z + 0.5))
        tip = root + out * radius + droop
        card(mesh([root - side * w * 0.3, root + side * w * 0.3, tip + side * w, tip - side * w], [(0, 1, 2, 3)],
                  "pine", recalc=False))
    leaf_cards((0, 0, z + 0.3), radius * 0.6, 0, "pine", rng, size=(1.0, 1.4), inner=1)
card(mesh([(-0.5, 0, 6.2), (0.5, 0, 6.2), (0.3, 0, 7.4), (-0.3, 0, 7.4)], [(0, 1, 2, 3)], "pine", recalc=False))
card(mesh([(0, -0.5, 6.2), (0, 0.5, 6.2), (0, 0.3, 7.4), (0, -0.3, 7.4)], [(0, 1, 2, 3)], "pine", recalc=False))
world_export("tree_pine", fit=((-2.2, -2.2, 0.0), (2.2, 2.2, 7.4)), far="impostor")

# Round broadleaf tree: a flared, tapering trunk forking into branches, each ending in a cluster of leaf cards.
rng = random.Random(2)
cone(0.45, 0.5, (0, 0, 0.25), "bark", vertices=10, top=0.3)
cone(0.3, 3.4, (0, 0, 1.7), "bark", vertices=10, top=0.15)
clusters = (((0.2, 0.1, 4.6), 1.7, 8), ((1.1, 0.6, 3.4), 1.2, 6), ((-1.1, -0.7, 3.6), 1.2, 6),
            ((-0.6, 0.9, 4.7), 1.2, 6), ((0.9, -0.7, 5.1), 1.1, 6))
for centre, radius, count in clusters:
    fork = (0, 0, 2.6 + rng.uniform(-0.3, 0.3))
    mid = Vector(fork).lerp(Vector(centre), 0.6) + Vector((0, 0, 0.3))
    strut(fork, mid, 0.11, "bark", vertices=6)
    strut(mid, centre, 0.06, "bark", vertices=5)
    leaf_cards(centre, radius, count, "broadleaf", rng, squash=0.85, inner=2)
world_export("tree_round", fit=((-2.147, -2.042, 0.0), (2.147, 2.042, 6.04)), far="impostor")

# Birch: a slender white trunk with dark marks, thin rising branches and a tall, light, airy crown, about 9 m.
rng = random.Random(3)
cone(0.2, 7.6, (0, 0, 3.8), "bark_birch", vertices=8, top=0.06)
for centre, radius, count in (((0, 0, 7.4), 1.1, 8), ((0.6, 0.2, 5.6), 0.9, 7), ((-0.6, -0.3, 6.1), 0.9, 7),
                              ((0.2, -0.5, 8.4), 0.7, 5), ((-0.3, 0.6, 4.8), 0.8, 5)):
    strut((0, 0, centre[2] - 1.4), centre, 0.05, "bark_birch", vertices=5)
    leaf_cards(centre, radius, count, "birch_leaves", rng, size=(1.0, 1.4), squash=1.2, inner=1)
world_export("tree_birch", fit=((-1.5, -1.5, 0.0), (1.5, 1.5, 9.0)), far="impostor")

# Bush: a low, dense mound of leaf cards on a few short stems.
rng = random.Random(4)
for centre in ((0, 0, 0.55), (0.6, 0.2, 0.42), (-0.5, -0.25, 0.42)):
    strut((0, 0, 0), centre, 0.04, "bark", vertices=4)
    leaf_cards(centre, 0.7, 6, "leaves_dark", rng, size=(0.8, 1.1), squash=0.8, inner=1)
world_export("bush", fit=((-1.15, -0.9, 0.0), (1.15, 0.9, 1.1)), far="impostor", wind=0.4)

# Grass clump: three crossed cards of painted blades, 0.6 m tall.
for k in range(3):
    a = math.pi * k / 3
    dx, dy = math.cos(a) * 0.35, math.sin(a) * 0.35
    card(mesh([(-dx, -dy, 0), (dx, dy, 0), (dx, dy, 0.6), (-dx, -dy, 0.6)], [(0, 1, 2, 3)], "grass_blades", recalc=False))
world_export("grass_tuft", wind=0.6)


def window(centre, normal, width=1.9, height=1.5):
    """A window with its shutters open (one painted cell), set into the wall, with a stone sill."""
    nx, ny = normal
    size = (0.06, width, height) if nx else (width, 0.06, height)
    whole(cube(1.0, (centre[0] + nx * 0.02, centre[1] + ny * 0.02, centre[2]), "window", scale=size))
    sill = (0.18, width * 0.6, 0.07) if nx else (width * 0.6, 0.18, 0.07)
    cube(1.0, (centre[0] + nx * 0.08, centre[1] + ny * 0.08, centre[2] - height / 2), "concrete", scale=sill)


def door(centre, normal, width=1.2, height=2.3):
    """A door on the ground, standing 1 cm proud of the wall and of plinths up to 0.05 m, so it never z-fights them."""
    nx, ny = normal
    size = (0.06, width, height) if nx else (width, 0.06, height)
    whole(cube(1.0, (centre[0] + nx * 0.04, centre[1] + ny * 0.04, height / 2), "door", scale=size))


def gable_roof(length, width, eaves_z, ridge_z, cell, overhang=0.35, thickness=0.15):
    """A pitched roof along X, with eaves and gable overhangs, as one closed slab."""
    hx, hy = length / 2 + overhang, width / 2 + overhang
    drop = overhang * (ridge_z - eaves_z) / (width / 2)
    ridge = [(-hy, eaves_z - drop), (-hy, eaves_z - drop + thickness), (0, ridge_z + thickness), (hy, eaves_z - drop + thickness),
             (hy, eaves_z - drop), (0, ridge_z)]
    mesh([(x, y, z) for x in (-hx, hx) for y, z in ridge],
         [(0, 1, 2, 5), (5, 2, 3, 4), (6, 7, 8, 11), (11, 8, 9, 10)] + [(i, (i + 1) % 6, (i + 1) % 6 + 6, i + 6) for i in range(6)],
         cell)


def panel(verts, cell):
    """A flat one-sided polygon, such as a gable end, wound to face away from the model's origin: Godot culls back
    faces, and recalc_face_normals can't orient a lone face (it flipped half the gables)."""
    verts = [Vector(v) for v in verts]
    if geometry.normal(verts).dot(sum(verts, Vector()) / len(verts)) < 0:
        verts.reverse()
    return mesh(verts, [tuple(range(len(verts)))], cell, recalc=False)


def gables(length, width, eaves_z, ridge_z, cell, drop=0.0):
    """Gable ends; drop (the wall's bevel) lowers their base over the bevelled wall top, which otherwise shows a slit."""
    for x in (-length / 2, length / 2):
        panel([(x, -width / 2, eaves_z - drop), (x, width / 2, eaves_z - drop), (x, 0, ridge_z)], cell)


## Metres buildings reach below their origin: placed by the ground at their centre, they would float over a slope.
FOOTING = 2.0


def shell(length, width, eaves_z, ridge_z, wall, roof, overhang=0.3, x=0.0):
    """A building's far version: a box under a pitched roof, about 20 triangles, centred x along X like the near one."""
    def far():
        before = set(bpy.data.objects)
        cube(1.0, (0, 0, (eaves_z - FOOTING) / 2), wall, scale=(length, width, eaves_z + FOOTING))
        gables(length, width, eaves_z, ridge_z, wall)
        gable_roof(length, width, eaves_z, ridge_z, roof, overhang=overhang, thickness=0.05)
        for o in set(bpy.data.objects) - before:
            o.location.x += x
    return far


# House: plastered walls on a stone plinth, gables, a tiled roof with eaves, a chimney, shuttered windows and a door.
bevel(cube(1.0, (0, 0, 2.0), "plaster", scale=(8, 6, 4)), 0.05)
bevel(cube(1.0, (0, 0, (0.4 - FOOTING) / 2), "stone", scale=(8.2, 6.2, 0.4 + FOOTING)), 0.04)
gables(8, 6, 4, 6.3, "plaster", drop=0.05)
gable_roof(8, 6, 4, 6.3, "roof_red")
bevel(cube(1.0, (2.2, 1.4, 6.1), "brick", scale=(0.6, 0.6, 2.2)), 0.03)  # its foot inside the roof on the low side
bevel(cube(1.0, (2.2, 1.4, 7.25), "concrete", scale=(0.75, 0.75, 0.12)), 0.02)
door((0, -3.0), (0, -1))
bevel(cube(1.0, (0, -3.35, 0.1), "stone", scale=(1.8, 0.6, 0.2)), 0.04)
for x in (-2.6, 2.6):
    window((x, -3.0, 2.3), (0, -1))
    window((x * 0.8, 3.0, 2.3), (0, 1))
for x in (-4.0, 4.0):
    window((x, 0, 2.3), (x / 4, 0))
world_export("house", far=shell(8, 6, 4, 6.3, "plaster", "roof_red"))

# Barn: plank walls on a stone base, a gambrel slate roof, big plank doors and a hayloft door.
bevel(cube(1.0, (0, 0, 2.25), "timber", scale=(10, 7, 4.5)), 0.04)
bevel(cube(1.0, (0, 0, (0.3 - FOOTING) / 2), "stone", scale=(10.2, 7.2, 0.3 + FOOTING)), 0.04)
outer = [(-3.8, 4.3), (-3.0, 6.2), (0, 7.3), (3.0, 6.2), (3.8, 4.3)]
inner = [(-3.6, 4.4), (-2.85, 6.05), (0, 7.1), (2.85, 6.05), (3.6, 4.4)]
profile = outer + inner[::-1]
mesh([(x, y, z) for x in (-5.3, 5.3) for y, z in profile],
     [(k, k + 1, 8 - k, 9 - k) for k in range(4)] + [(10 + k, 11 + k, 18 - k, 19 - k) for k in range(4)]
     + [(i, (i + 1) % 10, (i + 1) % 10 + 10, i + 10) for i in range(10)], "roof_slate")
for x in (-5.0, 5.0):
    panel([(x, -3.5, 4.46), (x, -2.8, 6.0), (x, 0, 7.05), (x, 2.8, 6.0), (x, 3.5, 4.46)], "timber")
for y in (-1.0, 1.0):
    bevel(cube(1.0, (5.05, y, 1.6), "planks", scale=(0.08, 1.9, 3.1)), 0.02)
bevel(cube(1.0, (5.06, 0, 3.3), "planks", scale=(0.1, 4.25, 0.15)), 0.02)
bevel(cube(1.0, (5.05, 0, 5.1), "planks", scale=(0.08, 1.2, 1.1)), 0.02)
for x in (-3.0, 0.0, 3.0):
    window((x, -3.5, 2.6), (0, -1), width=1.5, height=1.1)
world_export("barn", far=shell(10, 7, 4.5, 7.2, "timber", "roof_slate"))

# Round hay bale lying on its side.
bevel(cylinder(0.75, 1.2, (0, 0, 0.75), "hay", vertices=16, rotation=(math.pi / 2, 0, 0)), 0.08)
world_export("hay_bale")

# Rock: a craggy boulder with two smaller stones.
rng = random.Random(6)
jitter(ico(1.0, (0, 0, 0.4), "rock", subdivisions=2, scale=(1.3, 1.0, 0.7)), 0.12, rng)
jitter(ico(0.45, (0.75, -0.4, 0.2), "rock", subdivisions=1), 0.15, rng)
jitter(ico(0.22, (-0.9, 0.5, 0.1), "rock"), 0.15, rng)
world_export("rock", fit=((-1.163, -0.851, -0.3), (1.163, 0.851, 1.1)))

# Fence along X: three rounded, slightly leaning posts with pointed tops and two rails.
rng = random.Random(8)
for x in (-1.5, 0.0, 1.5):
    lean = (rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), rng.uniform(-0.2, 0.2))
    bevel(cube(1.0, (x, 0, 0.5), "planks", scale=(0.12, 0.12, 1.0)), 0.025)
    bpy.context.object.rotation_euler = lean
    cone(0.085, 0.1, (x, 0, 1.05), "planks", vertices=4, rotation=(lean[0], lean[1], math.pi / 4))
for z in (0.85, 0.45):
    bevel(cube(1.0, (0, 0.07, z), "planks", scale=(3.2, 0.06, 0.12)), 0.015)
    bpy.context.object.rotation_euler = (0, rng.uniform(-0.02, 0.02), 0)
world_export("fence")

# Dry stone wall along X, 3.2 m long: irregular stones in three courses and a capping row.
rng = random.Random(9)
whole(cube(1.0, (0, 0, 0.35), "stone", scale=(3.1, 0.4, 0.66)))  # the core, mostly hidden behind the stones
for row, z in enumerate((0.13, 0.36, 0.58)):
    x = -1.6 + (0.2 if row % 2 else 0)
    while x < 1.5:
        length = min(rng.uniform(0.5, 0.75), 1.6 - x)
        jitter(cube(1.0, (x + length / 2, 0, z), "stone", scale=(length - 0.03, 0.48, 0.22)), 0.12, rng)
        x += length
for k in range(6):
    jitter(whole(cube(1.0, (-1.33 + k * 0.53, 0, 0.78), "rock", scale=(0.48, 0.42, 0.16))), 0.12, rng)
world_export("stone_wall")

# Kilometre stone: a white body with a red rounded cap and a dark plate facing -Y (the road).
bevel(cube(1.0, (0, 0, 0.06), "concrete", scale=(0.52, 0.36, 0.12)), 0.02)
bevel(cube(1.0, (0, 0, 0.4), "white", scale=(0.4, 0.25, 0.6)), 0.02)
cylinder(0.2, 0.26, (0, 0, 0.7), "roof_red", vertices=12, rotation=(math.pi / 2, 0, 0))
cube(1.0, (0, -0.13, 0.42), "dark", scale=(0.26, 0.02, 0.16))
world_export("km_marker")

# Vine row along X, 8 m, tiling end to end: two posts (the next row brings the third), a wire and leafy cards on
# both faces. Kept lean: a vineyard chunk has hundreds of rows.
for x in (-4.0, 0.0):
    cube(1.0, (x, 0, 0.65), "planks", scale=(0.08, 0.08, 1.3))
cube(1.0, (0, 0, 1.15), "metal", scale=(8.0, 0.02, 0.02))
for x0 in (-4.0, -1.33, 1.33):
    for y in (-0.18, 0.18):
        card(mesh([(x0, y, 0.35), (x0 + 2.67, y, 0.35), (x0 + 2.67, y, 1.3), (x0, y, 1.3)], [(0, 1, 2, 3)], "vine_leaves",
                  recalc=False))
world_export("vine_row", wind=0.4)

# Plane tree: a straight trunk with light mottled bark and a wide, high crown, about 12 m.
rng = random.Random(11)
cone(0.42, 6.5, (0, 0, 3.25), "bark_birch", vertices=10, top=0.28)
for centre, radius, count in (((0, 0, 9.2), 2.6, 12), ((1.8, 0.5, 8.0), 1.9, 8), ((-1.8, -0.5, 8.3), 1.9, 8),
                              ((0.4, 1.6, 8.4), 1.7, 6)):
    strut((0, 0, 5.8), centre, 0.14, "bark_birch", vertices=6)
    leaf_cards(centre, radius, count, "broadleaf", rng, size=(1.8, 2.4), squash=0.75, inner=1)
world_export("plane_tree", far="impostor")

# Poplar: a tall narrow column of leaves on a short trunk, about 16 m.
rng = random.Random(12)
cone(0.28, 12.0, (0, 0, 6.0), "bark", vertices=8, top=0.06)
for k in range(8):
    z = 4.0 + k * 1.5
    radius = 1.2 * math.sin(math.pi * (k + 0.8) / 9.0) + 0.4
    leaf_cards((0, 0, z), radius, 5, "leaves_dark", rng, size=(2.0, 2.6), squash=1.6)
world_export("poplar", fit=((-1.5, -1.5, 0.0), (1.5, 1.5, 16.0)), far="impostor")

# Chalet: a stone ground floor, a timber upper floor with a balcony, and a wide low slate roof with deep eaves.
bevel(cube(1.0, (0, 0, (2.5 - FOOTING) / 2), "stone", scale=(8, 6.5, 2.5 + FOOTING)), 0.05)
bevel(cube(1.0, (0, 0, 3.6), "timber", scale=(8, 6.5, 2.2)), 0.04)
gables(8, 6.5, 4.7, 6.4, "timber", drop=0.04)
gable_roof(8, 6.5, 4.7, 6.4, "roof_slate", overhang=1.0)
bevel(cube(1.0, (0, -3.85, 2.75), "planks", scale=(6.5, 1.2, 0.12)), 0.02)  # against the wall
for x in (-3.1, -1.55, 0.0, 1.55, 3.1):
    cube(1.0, (x, -4.45, 3.2), "planks", scale=(0.1, 0.1, 0.9))
cube(1.0, (0, -4.45, 3.62), "planks", scale=(6.5, 0.1, 0.1))
door((0, -3.25), (0, -1))
for x in (-2.6, 2.6):
    window((x, -3.25, 1.4), (0, -1))
    window((x, -3.25, 3.7), (0, -1))
world_export("chalet", far=shell(8, 6.5, 4.7, 6.4, "timber", "roof_slate", overhang=1.0))

# Vineyard hut: a small dry-stone cabin with a single-pitch tiled roof and a dark doorway.
rng = random.Random(13)
def hut():
    """The hut's walls, their top sloping into the roof slab (a flat top left a gap at the front and poked through
    at the back), and the roof."""
    profile = [(-1.3, -FOOTING), (-1.3, 2.7), (1.3, 2.3), (1.3, -FOOTING)]
    walls = mesh([(x, y, z) for x in (-1.5, 1.5) for y, z in profile],
                 [(0, 1, 2, 3), (4, 5, 6, 7)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)], "stone")
    mesh([(-1.8, -1.6, 2.7), (1.8, -1.6, 2.7), (1.8, 1.6, 2.2), (-1.8, 1.6, 2.2),
          (-1.8, -1.6, 2.85), (1.8, -1.6, 2.85), (1.8, 1.6, 2.35), (-1.8, 1.6, 2.35)],
         [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], "roof_red")
    return walls


jitter(bevel(hut(), 0.06), 0.02, rng)
whole(cube(1.0, (0.5, -1.36, 0.8), "door", scale=(0.8, 0.04, 1.6)))  # proud of the jittered wall


def hut_far():
    hut()


world_export("stone_hut", far=hut_far)

# Far peak, 1 m wide and 1 m tall (the world scales it to hundreds of metres): craggy rock slopes.
rng = random.Random(14)
sides = 9
base = [(0.5 * math.cos(math.tau * k / sides), 0.5 * math.sin(math.tau * k / sides), 0.0) for k in range(sides)]
mid = [(r * math.cos(a), r * math.sin(a), rng.uniform(0.45, 0.6))
       for a, r in ((math.tau * (k + 0.5) / sides, rng.uniform(0.26, 0.34)) for k in range(sides))]
slopes = [(k, (k + 1) % sides, sides + k) for k in range(sides)]
slopes += [((k + 1) % sides, sides + (k + 1) % sides, sides + k) for k in range(sides)]
mesh(base + mid, slopes, "concrete")  # a plain cell: at hundreds of metres any pattern would show as tiles
tip = (rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 1.0)
mesh(mid + [tip], [(k, (k + 1) % sides, sides) for k in range(sides)], "white")
world_export("peak")

# New kinds: farm and village buildings, village street furniture and roadside props.

# Farmhouse: a long two-storey stone house with a plastered upper floor, a timber barn end, a tiled roof and chimneys.
bevel(cube(1.0, (-1.5, 0, (3.0 - FOOTING) / 2), "stone", scale=(11, 7, 3.0 + FOOTING)), 0.05)
bevel(cube(1.0, (-1.5, 0, 4.25), "plaster_ochre", scale=(11, 7, 2.5)), 0.04)
bevel(cube(1.0, (6.5, 0, (5.0 - FOOTING) / 2), "timber", scale=(5, 7, 5.0 + FOOTING)), 0.04)
for x0, length in ((-1.5, 11), (6.5, 5)):
    for x in (x0 - length / 2, x0 + length / 2):
        panel([(x, -3.5, 5.46 if x0 < 0 else 4.96), (x, 3.5, 5.46 if x0 < 0 else 4.96), (x, 0, 7.8 if x0 < 0 else 7.0)],
              "plaster_ochre" if x0 < 0 else "timber")
for obj_x, length, eaves, ridge in ((-1.5, 11, 5.5, 7.8), (6.5, 5, 5.0, 7.0)):
    before = set(bpy.data.objects)
    gable_roof(length, 7, eaves, ridge, "roof_red", overhang=0.3)
    for o in set(bpy.data.objects) - before:
        o.location.x += obj_x
bevel(cube(1.0, (-5.0, 1.5, 7.75), "brick", scale=(0.7, 0.7, 2.5)), 0.03)  # its foot inside the roof on the low side
door((-1.5, -3.5), (0, -1))
for x in (-6.0, -3.6, 0.6, 3.0):
    window((x, -3.5, 1.7), (0, -1), width=1.7, height=1.3)
    window((x, -3.5, 4.3), (0, -1), width=1.7, height=1.3)
bevel(cube(1.0, (6.5, -3.52, 1.6), "planks", scale=(3.0, 0.08, 3.2)), 0.02)
world_export("farmhouse", far=shell(16, 7, 5.5, 7.8, "plaster_ochre", "roof_red", x=1.0))

# Village houses: narrow, tall town houses that stand in rows facing the street (-Y).
bevel(cube(1.0, (0, 0, 3.5), "plaster_ochre", scale=(6, 8, 7)), 0.04)
bevel(cube(1.0, (0, 0, (0.6 - FOOTING) / 2), "stone", scale=(6.1, 8.1, 0.6 + FOOTING)), 0.03)
gables(6, 8, 7, 9.2, "plaster_ochre", drop=0.04)
gable_roof(6, 8, 7, 9.2, "roof_red", overhang=0.4)
door((-1.6, -4.0), (0, -1))
window((1.2, -4.0, 1.8), (0, -1), width=1.7, height=1.4)
for x in (-1.5, 1.5):
    window((x, -4.0, 4.6), (0, -1), width=1.6, height=1.4)
    window((x, 4.0, 4.6), (0, 1), width=1.6, height=1.4)
bevel(cube(1.0, (1.8, 2.0, 8.95), "brick", scale=(0.6, 0.6, 2.9)), 0.03)  # its foot inside the roof on the low side
world_export("village_house", far=shell(6, 8, 7, 9.2, "plaster_ochre", "roof_red"))

bevel(cube(1.0, (0, 0, 4.5), "plaster", scale=(7, 8, 9)), 0.04)
bevel(cube(1.0, (0, 0, (1.0 - FOOTING) / 2), "stone", scale=(7.1, 8.1, 1.0 + FOOTING)), 0.03)
gables(7, 8, 9, 11.0, "plaster", drop=0.04)
gable_roof(7, 8, 9, 11.0, "roof_slate", overhang=0.4)
door((0, -4.0), (0, -1), width=1.4)
for x in (-2.2, 2.2):
    window((x, -4.0, 2.0), (0, -1), width=1.6, height=1.4)
for z in (4.6, 7.4):
    for x in (-2.2, 0.0, 2.2):
        window((x, -4.0, z), (0, -1), width=1.5, height=1.4)
bevel(cube(1.0, (0, -4.5, 3.78), "metal", scale=(3.2, 1.0, 0.1)), 0.02)  # a small iron balcony, against the wall, under the sills
world_export("village_house_2", far=shell(7, 8, 9, 11.0, "plaster", "roof_slate"))

# Church: a stone nave along Y with a slate roof, and a square bell tower with a pointed spire; door to -Y.
def nave_roof(cell, overhang, thickness=0.15):
    before = set(bpy.data.objects)
    gable_roof(16, 9, 7, 10.5, cell, overhang=overhang, thickness=thickness)
    for o in set(bpy.data.objects) - before:
        o.rotation_euler.z = math.pi / 2
        o.location.y += 2.0


bevel(cube(1.0, (0, 2.0, (7 - FOOTING) / 2), "stone", scale=(9, 16, 7 + FOOTING)), 0.06)
for y in (-6.0, 10.0):
    panel([(-4.5, y, 6.94), (4.5, y, 6.94), (0, y, 10.5)], "stone")
nave_roof("roof_slate", 0.4)
bevel(cube(1.0, (0, -7.5, (15 - FOOTING) / 2), "stone", scale=(4.2, 4.2, 15 + FOOTING)), 0.06)
cone(3.2, 7.0, (0, -7.5, 18.5), "roof_slate", vertices=4, rotation=(0, 0, math.pi / 4))
for a in range(4):  # belfry openings
    nx, ny = round(math.cos(a * math.pi / 2)), round(math.sin(a * math.pi / 2))
    cube(1.0, (nx * 2.12, -7.5 + ny * 2.12, 12.5), "dark", scale=(0.05 if nx else 1.0, 0.05 if ny else 1.0, 1.8))
door((0, -9.6), (0, -1), width=1.6, height=3.0)
for y in (-2.0, 2.0, 6.0):
    for x in (-4.5, 4.5):
        window((x, y, 4.0), (x / 4.5, 0), width=1.0, height=2.6)


def church_far():
    cube(1.0, (0, 2.0, (7 - FOOTING) / 2), "stone", scale=(9, 16, 7 + FOOTING))
    for y in (-6.0, 10.0):
        panel([(-4.5, y, 7), (4.5, y, 7), (0, y, 10.5)], "stone")
    nave_roof("roof_slate", 0.3, 0.05)
    cube(1.0, (0, -7.5, (15 - FOOTING) / 2), "stone", scale=(4.2, 4.2, 15 + FOOTING))
    cone(3.2, 7.0, (0, -7.5, 18.5), "roof_slate", vertices=4, rotation=(0, 0, math.pi / 4))


world_export("church", far=church_far)

# Lamp post: a painted iron column with a curved arm and a lantern, 4.5 m, the arm reaching toward -Y (the street).
cylinder(0.12, 0.4, (0, 0, 0.2), "metal", vertices=8)
cylinder(0.06, 4.3, (0, 0, 2.35), "metal", vertices=8)
strut((0, 0, 4.3), (0, -0.5, 4.6), 0.035, "metal", vertices=6)
strut((0, -0.5, 4.6), (0, -0.9, 4.5), 0.035, "metal", vertices=6)
cone(0.22, 0.25, (0, -0.9, 4.45), "metal", vertices=8)
cylinder(0.14, 0.3, (0, -0.9, 4.2), "white", vertices=8)
world_export("lamp_post")

# Bench along X: plank seat and back on two iron frames.
for x in (-0.7, 0.7):
    whole(cube(1.0, (x, 0, 0.22), "metal", scale=(0.06, 0.45, 0.44)))
    whole(cube(1.0, (x, 0.2, 0.6), "metal", scale=(0.06, 0.05, 0.75)))
for y in (-0.15, 0.0, 0.15):  # small parts show their whole cell: panel cuts would only add triangles
    whole(bevel(cube(1.0, (0, y, 0.46), "planks", scale=(1.8, 0.12, 0.04)), 0.01))
for z in (0.7, 0.85):
    whole(bevel(cube(1.0, (0, 0.22, z), "planks", scale=(1.8, 0.04, 0.12)), 0.01))
world_export("bench")

# Planter: a concrete trough full of flowers.
bevel(cube(1.0, (0, 0, 0.3), "concrete", scale=(1.4, 0.6, 0.6)), 0.03)
for k in range(2):
    a = math.pi / 2 * k
    dx, dy = math.cos(a) * 0.65, math.sin(a) * 0.28
    card(mesh([(-dx, -dy, 0.5), (dx, dy, 0.5), (dx, dy, 1.0), (-dx, -dy, 1.0)], [(0, 1, 2, 3)], "flowers", recalc=False))
world_export("planter", wind=0.3)

# Signpost along X (the world turns it to follow the road): a post and a plate facing +X and -X, toward riders.
cylinder(0.05, 2.4, (0, 0, 1.2), "metal", vertices=6)
whole(cube(1.0, (0.06, 0, 2.1), "sign", scale=(0.04, 1.3, 0.45)))
world_export("signpost")

# Field gate along X: a five-bar plank gate between two posts, 3.6 m.
for x in (-1.8, 1.8):
    whole(bevel(cube(1.0, (x, 0, 0.7), "planks", scale=(0.18, 0.18, 1.4)), 0.02))
for z in (0.3, 0.55, 0.8, 1.05, 1.25):
    whole(cube(1.0, (0, 0, z), "planks", scale=(3.4, 0.05, 0.1)))
whole(strut((-1.6, 0, 0.3), (1.6, 0, 1.25), 0.04, "planks", vertices=4))
world_export("field_gate")

# Power pole: an 8 m timber pole with a cross arm and three insulators.
whole(cylinder(0.13, 8.0, (0, 0, 4.0), "planks", vertices=8))
whole(cube(1.0, (0, 0, 7.6), "planks", scale=(0.12, 1.6, 0.12)))
for y in (-0.7, 0.0, 0.7):
    cylinder(0.05, 0.18, (0, y, 7.75), "white", vertices=6)
world_export("power_pole")

# Flower patch: crossed cards of wild flowers.
for k in range(3):
    a = math.pi * k / 3
    dx, dy = math.cos(a) * 0.45, math.sin(a) * 0.45
    card(mesh([(-dx, -dy, 0), (dx, dy, 0), (dx, dy, 0.5), (-dx, -dy, 0.5)], [(0, 1, 2, 3)], "flowers", recalc=False))
world_export("flower_patch", wind=0.5)

# Bollard: the white French roadside post with a black band.
bevel(cube(1.0, (0, 0, 0.5), "white", scale=(0.14, 0.14, 1.0)), 0.02)
cube(1.0, (0, 0, 0.82), "dark", scale=(0.15, 0.15, 0.16))
world_export("bollard")

# Flowering bush: a leafy mound dotted with blossom cards.
rng = random.Random(15)
for centre in ((0, 0, 0.6), (0.5, 0.3, 0.45), (-0.5, -0.2, 0.45)):
    strut((0, 0, 0), centre, 0.04, "bark", vertices=4)
    leaf_cards(centre, 0.7, 5, "broadleaf", rng, size=(0.8, 1.1), squash=0.8)
    leaf_cards(centre, 0.8, 2, "flowers", rng, size=(0.7, 0.9), squash=0.8)
world_export("bush_flowering", fit=((-1.1, -0.9, 0.0), (1.1, 0.9, 1.2)), far="impostor", wind=0.4)

def capsule(points, radii, mat, sides=12, ref=(1, 0, 0), ends=True, reach=(1.0, 1.0)):
    """A smooth tube through points; radii are one per point, a number or (across ref, across the other way).
    ends=True rounds both ends off, so tubes that meet at a joint overlap like balls; reach scales how far each
    rounded end sticks out (a sleeve's end past the shoulder joint would swing up when the arm reaches forward)."""
    pts = [Vector(p) for p in points]
    rs = [(r, r) if isinstance(r, (int, float)) else r for r in radii]
    rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = Vector(ref) - t * Vector(ref).dot(t)
        u = (u if u.length > 1e-3 else Vector((0, 1, 0)) - t * t.y).normalized()
        rings.append((p, t, u, t.cross(u), rs[i]))
    if ends:
        for at, sign, f in ((0, -1, reach[0]), (-1, 1, reach[1])):
            p, t, u, v, (ru, rv) = rings[at]
            r = (ru + rv) / 2 * f
            cap = [(p + t * sign * r * 0.55, t, u, v, (ru * 0.84, rv * 0.84)),
                   (p + t * sign * r * 0.9, t, u, v, (ru * 0.44, rv * 0.44))]
            rings = cap[::-1] + rings if at == 0 else rings + cap
    verts = []
    for p, t, u, v, (ru, rv) in rings:
        for k in range(sides):
            a = math.tau * k / sides
            verts.append(tuple(p + u * math.cos(a) * ru + v * math.sin(a) * rv))
    faces = [(i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k)
             for i in range(len(rings) - 1) for k in range(sides)]
    if ends:
        first, last = rings[0], rings[-1]
        r0, r1 = (first[4][0] + first[4][1]) / 2 * reach[0], (last[4][0] + last[4][1]) / 2 * reach[1]
        verts += [tuple(first[0] - first[1] * r0 * 0.25), tuple(last[0] + last[1] * r1 * 0.25)]
        n = len(rings) * sides
        faces += [(n, (k + 1) % sides, k) for k in range(sides)]
        faces += [((len(rings) - 1) * sides + k, (len(rings) - 1) * sides + (k + 1) % sides, n + 1) for k in range(sides)]
    return mesh(verts, faces, mat)


def along(a, b, t):
    return Vector(a).lerp(Vector(b), t)


# Generic bike facing -Y (Godot forward after Y-up conversion is +Z of the rig): frame, two wheels and the crank as
# separate nodes turning around their own origins, plus Saddle and Bars markers for fitting the rider.
BB = (0, 0, 0.33)
CRANK_RADIUS = 0.17


def group(before, name, origin):
    """Joins the objects made since `before` into one mesh named `name` with its origin at `origin`."""
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)  # spins around plain local axes
    bpy.context.scene.cursor.location = origin
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return obj


def marker(name, location):
    obj = bpy.data.objects.new(name, None)
    obj.location = location
    bpy.context.collection.objects.link(obj)


def export_nodes(name, folder=None):
    """Exports every object as its own node (no join), then clears the scene."""
    bpy.ops.object.select_all(action="SELECT")
    if only and name not in only:
        bpy.ops.object.delete()
        return
    for obj in [o for o in bpy.data.objects if o.type == "MESH"]:
        rider_finish(obj)
    bpy.ops.object.select_all(action="SELECT")
    rider_gltf(f"{folder or out_dir}/{name}.glb")
    if thumbs:
        thumbnail(next(o for o in bpy.data.objects if o.type == "MESH"), f"{thumbs}/{name}.png")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    print("exported", name)


tyre = material("tyre", (0.012, 0.012, 0.013), "rubber")
rim_carbon = material("rim_carbon", (0.02, 0.02, 0.022), "carbon")
bar_tape = material("bar_tape", (0.01, 0.01, 0.011), "tape")
saddle_black = material("saddle_black", (0.012, 0.012, 0.014), "fabric")


def revolve(profile, centre, mat, segments=32):
    """A closed (radius, x) profile turned round the X axis through centre: rims, hubs, chainrings."""
    cx, cy, cz = centre
    verts = [(cx + x, cy + r * math.cos(math.tau * k / segments), cz + r * math.sin(math.tau * k / segments))
             for k in range(segments) for r, x in profile]
    n = len(profile)
    faces = [(k * n + i, k * n + (i + 1) % n, ((k + 1) % segments) * n + (i + 1) % n, ((k + 1) % segments) * n + i)
             for k in range(segments) for i in range(n)]
    return mesh(verts, faces, mat)


# Wheels: 25 mm tyres on 50 mm deep carbon rims, 12 bladed spokes, and a cassette on the rear hub (rider's right).
for name, y in (("WheelFront", -0.55), ("WheelRear", 0.55)):
    before = set(bpy.data.objects)
    centre = (0, y, 0.36)
    torus(0.351, 0.014, centre, tyre, (0, math.pi / 2, 0), 32, 6)
    revolve([(0.338, -0.011), (0.338, 0.011), (0.31, 0.013), (0.288, 0.006), (0.288, -0.006), (0.31, -0.013)], centre,
            rim_carbon, segments=32)
    revolve([(0.018, -0.05), (0.018, 0.05), (0.012, 0.05), (0.012, -0.05)], centre, metal, segments=12)  # hub
    for k in range(12):
        a = math.tau * (k + 0.5 * (k % 2)) / 12
        hub = Vector((0.03 if k % 2 else -0.03, y, 0.36))
        spoke = capsule([hub, (0, y + 0.29 * math.cos(a), 0.36 + 0.29 * math.sin(a))], [(0.0015, 0.004)] * 2, dark,
                        sides=4, ends=False)
    if name == "WheelRear":
        for i, r in enumerate((0.05, 0.045, 0.04, 0.035, 0.03)):
            cylinder(r, 0.003, (-0.035 - 0.004 * i, y, 0.36), metal, vertices=16, rotation=(0, math.pi / 2, 0))
    group(before, name, centre)
# Crank at rest: the +X (rider's left) pedal forward, the other back, so the cranks are level at clip time 0.
before = set(bpy.data.objects)
cylinder(0.022, 0.14, BB, metal, vertices=12, rotation=(0, math.pi / 2, 0))
revolve([(0.105, -0.002), (0.105, 0.002), (0.06, 0.003), (0.06, -0.003)], (-0.06, 0, 0.33), metal, segments=24)  # chainring
for side, dy in ((1, -CRANK_RADIUS), (-1, CRANK_RADIUS)):
    pedal = (side * 0.13, dy, BB[2])
    capsule([(side * 0.075, 0, BB[2]), (side * 0.085, dy * 0.5, BB[2]), (side * 0.095, dy, BB[2])],
            [(0.008, 0.016), (0.008, 0.014), (0.008, 0.012)], rim_carbon, sides=8)  # crank arm
    capsule([(side * 0.1, dy + 0.01, BB[2]), (side * 0.16, dy + 0.005, BB[2])], [(0.032, 0.008), (0.028, 0.007)],
            dark, sides=8, ref=(0, 1, 0))  # pedal body, wide fore and aft
group(before, "Crank", BB)
# Aero road frame: deep, narrow tubes (aero sections are long fore and aft), dropped seat stays, an integrated bar
# and stem, a shaped saddle. Saddle, Bars, BB and the wheel centres stay where the rider's clips were fitted.
before = set(bpy.data.objects)
seat, head_top, head_low = Vector((0, 0.1, 0.8)), Vector((0, -0.42, 0.88)), Vector((0, -0.46, 0.72))
AERO = (1, 0, 0)  # u across the bike: the narrow side
capsule([BB, along(BB, seat, 0.5), seat], [(0.016, 0.03), (0.014, 0.026), (0.014, 0.024)], frame, ref=AERO)  # seat tube
capsule([BB, along(BB, head_low, 0.5), head_low], [(0.02, 0.032), (0.019, 0.034), (0.02, 0.03)], frame, ref=AERO)  # down tube
capsule([seat, head_top], [(0.013, 0.02), (0.016, 0.022)], frame, ref=AERO)  # top tube
capsule([head_low, head_top + Vector((0, -0.005, 0.02))], [(0.022, 0.03), (0.02, 0.027)], frame, ref=AERO)  # head tube
for x in (-0.045, 0.045):
    drop_r, drop_f = (x, 0.55, 0.36), (x, -0.55, 0.36)
    capsule([Vector(BB) + Vector((x * 0.5, 0.02, 0)), drop_r], [(0.01, 0.016), (0.006, 0.01)], frame, ref=AERO)  # chain stay
    capsule([along(BB, seat, 0.62) + Vector((x * 0.4, 0, 0)), drop_r], [(0.008, 0.012), (0.006, 0.009)], frame, ref=AERO)
    capsule([head_low + Vector((x * 0.5, 0, 0)), along(head_low, drop_f, 0.5), drop_f], [(0.012, 0.022), (0.01, 0.018),
            (0.007, 0.012)], frame, ref=AERO)  # fork blade
capsule([seat + Vector((0, 0.005, -0.04)), (0, 0.13, 0.912)], [(0.012, 0.02), (0.012, 0.018)], frame, ref=AERO)  # seat post
# Integrated bar and stem: the stem from the head tube to the bar, flat aero tops, then taped drops with hoods.
capsule([head_top + Vector((0, 0, 0.02)), (0, -0.5, 0.945)], [(0.016, 0.014), (0.014, 0.012)], dark)
capsule([(-0.2, -0.5, 0.95), (0, -0.505, 0.95), (0.2, -0.5, 0.95)], [(0.008, 0.018)] * 3, dark, ref=(0, 0, 1))
for x in (-0.2, 0.2):
    capsule([(x, -0.5, 0.95), (x * 1.02, -0.56, 0.945), (x * 1.04, -0.6, 0.905), (x * 1.04, -0.585, 0.86),
             (x * 1.04, -0.54, 0.84)], [0.012, 0.012, 0.012, 0.012, 0.011], bar_tape, sides=8)  # drop
    capsule([(x * 1.02, -0.56, 0.945), (x * 1.02, -0.61, 0.965)], [(0.014, 0.017), (0.012, 0.014)], dark, sides=8)  # hood
# Saddle: a narrow nose widening to the rear, its top where the sit bones rest (the Saddle marker, z 0.945).
capsule([(0, -0.0, 0.928), (0, 0.06, 0.93), (0, 0.13, 0.93), (0, 0.2, 0.932)], [(0.016, 0.009), (0.024, 0.011),
        (0.055, 0.014), (0.07, 0.013)], saddle_black, sides=12, ref=(1, 0, 0))
# Chain: static runs from the chainring to the cassette on the rider's right.
for z0, z1 in ((0.435, 0.41), (0.225, 0.31)):
    capsule([(-0.06, 0.0, z0), (-0.05, 0.55, z1)], [0.004, 0.004], metal, sides=4, ends=False)
group(before, "Frame", (0, 0, 0))
marker("Saddle", (0, 0.13, 0.945))  # top of the saddle, where the sit bones rest
marker("Bars", (0, -0.5, 0.95))  # centre of the bar tops; hands rest 0.2 m either side
export_nodes("bike_generic")

# Rider body for rigging: standing in an A-pose (arms 45 degrees down), facing -Y, on the joints of mesh2motion's
# human skeleton so its template fits as is. No helmet: head items are attached in the app. One mesh, one surface
# per material (jersey, shorts, shoes, skin) so the app can recolour them.
shorts = material("shorts", (0.08, 0.08, 0.09), "fabric")
shoes = material("shoes", (0.90, 0.90, 0.87), "shell")
hair = material("hair", (0.035, 0.022, 0.015), "fabric")
A_POSE = math.radians(45)


for side in (1, -1):  # mesh2motion's _l bones are on +X
    hip, knee_at, ankle, ball = (side * 0.089, -0.001, 0.932), (side * 0.089, -0.019, 0.526), \
        (side * 0.089, 0.048, 0.098), (side * 0.089, -0.199, 0.012)
    # Thigh: shorts to a hem above the knee over a tapering skin thigh, a knee, a calf that swells then thins.
    capsule([hip, along(hip, knee_at, 0.35), along(hip, knee_at, 0.72)], [0.084, 0.074, 0.063], shorts)
    capsule([along(hip, knee_at, 0.5), along(hip, knee_at, 0.85), knee_at], [0.06, 0.052, 0.046], skin)
    capsule([knee_at, along(knee_at, ankle, 0.3), along(knee_at, ankle, 0.7), ankle],
            [0.044, (0.048, 0.052), 0.034, 0.03], skin)
    # Road shoe upper on the item's sole (top at z 0.012): a heel cup round the ankle, a low pointed toe.
    x = side * 0.089
    capsule([(x, 0.05, 0.062), (x, -0.02, 0.052), (x, -0.11, 0.04), (x, -0.19, 0.03)],
            [(0.042, 0.05), (0.045, 0.04), (0.042, 0.028), (0.026, 0.017)], shoes, ref=(1, 0, 0))
    capsule([(x, 0.045, 0.07), ankle], [0.038, 0.034], shoes)  # collar
    # Arm: a short jersey sleeve over the shoulder, a slim skin arm to a mitten hand with a thumb.
    shoulder = Vector((side * 0.174, 0.065, 1.446))
    down = Vector((side * math.cos(A_POSE), 0, -math.sin(A_POSE)))
    elbow, wrist = shoulder + down * 0.296, shoulder + down * 0.576
    capsule([shoulder, shoulder + down * 0.12, shoulder + down * 0.17], [0.056, 0.05, 0.048], jersey, reach=(0.2, 1.0))
    # Deltoid: bridges the chest to the sleeve over the shoulder joint, so the arm never shows a gap when it reaches
    capsule([(side * 0.1, 0.05, 1.39), (side * 0.15, 0.06, 1.425), shoulder + down * 0.05], [0.045, 0.054, 0.054],
            jersey)
    capsule([shoulder + down * 0.1, elbow - down * 0.1, elbow, wrist - down * 0.12, wrist],
            [0.042, 0.04, 0.033, 0.035, 0.026], skin)
    across = Vector((0, 1, 0))
    capsule([wrist, wrist + down * 0.05, wrist + down * 0.09], [(0.03, 0.016), (0.032, 0.016), (0.026, 0.014)], skin,
            ref=across)
    capsule([wrist + down * 0.02 - across * 0.02, wrist + down * 0.05 - across * 0.035], [0.011, 0.009], skin,
            sides=8)  # thumb
# Torso: shorts round the hips, then the jersey from the waist up over the chest to the shoulders.
# Ends that reach past a joint follow the wrong bone (the rig weights by distance), so they stay short: the shorts
# end between the thighs, the jersey's hem at the waist and its top inside the shoulders.
capsule([(0, 0.03, 0.87), (0, 0.03, 0.94), (0, 0.03, 1.02)], [(0.14, 0.1), (0.152, 0.106), (0.142, 0.1)], shorts,
        sides=16, reach=(0.35, 1.0))
# A slim athletic build: a narrow waist, the chest widening to the shoulder line, flatter front to back.
capsule([(0, 0.03, 1.0), (0, 0.03, 1.09), (0, 0.03, 1.2), (0, 0.04, 1.31), (0, 0.05, 1.4)],
        [(0.135, 0.095), (0.126, 0.09), (0.152, 0.104), (0.168, 0.104), (0.15, 0.084)], jersey, sides=16,
        reach=(0.2, 0.7))
capsule([(0, 0.045, 1.4), (0, 0.015, 1.5), (0, -0.005, 1.58)], [0.06, 0.05, 0.048], skin)  # neck
# Head, the size the items are built for: centre (0, -0.01, 1.64), half-widths 0.099, 0.11, 0.1155. Short hair on
# the faces above a line from the brow to the nape, so it can never poke through a helmet.
bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.11, location=(0, -0.01, 1.64))
head = finish(bpy.context.object, skin)
head.scale = (0.9, 1.0, 1.05)
head.data.materials.append(hair)
for poly in head.data.polygons:
    c = poly.center  # local: before the scale, centre at the origin
    poly.material_index = 1 if c.z > -0.6 * c.y else 0  # hairline: the brow in front, the ears, the nape
for x in (-1, 1):
    ico(0.02, (x * 0.094, 0.002, 1.618), skin, subdivisions=2, scale=(0.3, 0.7, 1.0))  # ear, inside the helmets
cone(0.016, 0.03, (0, -0.118, 1.628), skin, vertices=8, rotation=(math.pi / 2 + 0.3, 0, 0))  # nose
export("rider_body", folder=f"{out_dir}/../source")  # rigging input only, kept out of the game

# Rider items, placed where they are worn on the rider_body in its rest pose; the app attaches them to the head and
# foot bones. Head: centre (0, -0.01, 1.64), half-widths 0.10 (x), 0.11 (y), 0.115 (z); the face looks to -Y.
items = f"{out_dir}/../rider"
cap_blue = material("cap", (0.15, 0.35, 0.75), "fabric")
wool = material("wool", (0.75, 0.55, 0.20), "wool")


def dome(radius, location, mat, scale=(1, 1, 1), cut=0.0):
    """Upper part of an ico sphere, cut at `cut` (fraction of the radius above the centre)."""
    obj = ico(radius, location, mat, subdivisions=2, scale=scale)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < cut * radius], context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def helmet_shell(centre, radii, tilt, mats, taper=0.0, vents=(), band=None, depth=0.018, rings=12, sides=32,
                 reach=0.1):
    """A helmet shell: an ellipsoid (radii x, y, z) whose crown axis leans back by `tilt` radians, so its rim (the
    ring `reach` below the equator) runs from the brow down to the nape. The grid's meridians fan out from the crown,
    like a helmet's vents. vents and band test (e, a): e from 0 at the crown to the rim, a from 0 at the front (-Y),
    pi/2 on the rider's left (+X), +-pi at the back. taper narrows the back into a teardrop. Vents sink `depth` to a
    padding floor and every edge between the shell and a vent or the rim gets a wall, so the shell shows its
    thickness. mats: (shell, padding, band)."""
    turn = Matrix.Rotation(-tilt, 3, "X")
    e_max = math.pi / 2 + reach
    verts = []  # outer at 2k, inner at 2k + 1
    for i in range(rings + 1):
        e = e_max * i / rings
        for j in range(1 if i == 0 else sides):
            a = math.tau * j / sides
            d = Vector((math.sin(e) * math.sin(a), -math.sin(e) * math.cos(a), math.cos(e)))
            back = max(0.0, d.y)
            r = Vector((radii[0] * (1 - taper * back), radii[1] * (1 + 0.5 * taper * back), radii[2] * (1 - 0.4 * taper * back)))
            p = Vector((d.x * r.x, d.y * r.y, d.z * r.z))
            n = Vector((d.x / r.x, d.y / r.y, d.z / r.z)).normalized()
            verts += [Vector(centre) + turn @ p, Vector(centre) + turn @ (p - n * depth)]

    def vid(i, j):
        return 0 if i == 0 else 1 + (i - 1) * sides + j % sides

    faces, kinds = [], []
    for i in range(rings):
        for j in range(sides):
            quad = [vid(i, j), vid(i + 1, j), vid(i + 1, j + 1), vid(i, j + 1)]
            quad = [v for k, v in enumerate(quad) if v not in quad[:k]]  # the crown: triangles
            e, a = e_max * (i + 0.5) / rings, math.tau * (j + 0.5) / sides
            a = a - math.tau if a > math.pi else a
            faces.append(quad)
            kinds.append("vent" if any(v(e, a) for v in vents) else "band" if band and band(e, a) else "shell")
    edges = {}
    for f, quad in enumerate(faces):
        for x, y in zip(quad, quad[1:] + quad[:1]):
            edges.setdefault(frozenset((x, y)), []).append((f, x, y))
    out_faces, out_mats = [], []
    material_of = {"shell": 0, "vent": 1, "band": 2}
    for quad, kind in zip(faces, kinds):
        out_faces.append([2 * v + (1 if kind == "vent" else 0) for v in quad])
        out_mats.append(material_of[kind])
    for users in edges.values():
        outer = [(f, x, y) for f, x, y in users if kinds[f] != "vent"]
        if len(outer) == 1:  # the rim, or the lip of a vent
            f, x, y = outer[0]
            out_faces.append([2 * y, 2 * x, 2 * x + 1, 2 * y + 1])
            out_mats.append(0)
    data = bpy.data.meshes.new("part")
    data.from_pydata([tuple(v) for v in verts], [], out_faces)
    obj = bpy.data.objects.new("part", data)
    bpy.context.collection.objects.link(obj)
    for mat in mats:
        obj.data.materials.append(mat)
    for poly, m in zip(obj.data.polygons, out_mats):
        poly.material_index = m
    uv_layer(obj)
    bm = bmesh.new()  # drop the inner points no face uses
    bm.from_mesh(obj.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def strap(points, mat):
    """A thin flat webbing strap through the points."""
    for a, b in zip(points, points[1:]):
        strut(a, b, 0.0035, mat, vertices=4)


padding = material("padding", (0.012, 0.012, 0.014), "vents")  # colours are linear, as glTF stores them
webbing = material("webbing", (0.006, 0.006, 0.007), "fabric")
helmet_black = material("helmet_black", (0.014, 0.014, 0.017), "shell")
helmet_white = material("helmet_white", (0.92, 0.92, 0.90), "shell")
helmet_band = material("helmet_band", (0.03, 0.06, 0.32), "carbon")
HEAD = (0, -0.01, 1.64)


def straps(front_y, back_y, rim):
    """Webbing from the rim in front of and behind each ear to a divider below it, then under the chin."""
    for x in (-1, 1):
        under = (x * 0.09, -0.005, 1.56)
        strap([(x * 0.104, front_y, rim(front_y) - 0.005), under, (x * 0.05, -0.08, 1.515), (0, -0.09, 1.51)], webbing)
        strap([(x * 0.1, back_y, rim(back_y) - 0.005), under], webbing)


def vent(a0, e0, e1, width):
    return lambda e, a: e0 < e < e1 and abs(a - a0) < width


# Classic road helmet (cycle-refs/helmet-classic): a long teardrop shell with deep vent channels fanning back from
# the brow over the crown, matt black, a solid spine down the middle.
TILT = 0.3  # radians the crown leans back: the rim drops about 0.3 m per metre from brow to nape
classic_vents = [vent(s * a, e0, e1, w) for s in (1, -1) for a, e0, e1, w in
                 ((0.2, 0.62, 1.4, 0.09), (0.55, 0.7, 1.45, 0.1), (0.95, 0.85, 1.4, 0.1),
                  (math.pi - 0.22, 0.6, 1.3, 0.1), (math.pi - 0.62, 0.75, 1.35, 0.11))]
helmet_shell((0, 0.012, 1.652), (0.118, 0.158, 0.13), TILT, (helmet_black, padding, helmet_black), taper=0.14,
             vents=classic_vents)
straps(-0.035, 0.07, lambda y: 1.652 - TILT * (y - 0.012) - 0.02)
export("helmet_road", folder=items)

# Aero road helmet (cycle-refs/helmet-aero): a smooth closed teardrop, white with a blue band sweeping back along
# each side, two front ports and one rear port per side.
aero_vents = [vent(s * a, e0, e1, w) for s in (1, -1) for a, e0, e1, w in
              ((0.35, 1.15, 1.45, 0.11), (0.75, 1.05, 1.4, 0.09), (2.25, 1.0, 1.3, 0.12))]
helmet_shell((0, 0.02, 1.65), (0.119, 0.17, 0.128), TILT, (helmet_white, padding, helmet_band), taper=0.3,
             vents=aero_vents, band=lambda e, a: 0.95 < e < 1.35 and 0.9 < abs(a) < 2.6)
straps(-0.045, 0.08, lambda y: 1.65 - TILT * (y - 0.02) - 0.02)
export("helmet_aero", folder=items)
def brim(radius, centre_y, half_angle, width, z, mat, pitch=0.0, columns=12):
    """A peak round the front of a cap: an arc `radius` from the head axis, `width` deep at the front and tapering to
    nothing at the ends, tipped up by `pitch` radians about its inner front edge. Double sided in the game."""
    verts, faces = [], []
    for i in range(columns + 1):
        a = half_angle * (2 * i / columns - 1)
        w = width * math.cos(a / half_angle * math.pi / 2) ** 0.5
        for r, dz in ((radius, 0.0), (radius + w, -0.15 * w)):  # the outer edge droops a little
            verts.append(Vector((r * math.sin(a), centre_y - r * math.cos(a), z + dz)))
    pivot = Vector((0, centre_y - radius, z))
    turn = Matrix.Rotation(-pitch, 3, "X")  # positive pitch lifts the front
    verts = [tuple(pivot + turn @ (v - pivot)) for v in verts]
    faces = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(columns)]
    return mesh(verts, faces, mat, recalc=False)


# Urban helmet: a round skate-style shell in blue with a dark peak.
helmet_shell((0, 0.0, 1.648), (0.122, 0.135, 0.132), 0.12, (cap_blue, padding, cap_blue), reach=0.12, rings=10)
brim(0.12, 0.0, 0.75, 0.045, 1.672, dark, pitch=-0.15)
export("helmet_urban", folder=items)
# Cycling cap: thin blue cotton over the crown, its short peak flipped up as cyclists wear it.
helmet_shell((0, -0.008, 1.652), (0.105, 0.12, 0.112), 0.15, (cap_blue, cap_blue, cap_blue), depth=0.004, reach=0.0,
             rings=8, sides=24)
brim(0.118, -0.008, 0.7, 0.045, 1.668, cap_blue, pitch=1.0)
export("cap", folder=items)
# Beanie: knitted wool pulled down over the ears, a folded band and a pom-pom.
BEANIE_TILT = 0.25
helmet_shell((0, -0.006, 1.646), (0.113, 0.122, 0.129), BEANIE_TILT, (wool, wool, wool), depth=0.008, reach=0.16, rings=8,
             sides=24)
band = torus(0.113, 0.012, Vector((0, -0.006, 1.646)) + Matrix.Rotation(-BEANIE_TILT, 3, "X") @ Vector((0, 0, -0.014)),
             wool, (-BEANIE_TILT, 0, 0), 24, 6)  # the folded cuff, along the tilted rim
band.scale = (1.0, 1.08, 1.5)
ico(0.03, (0, -0.006, 1.775), wool, subdivisions=2)  # pom-pom
export("beanie", folder=items)
lens_mirror = material("lens_mirror", (1.0, 1.0, 1.0), "lens", "box")  # the cell paints the pink-orange mirror
lens_smoke = material("lens_smoke", (0.08, 0.07, 0.07), "lens", "box")
frame_clear = material("frame_clear", (0.62, 0.66, 0.70), "shell")
frame_black = material("frame_black", (0.01, 0.01, 0.012), "rubber")


def wrap_band(radius, centre_y, half_angle, bottom, top, mat, columns=16, rows=3):
    """A band curved round the face: columns across `half_angle` either side of the front, from bottom(x) to top(x)
    in height. Double sided in the game, so one surface is enough."""
    verts, faces = [], []
    for i in range(columns + 1):
        a = half_angle * (2 * i / columns - 1)
        x, y = radius * math.sin(a), centre_y - radius * math.cos(a)
        for k in range(rows + 1):
            verts.append((x, y, bottom(x) + (top(x) - bottom(x)) * k / rows))
    for i in range(columns):
        for k in range(rows):
            n = rows + 1
            faces.append((i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1))
    return mesh(verts, faces, mat, recalc=False)


def arms(front_x, front_y, z):
    """Black temple arms from the lens ends back over the ears, tipping down behind them."""
    for x in (-1, 1):
        strut((x * front_x, front_y, z), (x * 0.104, 0.02, z - 0.004), 0.0035, frame_black, vertices=4)
        strut((x * 0.104, 0.02, z - 0.004), (x * 0.1, 0.05, z - 0.03), 0.0035, frame_black, vertices=4)


# Sport glasses (cycle-refs/sunglasse): one shield lens wrapped round the face with a nose cut-out, a clear brow
# frame and black arms. Head front at eye height is y -0.12.
SHIELD = dict(radius=0.125, centre_y=-0.005, half_angle=0.95)
wrap_band(**SHIELD, bottom=lambda x: 1.612 + 0.024 * math.exp(-(x / 0.02) ** 2), top=lambda x: 1.668 - 0.1 * x * x,
          mat=lens_mirror, rows=4)
wrap_band(radius=0.127, centre_y=-0.005, half_angle=0.97, bottom=lambda x: 1.664 - 0.1 * x * x,
          top=lambda x: 1.676 - 0.1 * x * x, mat=frame_clear, rows=1)
arms(0.101, -0.08, 1.668)
export("glasses_sport", folder=items)
# Round glasses: two round smoked lenses in thin black rims, a bridge and black arms.
for x in (-0.036, 0.036):
    cylinder(0.022, 0.003, (x, -0.128, 1.648), lens_smoke, vertices=16, rotation=(math.pi / 2, 0, 0))
    torus(0.023, 0.0025, (x, -0.128, 1.648), frame_black, (math.pi / 2, 0, 0), 16, 4)
strut((-0.014, -0.128, 1.654), (0.014, -0.128, 1.654), 0.0025, frame_black, vertices=4)  # bridge
for x in (-1, 1):  # hinges back to the arms
    strut((x * 0.058, -0.128, 1.652), (x * 0.098, -0.105, 1.656), 0.0025, frame_black, vertices=4)
arms(0.098, -0.105, 1.656)
export("glasses_round", folder=items)
sole_carbon = material("sole_carbon", (0.03, 0.03, 0.035), "carbon", "box")
heel_rubber = material("heel_rubber", (0.015, 0.015, 0.017), "rubber")
cleat_grey = material("cleat_grey", (0.06, 0.065, 0.07), "shell")


def slab(outline, z0, z1, mat):
    """The outline (x, y points, counter-clockwise seen from above) extruded from z0 up to z1."""
    n = len(outline)
    verts = [(x, y, z0) for x, y in outline] + [(x, y, z1) for x, y in outline]
    faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]  # bottom faces down, top up
    faces += [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    return mesh(verts, faces, mat)


def sole_outline(x, points=24):
    """A road shoe sole round the body's shoe (y -0.205 toe to 0.065 heel): rounded heel, a toe that narrows."""
    out = []
    for k in range(points):
        a = math.tau * k / points
        c, s = math.cos(a), math.sin(a)
        toe = max(0.0, -s)
        out.append((x + 0.05 * (1 - 0.3 * toe) * math.copysign(abs(c) ** 0.7, c),
                    -0.07 + 0.138 * math.copysign(abs(s) ** 0.85, s)))
    return out


# Shoe soles (cycle-refs/shoe): a carbon sole with a raised edge round the body's shoe upper, a rubber heel pad and a
# three-bolt road cleat under the ball of the foot. The white upper is the body's shoes surface.
for name, side in (("Left", 1), ("Right", -1)):  # mesh2motion's _l bones are on +X
    before = set(bpy.data.objects)
    x = side * 0.089
    slab(sole_outline(x), -0.002, 0.012, sole_carbon)
    slab([(x + 0.03 * math.cos(math.tau * k / 10), 0.042 + 0.022 * math.sin(math.tau * k / 10)) for k in range(10)],
         -0.008, -0.002, heel_rubber)  # heel pad
    slab([(x, -0.165), (x - 0.034, -0.095), (x + 0.034, -0.095)], -0.012, -0.002, cleat_grey)  # cleat, point forward
    group(before, name, (0, 0, 0))
export_nodes("shoes", folder=items)
