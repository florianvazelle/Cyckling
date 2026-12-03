# Design

## Context

- **Build pipeline** (all Blender, scripted): `tools/make_models.py` builds the rider body (`assets/source/rider_body.glb`, on mesh2motion's joint positions in an A-pose), the head items, glasses and shoe soles (`assets/rider/*.glb`, modelled where they sit on the body at rest) and `bike_generic.glb`. `tools/rig_rider.py` rigs the body with distance-based weights, and `tools/make_rider_anims.py` bakes the IK clips on the generic bike's markers into `assets/models/rider.glb`.
- **Rider and bike parts go through `finish(obj, material)` and `group()`**, which force flat shading and one Principled colour material per part. World parts go through the atlas path instead (smooth, weighted normals, AO in `COLOR_0`, shared `solid`/`foliage` slots).
- **`RiderRig`** (`scenes/rider_rig.gd`) fits the rider by the bike's `Saddle` and `Crank` positions, spins `Crank` and the wheels, attaches items with `BoneAttachment3D` on `head`, `foot_l` and `foot_r`, and recolours by material name (`jersey`, `shorts`, `shoes`, `skin` on the body, `frame` on the bike). `set_color` duplicates the material per rider. A pattern currently replaces `albedo_texture` with a triplanar gradient.
- The shoe upper is the body's `shoes` surface (skinned). The `shoes` item holds only rigid soles and cleats on the foot bones.
- No catalogue bikes are bundled: the generic bike is the only bike.
- Lighting comes from `world-visual-overhaul`: reflections are off and the radiance size is 32, so metallic or mirror materials look flat.

## Goals / Non-Goals

**Goals:**
- The same cheap look as the world: richness from silhouette, smooth normals, baked AO and one grey detail texture, with no normal maps.
- No change to the rig, the clips' logic, `RiderRig`'s item and fit code, or the look file.

**Non-Goals:**
- A rider LOD or impostor. The rider is always near the camera.
- Cloth simulation, separate jersey meshes or shape keys.
- Changing joint positions, bike geometry that the fit uses, or wheel size.

## Decisions

**1. Named, tintable materials per surface, with one shared grey detail texture.**
- Each recolourable or fixed surface stays its own material by name: `jersey`, `shorts`, `shoes`, `skin`, `frame`, plus fixed ones (`helmet_shell`, `helmet_band`, `lens`, `strap`, `sole`, `rubber`, `metal`, `bar_tape`).
- Every one samples `assets/textures/rider_detail.png` (512², painted in `tools/make_textures.py`): mid-grey cells for fabric weave, carbon weave, vent mesh, rubber, skin, plain, and the jersey hoops and stripe cells. A gradient cell gives the lens a pink-to-orange "mirror" look without depending on reflections.
- The material's `albedo_color` is the tint, so `set_color` keeps working unchanged in spirit: it still duplicates and sets `albedo_color`. Fixed colourways are just the default `albedo_color` from Blender.
- Baked AO goes to `COLOR_0`, and the rider materials use vertex colour as albedo. `RiderRig` sets `vertex_color_use_as_albedo` when it loads the rider, bike and items, rather than relying on the glTF importer's default.
- Alternative rejected: moving the rider onto the world atlas and the shared `solid` material. Recolouring would need a tint mask or per-instance uniforms, and a shared material would recolour the rival and every tree with it.

**2. Jersey patterns are cells, picked by UV offset.**
- The jersey UVs map into the plain cell. The hoops and stripe cells sit next to it in the same row, so a pattern is `uv1_offset` by one or two cell widths on the duplicated material.
- A texture can only darken the tint, so dark colours (value < 0.5) use `_light` variants of the cells, three rows down: light bands on a 0.55 base, with the tint divided by 0.55 so the jersey keeps its colour.
- `_pattern()` and the triplanar setting are removed. The pattern then keeps the fabric weave, and hoops follow the torso instead of world space.

**3. The body keeps the joint table.**
- The new body is modelled smooth (subdivided low-poly cage, then applied) around the same joint constants that `make_models.py` uses today (hips, knees, ankles, balls, shoulders, elbows, wrists, neck, head centre). Hands become mitten hands with a thumb, since finger bones stay dropped.
- `make_rider_anims.py` runs unchanged. Clip time, crank phase and the `UPPER_BODY` bone list stay valid.
- `rig_rider.py` changes one rule: a vertex's distance to a bone is doubled when the vertex lies before the bone's head. With plain nearest-bone weights, hip-width vertices sat nearer the thigh heads than the pelvis bone down the middle (and shoulder vertices nearer the upper arms), so the jersey hem and shoulders swung with the legs and arms; the old body showed this as a jersey "pillar" behind the shoulders. Capsule ends that reach past a joint are also kept short for the same reason.
- Alternative rejected: new proportions with moved joints. That would need the IK targets and the fit retuned and the clips re-checked, with no visible gain from behind.

**4. Shoes stay split.**
- The upper stays on the body's skinned `shoes` surface so it bends with the foot and keeps its recolour. The item becomes the rigid part: a carbon sole, a heel pad and a cleat. This keeps the `shoes` item's `Left` and `Right` nodes and `RiderRig.wear` as they are.

**5. The bike keeps its markers and fit geometry.**
- `BB` (0, 0, 0.33), `Saddle` (0, 0.13, 0.945), `Bars` (0, -0.5, 0.95), wheel centres and the 0.335 m wheel radius stay where they are. The frame, fork, bars, saddle, crank and wheels are re-modelled around them: aero-shaped tubes, deep rims with fewer, bladed spokes, and integrated bars and stem.
- `Frame` keeps the `frame` material, so the bike colour still tints it. Fixed parts use `metal`, `rubber` and `bar_tape`.

**6. Smooth shading on the rider and bike path.**
- `finish()` and `group()` for material parts set smooth shading with weighted normals, and keep edges sharper than `SHARP` crisp, the same rule the world uses. The AO bake runs on the rider, items and bike before export.

**7. Item shapes from the references, without branding.**
- Head reference: the classic helmet (`cycle-refs/helmet-classic`) is long, with 6–8 deep vent channels, a matt black shell and straps. The aero helmet (`helmet-aero`) is a closed shell with 2–3 side ports, white with a blue band over the top and sides. The sport glasses (`sunglasse`) are a single shield lens over a clear frame, with black arms.
- Items without references (`helmet_urban`, `cap`, `beanie`, `glasses_round`) keep their current shape and colour, rebuilt in the same finish.
- No logo, wordmark or brand-identifiable graphic is modelled or painted.

**8. Triangle budgets.**
- Added to `tests/test_models.gd`: rider body ≤ 6 000, each head item ≤ 1 500, each pair of glasses ≤ 800, shoes ≤ 1 000 (pair), generic bike ≤ 6 000. They are a starting point, tuned in the first build task if a silhouette needs more. `tests/test_bikes.gd` had its own 3 000-triangle cap for the old flat-shaded bike; it now reads this budget, so there is one number.

## Risks / Trade-offs

- [Distance-based weights on a denser, smoother mesh may pinch at the hips and shoulders while pedalling.] → Check the pedal and standing clips in a close-up screenshot sequence, and if they pinch, add a few edge loops at the joints before touching the weights.
- [Removing the triplanar pattern changes how existing looks with hoops or stripe appear.] → That is wanted (the pattern follows the body). Look ids are unchanged, so saved looks still load.
- [Extra draw calls: about 10 material surfaces per rider instead of about 6.] → At most two riders, and the materials share one texture. Check with `just bench low` that the Low budget still holds.
- [The importer may not keep material names or vertex colours as expected.] → `test_items_follow_head_and_feet`, `test_generic_bike` and a new test on surface names catch it.

## Migration Plan

- Re-export everything with the scripts, then run `godot --headless --import` before the tests (see the project's Godot gotchas).
- Rollback: the previous GLBs are regenerated from the previous `make_models.py`, and no save format changes.
- Apply after `world-visual-overhaul` task 10.1, so the sign-off screenshots use the final shadows.
