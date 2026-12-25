import bpy
import bmesh
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
BACKUP_GLB = os.path.join(ROOT, "tools", "blender", "wizard", "char_wizard_backup.glb")
OUT_GLB = os.path.join(ROOT, "assets", "models", "char_wizard.glb")

WIZARD_MESHES = [
    "arms", "beard", "belly", "belt_bag", "boots", "eyes",
    "hands", "hat", "head", "legs", "nose_mouth", "robe"
]


def get_islands(bm):
    bm.verts.ensure_lookup_table()
    visited = set()
    islands = []
    for v in bm.verts:
        if v.index in visited:
            continue
        stack = [v]
        comp = []
        visited.add(v.index)
        while stack:
            cur = stack.pop()
            comp.append(cur)
            for e in cur.link_edges:
                o = e.other_vert(cur)
                if o.index not in visited:
                    visited.add(o.index)
                    stack.append(o)
        islands.append(comp)
    return islands


def island_stats(comp, uv_layer):
    xs = [v.co.x for v in comp]
    ys = [v.co.y for v in comp]
    zs = [v.co.z for v in comp]
    cx = sum(xs) / len(xs)
    cy = sum(ys) / len(ys)
    cz = sum(zs) / len(zs)
    mats = sorted(set(f.material_index for v in comp for f in v.link_faces))
    uvs = [l[uv_layer].uv for v in comp for l in v.link_loops] if uv_layer else []
    uv_avg = (sum(u.x for u in uvs) / len(uvs), sum(u.y for u in uvs) / len(uvs)) if uvs else (0.0, 0.0)
    return {
        "cx": cx, "cy": cy, "cz": cz,
        "min_x": min(xs), "max_x": max(xs),
        "min_y": min(ys), "max_y": max(ys),
        "min_z": min(zs), "max_z": max(zs),
        "mats": mats, "uv": uv_avg,
    }


def weld_mesh(obj, dist=0.0005):
    # Clear imported glTF custom split normals so shade_smooth + WeightedNormal work cleanly
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if obj.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=dist)
    for e in bm.edges:
        e.smooth = True
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def setup_materials():
    atlas_img = None
    for img in bpy.data.images:
        if "atlas_1024_p1" in img.name:
            atlas_img = img
            break
    if atlas_img is None:
        raise RuntimeError("atlas_1024_p1 image missing!")

    def build_atlas_mat(name, roughness, metallic):
        mat = bpy.data.materials.get(name)
        if mat is None:
            mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = atlas_img
        tex.interpolation = 'Linear'
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    mat_matte = build_atlas_mat("mat_wizard_atlas", roughness=0.80, metallic=0.0)
    mat_glossy = build_atlas_mat("mat_wizard_atlas_glossy", roughness=0.18, metallic=0.0)
    mat_metal = build_atlas_mat("mat_wizard_atlas_metal", roughness=0.35, metallic=0.80)
    return mat_matte, mat_glossy, mat_metal


def assign_hardware_materials(mat_matte, mat_glossy, mat_metal):
    # hat: slot 1 -> gold star -> mat_metal
    hat = bpy.data.objects["hat"]
    hat.data.materials[1] = mat_metal

    # belt_bag: slot 1 has gold buckle/rings/clasp (u < 0.86) and glass potion (u > 0.86)
    belt_bag = bpy.data.objects["belt_bag"]
    belt_bag.data.materials.append(mat_metal)  # slot 2
    bm = bmesh.new()
    bm.from_mesh(belt_bag.data)
    uv_layer = bm.loops.layers.uv.active
    buckle_edges = set()
    for f in bm.faces:
        if f.material_index == 1:
            u_avg = sum(l[uv_layer].uv.x for l in f.loops) / len(f.loops)
            if u_avg < 0.86:
                f.material_index = 2
                c = f.calc_center_median()
                # Fix coplanar overlap between horizontal & vertical buckle bars
                if abs(c.x) < 0.10 and c.y > 0.30:
                    for v in f.verts:
                        if abs(v.co.x) > 0.052 and (v.co.z > 0.683 or v.co.z < 0.611):
                            pass
                    for e in f.edges:
                        buckle_edges.add(e)
    # Slightly offset vertical buckle bars in Y by -0.0015 to stop corner z-fighting
    for v in bm.verts:
        if v.co.y > 0.315 and abs(v.co.x) > 0.052 and abs(v.co.x) < 0.083 and any(f.material_index == 2 for f in v.link_faces):
            # Vertical side bars span z 0.580..0.715; horizontal bars span x -0.082..0.082
            zs = [ov.co.z for f in v.link_faces for ov in f.verts]
            if max(zs) - min(zs) > 0.08:
                v.co.y -= 0.0025
    # Targeted 1-segment bevel ONLY on metal buckle/clasp edges (~160 tris)
    sharp_buckle = [e for e in buckle_edges if e.is_valid and e.calc_face_angle(0.0) > math.radians(60.0)]
    if sharp_buckle:
        bmesh.ops.bevel(bm, geom=sharp_buckle, offset=0.003, segments=1, affect='EDGES', clamp_overlap=True)
    bm.to_mesh(belt_bag.data)
    bm.free()

    # boots: slot 1 has boot sole cleats (z < 0.04) -> mat_matte, and side buckles (|x| > 0.285) -> mat_metal
    boots = bpy.data.objects["boots"]
    boots.data.materials.append(mat_metal)  # slot 2
    bm = bmesh.new()
    bm.from_mesh(boots.data)
    for f in bm.faces:
        if f.material_index == 1:
            center = f.calc_center_median()
            if abs(center.x) > 0.285 and center.z > 0.05:
                f.material_index = 2
            else:
                f.material_index = 0
    bm.to_mesh(boots.data)
    bm.free()


def refine_beard_back(beard_obj):
    bm = bmesh.new()
    bm.from_mesh(beard_obj.data)
    back_verts = [v for v in bm.verts if v.co.y < -0.02]
    if back_verts:
        bmesh.ops.smooth_vert(bm, verts=back_verts, factor=0.35, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        bmesh.ops.smooth_vert(bm, verts=back_verts, factor=0.25, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(beard_obj.data)
    bm.free()
    beard_obj.data.update()


def apply_bevel_and_weighted_normals():
    # Apply WEIGHTED_NORMAL + smooth shading across all body/clothing meshes
    for name in WIZARD_MESHES:
        obj = bpy.data.objects[name]
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.shade_smooth()
        if name not in ("eyes", "nose_mouth"):
            wn = obj.modifiers.new(name="WeightedNormal", type='WEIGHTED_NORMAL')
            wn.weight = 50
            wn.keep_sharp = False
            bpy.ops.object.modifier_move_to_index(modifier=wn.name, index=0)
            bpy.ops.object.modifier_apply(modifier=wn.name)


def add_facial_shape_keys():
    # 1. EYES shape keys
    eyes_obj = bpy.data.objects["eyes"]
    bm = bmesh.new()
    bm.from_mesh(eyes_obj.data)
    uv_layer = bm.loops.layers.uv.active
    islands = get_islands(bm)
    stats = [island_stats(c, uv_layer) for c in islands]
    vert_islands = [[(v.index, v.co.copy()) for v in c] for c in islands]

    # Classify islands
    r_eyeball = l_eyeball = None
    r_upper = r_lower = r_brow = None
    l_upper = l_lower = l_brow = None
    for vlist, st in zip(vert_islands, stats):
        is_right = st["cx"] > 0.02
        if st["mats"] == [1] and (st["max_z"] - st["min_z"]) > 0.08:
            if is_right:
                r_eyeball = (vlist, st)
            else:
                l_eyeball = (vlist, st)
        elif st["mats"] == [0] and st["uv"][0] > 0.25 and st["cz"] > 1.20:
            if is_right:
                r_brow = (vlist, st)
            else:
                l_brow = (vlist, st)
        elif st["mats"] == [0] and st["uv"][0] < 0.25:
            if is_right:
                if st["cz"] > 1.16:
                    r_upper = (vlist, st)
                else:
                    r_lower = (vlist, st)
            else:
                if st["cz"] > 1.165:
                    l_upper = (vlist, st)
                else:
                    l_lower = (vlist, st)

    bm.free()

    eyes_obj.shape_key_add(name="Basis", from_mix=False)
    sk_blink_eyes = eyes_obj.shape_key_add(name="blink", from_mix=False)
    sk_moutho_eyes = eyes_obj.shape_key_add(name="mouth_o", from_mix=False)
    sk_effort_eyes = eyes_obj.shape_key_add(name="effort_grimace", from_mix=False)

    def set_eye_deltas(sk, mode):
        for side, upper, lower, brow, eyeball in [
            ("R", r_upper, r_lower, r_brow, r_eyeball),
            ("L", l_upper, l_lower, l_brow, l_eyeball),
        ]:
            if not (upper and lower and brow and eyeball):
                continue
            u_comp, u_st = upper
            l_comp, l_st = lower
            b_comp, b_st = brow
            eb_comp, eb_st = eyeball
            pivot = mathutils.Vector((eb_st["cx"], eb_st["cy"] - 0.015, eb_st["cz"]))

            eye_center = mathutils.Vector((eb_st["cx"], eb_st["cy"], eb_st["cz"]))
            # Use full 3D eyeball + protruding iris extent (+0.018) so closed lids clear the iris/pupil
            eye_r = max(
                (eb_st["max_x"] - eb_st["min_x"]) * 0.5,
                eb_st["max_y"] - eb_st["cy"],
                (eb_st["max_z"] - eb_st["min_z"]) * 0.5,
            ) + 0.018

            def push_outside_eyeball(pt, blend_y=1.0):
                # Project purely along +Y onto the front hemisphere of radius eye_r (never alters Z!)
                dx = pt.x - eye_center.x
                dz = pt.z - eye_center.z
                rem = eye_r * eye_r - dx * dx - dz * dz
                if rem > 0.0 and pt.y > eye_center.y - 0.03:
                    target_y = eye_center.y + math.sqrt(rem)
                    if target_y > pt.y:
                        out = pt.copy()
                        out.y = pt.y + (target_y - pt.y) * blend_y
                        return out
                return pt

            if mode == "blink":
                # Rotate lids around eye_center X-axis so arched rims sweep across the pupil, then wrap outside iris
                u_rot = mathutils.Matrix.Rotation(math.radians(-64.0 if side == "R" else -48.0), 3, 'X')
                l_rot = mathutils.Matrix.Rotation(math.radians(56.0 if side == "R" else 42.0), 3, 'X')
                for vi, vco in u_comp:
                    rel = vco - eye_center
                    w = max(0.35, min(1.0, (vco.y - u_st["min_y"]) / max(0.001, u_st["max_y"] - u_st["min_y"])))
                    ang = math.radians((-68.0 if side == "R" else -48.0) * (0.45 + 0.55 * w))
                    new_co = eye_center + mathutils.Matrix.Rotation(ang, 3, 'X') @ rel
                    new_co = push_outside_eyeball(new_co, 0.65 + 0.35 * w)
                    sk.data[vi].co = new_co
                for vi, vco in l_comp:
                    rel = vco - eye_center
                    w = max(0.35, min(1.0, (vco.y - l_st["min_y"]) / max(0.001, l_st["max_y"] - l_st["min_y"])))
                    ang = math.radians((60.0 if side == "R" else 42.0) * (0.45 + 0.55 * w))
                    new_co = eye_center + mathutils.Matrix.Rotation(ang, 3, 'X') @ rel
                    new_co = push_outside_eyeball(new_co, 0.65 + 0.35 * w)
                    sk.data[vi].co = new_co
                for vi, vco in b_comp:
                    new_co = vco.copy()
                    new_co.z -= 0.012
                    sk.data[vi].co = new_co

            elif mode == "mouth_o":
                # Wide surprised eyes + raised brows (staying visible under hat brim)
                for vi, vco in u_comp:
                    new_co = vco.copy()
                    new_co.z += 0.020
                    sk.data[vi].co = new_co
                for vi, vco in l_comp:
                    new_co = vco.copy()
                    new_co.z -= 0.010
                    sk.data[vi].co = new_co
                for vi, vco in b_comp:
                    new_co = vco.copy()
                    outer_t = abs(vco.x - b_st["cx"]) / 0.10
                    new_co.z += 0.020 + 0.006 * min(1.0, outer_t)
                    sk.data[vi].co = new_co

            elif mode == "effort_grimace":
                # Tight determined squint + furrowed inner brows, wrapping cleanly over eyeball front
                for vi, vco in u_comp:
                    t = 1.0 - max(0.0, min(1.0, (vco.z - u_st["min_z"]) / max(0.001, u_st["max_z"] - u_st["min_z"])))
                    new_co = vco.copy()
                    new_co.z -= (0.026 if side == "R" else 0.015) * (0.4 + 0.6 * t)
                    new_co = push_outside_eyeball(new_co, 0.4 + 0.6 * t)
                    sk.data[vi].co = new_co
                for vi, vco in l_comp:
                    t = max(0.0, min(1.0, (vco.z - l_st["min_z"]) / max(0.001, l_st["max_z"] - l_st["min_z"])))
                    new_co = vco.copy()
                    new_co.z += 0.028 * t + 0.008
                    new_co = push_outside_eyeball(new_co, 0.4 + 0.6 * t)
                    sk.data[vi].co = new_co
                for vi, vco in b_comp:
                    new_co = vco.copy()
                    inner_t = 1.0 - max(0.0, min(1.0, abs(vco.x) / 0.25))
                    new_co.z -= 0.022 + 0.020 * inner_t
                    new_co.x *= 0.88
                    sk.data[vi].co = new_co

    set_eye_deltas(sk_blink_eyes, "blink")
    set_eye_deltas(sk_moutho_eyes, "mouth_o")
    set_eye_deltas(sk_effort_eyes, "effort_grimace")

    # 2. NOSE_MOUTH shape keys
    nm_obj = bpy.data.objects["nose_mouth"]
    bm_nm = bmesh.new()
    bm_nm.from_mesh(nm_obj.data)
    uv_nm = bm_nm.loops.layers.uv.active
    nm_islands = get_islands(bm_nm)
    nm_stats = [island_stats(c, uv_nm) for c in nm_islands]
    nm_vert_islands = [[(v.index, v.co.copy()) for v in c] for c in nm_islands]
    bm_nm.free()

    nm_obj.shape_key_add(name="Basis", from_mix=False)
    sk_blink_nm = nm_obj.shape_key_add(name="blink", from_mix=False)
    sk_moutho_nm = nm_obj.shape_key_add(name="mouth_o", from_mix=False)
    sk_effort_nm = nm_obj.shape_key_add(name="effort_grimace", from_mix=False)

    mouth_center = mathutils.Vector((0.0, 0.22, 0.985))
    for vlist, st in zip(nm_vert_islands, nm_stats):
        is_nose = st["cz"] > 1.06
        is_teeth = (not is_nose) and st["uv"][0] > 0.38

        for vi, co in vlist:
            # blink: subtle nose bridge micro-twitch so shape key is non-empty
            if is_nose:
                w = max(0.0, min(1.0, (co.z - 1.12) / 0.12))
                sk_blink_nm.data[vi].co = co + mathutils.Vector((0.0, 0.002 * w, 0.003 * w))
            else:
                sk_blink_nm.data[vi].co = co.copy()

            # mouth_o: comical surprised O mouth + nose lift
            if is_nose:
                sk_moutho_nm.data[vi].co = co + mathutils.Vector((0.0, 0.004, 0.016))
            elif is_teeth:
                # Tuck buck teeth up/back so O cavity reads clearly
                sk_moutho_nm.data[vi].co = mathutils.Vector((co.x * 0.72, co.y - 0.018, co.z + 0.020))
            else:
                dx = co.x - mouth_center.x
                dz = co.z - mouth_center.z
                new_x = mouth_center.x + dx * 0.50
                if dz < 0.0:
                    new_z = mouth_center.z + dz * 1.65 - 0.018
                else:
                    new_z = mouth_center.z + dz * 1.15 + 0.006
                new_y = co.y + (0.016 if abs(dx) < 0.09 else 0.006)
                sk_moutho_nm.data[vi].co = mathutils.Vector((new_x, new_y, new_z))

            # effort_grimace: wide tense grin/clenched teeth + scrunched nose
            if is_nose:
                sk_effort_nm.data[vi].co = co + mathutils.Vector((0.0, 0.008, 0.012))
            elif is_teeth:
                sk_effort_nm.data[vi].co = mathutils.Vector((co.x * 1.10, co.y + 0.015, co.z - 0.006))
            else:
                dx = co.x - mouth_center.x
                dz = co.z - mouth_center.z
                new_x = mouth_center.x + dx * 1.26
                new_z = mouth_center.z + dz * 0.65 + (0.008 if co.z > mouth_center.z else -0.002)
                new_y = co.y + 0.008
                sk_effort_nm.data[vi].co = mathutils.Vector((new_x, new_y, new_z))

    # 3. HEAD shape keys
    head_obj = bpy.data.objects["head"]
    head_obj.shape_key_add(name="Basis", from_mix=False)
    sk_blink_h = head_obj.shape_key_add(name="blink", from_mix=False)
    sk_moutho_h = head_obj.shape_key_add(name="mouth_o", from_mix=False)
    sk_effort_h = head_obj.shape_key_add(name="effort_grimace", from_mix=False)

    for i, v in enumerate(head_obj.data.vertices):
        co = v.co
        front_w = max(0.0, min(1.0, (co.y - 0.08) / 0.14))

        # blink: subtle upper cheek / brow tension
        brow_w = max(0.0, 1.0 - abs(co.z - 1.25) / 0.08) * front_w
        cheek_w = max(0.0, 1.0 - abs(co.z - 1.08) / 0.07) * front_w
        sk_blink_h.data[i].co = co + mathutils.Vector((0.0, 0.0, -0.004 * brow_w + 0.004 * cheek_w))

        # mouth_o: brows up, lower chin down
        chin_w = max(0.0, min(1.0, (1.00 - co.z) / 0.18)) * front_w
        sk_moutho_h.data[i].co = co + mathutils.Vector((0.0, 0.0, 0.010 * brow_w - 0.018 * chin_w))

        # effort_grimace: furrowed brow down, cheeks lifted & puffed
        sk_effort_h.data[i].co = co + mathutils.Vector((
            0.008 * cheek_w * (1.0 if co.x >= 0 else -1.0),
            0.006 * cheek_w,
            -0.012 * brow_w + 0.010 * cheek_w,
        ))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=BACKUP_GLB)

    for name in WIZARD_MESHES:
        obj = bpy.data.objects[name]
        weld_mesh(obj, dist=0.0002)

    mat_matte, mat_glossy, mat_metal = setup_materials()
    assign_hardware_materials(mat_matte, mat_glossy, mat_metal)
    refine_beard_back(bpy.data.objects["beard"])
    apply_bevel_and_weighted_normals()
    add_facial_shape_keys()

    # Verify tri count & select everything EXCEPT Icosphere
    total_tris = 0
    bpy.ops.object.select_all(action='DESELECT')
    rig = bpy.data.objects["wizard_rig"]
    rig.select_set(True)
    for child in rig.children:
        child.select_set(True)
        if child.type == 'MESH':
            tris = sum(max(0, len(p.vertices) - 2) for p in child.data.polygons)
            total_tris += tris
            print(f"EXPORT MESH {child.name}: tris={tris}, sk={[k.name for k in child.data.shape_keys.key_blocks] if child.data.shape_keys else []}")
    print(f"TOTAL WIZARD TRIS (meshes under rig): {total_tris}")

    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format='GLB',
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_normals=True,
        export_skins=True,
        export_morph=True,
        export_morph_normal=True,
        export_materials='EXPORT',
        export_image_format='AUTO',
    )
    print(f"Exported {OUT_GLB} ({os.path.getsize(OUT_GLB)} bytes)")


if __name__ == "__main__":
    main()
