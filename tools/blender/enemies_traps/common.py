import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ATLAS_PATH = os.path.join(REPO_ROOT, "assets", "materials", "palette_atlas.png")
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")

# Exact UV centers for assets/materials/palette_atlas.png (512x512).
# Keep all UV islands within +-0.015 of target (u, v) to avoid mipmap bleeding.
PALETTE = {
    # Row 0: Ilha-Base
    "honey_wood_light": (0.125, 0.96875),
    "honey_wood": (0.125, 0.875),
    "honey_wood_dark": (0.125, 0.78125),
    "terracotta_light": (0.375, 0.96875),
    "terracotta": (0.375, 0.875),
    "terracotta_dark": (0.375, 0.78125),
    "cream_light": (0.625, 0.96875),
    "cream": (0.625, 0.875),
    "cream_dark": (0.625, 0.78125),
    "sky_gold_light": (0.875, 0.96875),
    "sky_gold": (0.875, 0.875),
    "sky_gold_dark": (0.875, 0.78125),
    # Row 1: Supermercado
    "mint_light": (0.125, 0.71875),
    "mint": (0.125, 0.625),
    "mint_dark": (0.125, 0.53125),
    "market_yellow_light": (0.375, 0.71875),
    "market_yellow": (0.375, 0.625),
    "market_yellow_dark": (0.375, 0.53125),
    "promo_red_light": (0.625, 0.71875),
    "promo_red": (0.625, 0.625),
    "promo_red_dark": (0.625, 0.53125),
    "cold_tile_light": (0.875, 0.71875),
    "cold_tile": (0.875, 0.625),
    "cold_tile_dark": (0.875, 0.53125),
    # Row 2: Arcano / Perigo
    "indigo_light": (0.125, 0.46875),
    "indigo": (0.125, 0.375),
    "indigo_dark": (0.125, 0.28125),
    "amber_light": (0.375, 0.46875),
    "amber": (0.375, 0.375),
    "amber_dark": (0.375, 0.28125),
    "acid_green_light": (0.625, 0.46875),
    "acid_green": (0.625, 0.375),
    "acid_green_dark": (0.625, 0.28125),
    "coral_light": (0.875, 0.46875),
    "coral": (0.875, 0.375),
    "coral_dark": (0.875, 0.28125),
    # Row 3: Jogador
    "player_blue_light": (0.125, 0.21875),
    "player_blue": (0.125, 0.125),
    "player_blue_dark": (0.125, 0.03125),
    "player_red_light": (0.375, 0.21875),
    "player_red": (0.375, 0.125),
    "player_red_dark": (0.375, 0.03125),
    "player_yellow_light": (0.625, 0.21875),
    "player_yellow": (0.625, 0.125),
    "player_yellow_dark": (0.625, 0.03125),
    "player_green_light": (0.875, 0.21875),
    "player_green": (0.875, 0.125),
    "player_green_dark": (0.875, 0.03125),
}


def reset_scene():
    scene = bpy.context.scene
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        bpy.data.meshes.remove(mesh, do_unlink=True)
    for arm in list(bpy.data.armatures):
        bpy.data.armatures.remove(arm, do_unlink=True)
    for mat in list(bpy.data.materials):
        bpy.data.materials.remove(mat, do_unlink=True)
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def _load_atlas():
    for img in bpy.data.images:
        if os.path.abspath(img.filepath) == os.path.abspath(ATLAS_PATH):
            return img
    img = bpy.data.images.load(ATLAS_PATH)
    img.colorspace_settings.name = "sRGB"
    return img


def get_or_create_materials():
    """Return dict with matte, metal, and emissive PBR materials bound to palette_atlas.png."""
    atlas = _load_atlas()
    mats = {}

    def make_mat(name, roughness, metallic, emission_strength=0.0):
        if name in bpy.data.materials:
            return bpy.data.materials[name]
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        links = mat.node_tree.links
        nodes.clear()

        out = nodes.new("ShaderNodeOutputMaterial")
        out.location = (300, 0)

        bsdf = nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.location = (0, 0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic

        tex = nodes.new("ShaderNodeTexImage")
        tex.location = (-320, 0)
        tex.image = atlas
        tex.interpolation = "Closest"
        tex.extension = "EXTEND"

        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if emission_strength > 0.0:
            links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emission_strength
        links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    mats["matte"] = make_mat("ToyMatte", roughness=0.82, metallic=0.0, emission_strength=0.0)
    mats["metal"] = make_mat("ToyMetal", roughness=0.35, metallic=0.80, emission_strength=0.0)
    mats["emissive"] = make_mat("ToyEmissive", roughness=0.45, metallic=0.0, emission_strength=1.5)
    return mats


def set_bm_uv(bm, uv_layer, faces, color_key):
    u, v = PALETTE[color_key]
    eps = 0.0025
    for f in faces:
        n = len(f.loops)
        for i, loop in enumerate(f.loops):
            ang = (2.0 * math.pi * i) / max(n, 3)
            loop[uv_layer].uv = (u + eps * math.cos(ang), v + eps * math.sin(ang))


def new_bmesh_object(name, mats):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mats["matte"])
    obj.data.materials.append(mats["metal"])
    obj.data.materials.append(mats["emissive"])
    return obj


def finalize_bmesh(obj, bm, bevel_width=0.0, bevel_segments=2, weighted_normal=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()

    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.shade_smooth()

    if bevel_width > 0.0:
        bev = obj.modifiers.new("Bevel", "BEVEL")
        bev.width = bevel_width
        bev.segments = bevel_segments
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(32.0)
        bev.harden_normals = False
        bpy.ops.object.modifier_apply(modifier=bev.name)

    if weighted_normal:
        wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
        wn.keep_sharp = True
        bpy.ops.object.modifier_apply(modifier=wn.name)

    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.select_set(False)


def add_box(bm, uv_layer, size, center=(0, 0, 0), rot=(0, 0, 0), color="cream", mat_idx=0, subdiv=0, bevel=0.0, bevel_segs=2):
    before = set(bm.faces)
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    scale_mat = Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    rot_mat = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_mat = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=trans_mat @ rot_mat @ scale_mat, verts=verts)

    if bevel > 0.0:
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=bevel_segs, profile=0.5, affect="EDGES", clamp_overlap=True)
    if subdiv > 0:
        new_faces = [f for f in bm.faces if f not in before]
        edges = list({e for f in new_faces for e in f.edges})
        bmesh.ops.subdivide_edges(bm, edges=edges, cuts=subdiv, use_grid_fill=True)
    faces = [f for f in bm.faces if f not in before]
    for f in faces:
        f.material_index = mat_idx
        f.smooth = True
    set_bm_uv(bm, uv_layer, faces, color)
    return faces


def add_uv_sphere(bm, uv_layer, radius, center=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0),
                  color="cream", mat_idx=0, u_segs=14, v_segs=10):
    ret = bmesh.ops.create_uvsphere(bm, u_segments=u_segs, v_segments=v_segs, radius=radius)
    verts = ret["verts"]
    scale_mat = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    rot_mat = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_mat = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=trans_mat @ rot_mat @ scale_mat, verts=verts)
    faces = list({f for v in verts for f in v.link_faces})
    for f in faces:
        f.material_index = mat_idx
        f.smooth = True
    set_bm_uv(bm, uv_layer, faces, color)
    return faces


def add_cone(bm, uv_layer, r1, r2, depth, center=(0, 0, 0), rot=(0, 0, 0),
             color="cream", mat_idx=0, segs=14, cap_ends=True, bevel_caps=0.0):
    before = set(bm.faces)
    ret = bmesh.ops.create_cone(
        bm, cap_ends=cap_ends, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth
    )
    verts = ret["verts"]
    rot_mat = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_mat = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=trans_mat @ rot_mat, verts=verts)
    if bevel_caps > 0.0 and cap_ends:
        cap_edges = [
            e for f in bm.faces if f not in before and len(f.verts) > 4 for e in f.edges
        ]
        if cap_edges:
            bmesh.ops.bevel(
                bm, geom=cap_edges, offset=bevel_caps, segments=2, profile=0.5, affect="EDGES", clamp_overlap=True
            )
    faces = [f for f in bm.faces if f not in before]
    for f in faces:
        f.material_index = mat_idx
        f.smooth = True
    set_bm_uv(bm, uv_layer, faces, color)
    return faces


def add_capsule_limb(bm, uv_layer, p0, p1, r0, r1, color="cream", mat_idx=0, segs=12, rings=2):
    """Build a smooth rounded tapered limb between p0 and p1, as one skin with no faces hidden inside.

    rings: how many bands round off each end.
    """
    v0 = Vector(p0)
    v1 = Vector(p1)
    axis = (v1 - v0).normalized()
    points = []
    radii = []
    # A tip of its own width instead of a pole keeps every ring at the same number of points.
    for i in range(rings + 1):
        ang = math.radians(8) + (math.radians(90) - math.radians(8)) * i / rings
        points.append(v0 - axis * (math.cos(ang) * r0))
        radii.append(math.sin(ang) * r0)
    for i in range(rings, -1, -1):
        ang = math.radians(8) + (math.radians(90) - math.radians(8)) * i / rings
        points.append(v1 + axis * (math.cos(ang) * r1))
        radii.append(math.sin(ang) * r1)
    return add_tube_along_points(bm, uv_layer, points, radii, color=color, mat_idx=mat_idx, segs=segs)


def smooth_path(points, *values, steps=3):
    """Catmull-Rom through points, and the same through each list of per-point values.

    Returns [points, *values] with steps pieces between two of the given points.
    """
    rows = [[*p, *[v[i] for v in values]] for i, p in enumerate(points)]
    last = len(rows) - 1
    out = []
    for i in range(last):
        before, here, there, after = (rows[max(i - 1, 0)], rows[i], rows[i + 1], rows[min(i + 2, last)])
        for step in range(steps):
            t = step / steps
            out.append([
                0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
                for a, b, c, d in zip(before, here, there, after)
            ])
    out.append(rows[last])
    return [[row[:3] for row in out]] + [[row[3 + i] for row in out] for i in range(len(values))]


def add_torus(bm, uv_layer, major_r, minor_r, center=(0, 0, 0), rot=(0, 0, 0),
              color="cream", mat_idx=0, major_segs=24, minor_segs=10):
    rings = []
    rot_mat = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_mat = Matrix.Translation(Vector(center))
    xform = trans_mat @ rot_mat
    for i in range(major_segs):
        theta = (2.0 * math.pi * i) / major_segs
        cx = math.cos(theta)
        cy = math.sin(theta)
        ring = []
        for j in range(minor_segs):
            phi = (2.0 * math.pi * j) / minor_segs
            r = major_r + minor_r * math.cos(phi)
            z = minor_r * math.sin(phi)
            pt = xform @ Vector((r * cx, r * cy, z))
            ring.append(bm.verts.new(pt))
        rings.append(ring)

    faces = []
    for i in range(major_segs):
        i_next = (i + 1) % major_segs
        for j in range(minor_segs):
            j_next = (j + 1) % minor_segs
            f = bm.faces.new((rings[i][j], rings[i_next][j], rings[i_next][j_next], rings[i][j_next]))
            f.material_index = mat_idx
            f.smooth = True
            faces.append(f)
    set_bm_uv(bm, uv_layer, faces, color)
    return faces


def add_tube_along_points(bm, uv_layer, points, radii, color="cream", mat_idx=0, segs=10, cap_ends=True):
    """Sweep a circular cross-section along 3D polyline points with per-point radius."""
    if len(points) < 2:
        return []
    pts = [Vector(p) for p in points]
    rings = []
    prev_n = None
    for idx, p in enumerate(pts):
        if idx == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif idx == len(pts) - 1:
            tangent = (pts[-1] - pts[-2]).normalized()
        else:
            t1 = (pts[idx] - pts[idx - 1]).normalized()
            t2 = (pts[idx + 1] - pts[idx]).normalized()
            tangent = (t1 + t2)
            tangent = tangent.normalized() if tangent.length > 1e-5 else t2

        if prev_n is None:
            ref = Vector((0, 0, 1)) if abs(tangent.z) < 0.9 else Vector((1, 0, 0))
            n = ref.cross(tangent).normalized()
        else:
            n = (prev_n - tangent * prev_n.dot(tangent))
            if n.length < 1e-5:
                ref = Vector((0, 0, 1)) if abs(tangent.z) < 0.9 else Vector((1, 0, 0))
                n = ref.cross(tangent).normalized()
            else:
                n.normalize()
        prev_n = n
        b = tangent.cross(n).normalized()
        r = radii[idx] if isinstance(radii, (list, tuple)) else radii
        ring = []
        for s in range(segs):
            ang = (2.0 * math.pi * s) / segs
            v_pos = p + (n * math.cos(ang) + b * math.sin(ang)) * r
            ring.append(bm.verts.new(v_pos))
        rings.append(ring)

    faces = []
    for i in range(len(rings) - 1):
        for s in range(segs):
            s_next = (s + 1) % segs
            f = bm.faces.new((rings[i][s], rings[i + 1][s], rings[i + 1][s_next], rings[i][s_next]))
            f.material_index = mat_idx
            f.smooth = True
            faces.append(f)
    if cap_ends:
        f_start = bm.faces.new(list(reversed(rings[0])))
        f_end = bm.faces.new(rings[-1])
        for f in (f_start, f_end):
            f.material_index = mat_idx
            f.smooth = True
            faces.append(f)
    set_bm_uv(bm, uv_layer, faces, color)
    return faces


def add_loft(bm, uv_layer, rings_pts, closed_u=True, cap_start=True, cap_end=True, color="cream", mat_idx=0):
    """Loft a smooth surface across a sequence of cross-section point rings (all same vertex count)."""
    if len(rings_pts) < 2:
        return []
    before = set(bm.faces)
    vert_rings = []
    for ring in rings_pts:
        vert_rings.append([bm.verts.new(Vector(p)) for p in ring])

    n_pts = len(vert_rings[0])
    limit = n_pts if closed_u else n_pts - 1
    for r_i in range(len(vert_rings) - 1):
        r0 = vert_rings[r_i]
        r1 = vert_rings[r_i + 1]
        for j in range(limit):
            j_next = (j + 1) % n_pts
            f = bm.faces.new((r0[j], r0[j_next], r1[j_next], r1[j]))
            f.material_index = mat_idx
            f.smooth = True

    if closed_u and cap_start and len(vert_rings[0]) >= 3:
        f = bm.faces.new(list(reversed(vert_rings[0])))
        f.material_index = mat_idx
        f.smooth = True
    if closed_u and cap_end and len(vert_rings[-1]) >= 3:
        f = bm.faces.new(vert_rings[-1])
        f.material_index = mat_idx
        f.smooth = True

    faces = [f for f in bm.faces if f not in before]
    set_bm_uv(bm, uv_layer, faces, color)
    return faces


def add_curved_blade(bm, uv_layer, spine_pts, widths, thicknesses, up_vec=(0, 0, 1),
                     color="cream", mat_idx=0, segs_around=8):
    """Build a sculpted tapered curved blade/feather/horn along spine_pts."""
    if len(spine_pts) < 2:
        return []
    pts = [Vector(p) for p in spine_pts]
    up_ref = Vector(up_vec).normalized()
    rings = []
    for idx, p in enumerate(pts):
        if idx == 0:
            tan = (pts[1] - pts[0]).normalized()
        elif idx == len(pts) - 1:
            tan = (pts[-1] - pts[-2]).normalized()
        else:
            tan = ((pts[idx + 1] - pts[idx]).normalized() + (pts[idx] - pts[idx - 1]).normalized())
            tan = tan.normalized() if tan.length > 1e-5 else (pts[idx + 1] - pts[idx]).normalized()

        side = tan.cross(up_ref)
        if side.length < 1e-4:
            side = tan.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(tan).normalized()

        w = widths[idx] * 0.5
        th = thicknesses[idx] * 0.5
        ring = []
        for s in range(segs_around):
            ang = (2.0 * math.pi * s) / segs_around
            pt = p + side * (math.cos(ang) * w) + up * (math.sin(ang) * th)
            ring.append(pt)
        rings.append(ring)
    return add_loft(bm, uv_layer, rings, closed_u=True, cap_start=True, cap_end=True, color=color, mat_idx=mat_idx)


def build_armature(name, bone_specs):
    """Create armature at (0,0,0). bone_specs: list of (bone_name, head, tail, parent_name)."""
    arm_data = bpy.data.armatures.new(name + "_Data")
    arm_obj = bpy.data.objects.new(name, arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    bones_map = {}
    for bname, head, tail, parent_name in bone_specs:
        eb = arm_data.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        if parent_name and parent_name in bones_map:
            eb.parent = bones_map[parent_name]
        bones_map[bname] = eb

    bpy.ops.object.mode_set(mode="OBJECT")
    arm_obj.select_set(False)
    return arm_obj


def skin_mesh_to_armature(mesh_obj, arm_obj, bone_rules=None):
    """Parent mesh_obj to arm_obj and assign clean distance-based rigid/soft vertex weights.

    bone_rules: optional list of (bone_name, region_fn) or None to use nearest bone segment distance.
    """
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj

    bone_segments = []
    for b in arm_obj.data.bones:
        vg = mesh_obj.vertex_groups.get(b.name) or mesh_obj.vertex_groups.new(name=b.name)
        bone_segments.append((b.name, vg, b.head_local.copy(), b.tail_local.copy()))

    def point_to_seg_dist(p, a, b):
        ab = b - a
        denom = ab.length_squared
        if denom < 1e-8:
            return (p - a).length
        t = max(0.0, min(1.0, (p - a).dot(ab) / denom))
        proj = a + ab * t
        return (p - proj).length

    for v in mesh_obj.data.vertices:
        p = v.co
        if bone_rules is not None:
            matched = None
            for bname, pred in bone_rules:
                if pred(p):
                    matched = bname
                    break
            if matched is not None:
                vg = mesh_obj.vertex_groups[matched]
                vg.add([v.index], 1.0, "REPLACE")
                continue

        # Fallback: closest bone segment (excluding root if other bones exist)
        candidates = [bs for bs in bone_segments if bs[0] != "root"] or bone_segments
        dists = [(point_to_seg_dist(p, a, b), vg) for _, vg, a, b in candidates]
        dists.sort(key=lambda item: item[0])
        best_d, best_vg = dists[0]
        if len(dists) > 1 and dists[1][0] < best_d + 0.04:
            d0 = max(best_d, 1e-4)
            d1 = max(dists[1][0], 1e-4)
            w0 = 1.0 / (d0 * d0)
            w1 = 1.0 / (d1 * d1)
            s = w0 + w1
            best_vg.add([v.index], w0 / s, "REPLACE")
            dists[1][1].add([v.index], w1 / s, "REPLACE")
        else:
            best_vg.add([v.index], 1.0, "REPLACE")


def tri_count(objects):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    total = 0
    for obj in objects:
        if obj.type != "MESH":
            continue
        eval_obj = obj.evaluated_get(depsgraph)
        mesh = eval_obj.to_mesh()
        mesh.calc_loop_triangles()
        total += len(mesh.loop_triangles)
        eval_obj.to_mesh_clear()
    return total


def export_glb(filepath, rigged=False):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=(not rigged),
        export_normals=True,
        export_materials="EXPORT",
        export_skins=rigged,
        export_animations=False,
    )
    bpy.ops.object.select_all(action="DESELECT")
