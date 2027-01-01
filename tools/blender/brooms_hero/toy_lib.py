"""Shared Stylized Toy PBR modeling & palette atlas helpers for BROOMMATES (Blender 5.3.1)."""

import math
import os
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from winding import face_out  # noqa: E402

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ATLAS_PATH = os.path.join(REPO_ROOT, "assets", "materials", "palette_atlas.png")
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")

# Exact Blender UV coordinates for palette_atlas.png (512x512).
# Keep UV islands within +/- 0.015 of target (u, v); we use +/- 0.005.
PALETTE = {
    # Row 0: Ilha-Base
    "wood_light": (0.125, 0.96875),
    "wood": (0.125, 0.875),
    "wood_dark": (0.125, 0.78125),
    "terracotta_light": (0.375, 0.96875),
    "terracotta": (0.375, 0.875),
    "terracotta_dark": (0.375, 0.78125),
    "cream_light": (0.625, 0.96875),
    "cream": (0.625, 0.875),
    "cream_dark": (0.625, 0.78125),
    "gold_light": (0.875, 0.96875),
    "gold": (0.875, 0.875),
    "gold_dark": (0.875, 0.78125),
    # Row 1: Supermercado
    "mint_light": (0.125, 0.71875),
    "mint": (0.125, 0.625),
    "mint_dark": (0.125, 0.53125),
    "yellow_mkt_light": (0.375, 0.71875),
    "yellow_mkt": (0.375, 0.625),
    "yellow_mkt_dark": (0.375, 0.53125),
    "promo_red_light": (0.625, 0.71875),
    "promo_red": (0.625, 0.625),
    "promo_red_dark": (0.625, 0.53125),
    "slate_light": (0.875, 0.71875),
    "slate": (0.875, 0.625),
    "slate_dark": (0.875, 0.53125),
    # Row 2: Arcano / Perigo
    "indigo_light": (0.125, 0.46875),
    "indigo": (0.125, 0.375),
    "indigo_dark": (0.125, 0.28125),
    "amber_light": (0.375, 0.46875),
    "amber": (0.375, 0.375),
    "amber_dark": (0.375, 0.28125),
    "acid_light": (0.625, 0.46875),
    "acid": (0.625, 0.375),
    "acid_dark": (0.625, 0.28125),
    "coral_light": (0.875, 0.46875),
    "coral": (0.875, 0.375),
    "coral_dark": (0.875, 0.28125),
    # Row 3: Jogador
    "p_blue_light": (0.125, 0.21875),
    "p_blue": (0.125, 0.125),
    "p_blue_dark": (0.125, 0.03125),
    "p_red_light": (0.375, 0.21875),
    "p_red": (0.375, 0.125),
    "p_red_dark": (0.375, 0.03125),
    "p_yellow_light": (0.625, 0.21875),
    "p_yellow": (0.625, 0.125),
    "p_yellow_dark": (0.625, 0.03125),
    "p_green_light": (0.875, 0.21875),
    "p_green": (0.875, 0.125),
    "p_green_dark": (0.875, 0.03125),
}


def clear_scene():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for col in (
        bpy.data.meshes,
        bpy.data.materials,
        bpy.data.images,
        bpy.data.lights,
        bpy.data.cameras,
        bpy.data.worlds,
    ):
        for item in list(col):
            col.remove(item)


def load_atlas():
    for img in bpy.data.images:
        if os.path.abspath(bpy.path.abspath(img.filepath)) == os.path.abspath(ATLAS_PATH):
            return img
    img = bpy.data.images.load(ATLAS_PATH, check_existing=True)
    return img


def _make_tex_node(nodes, atlas_img):
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = atlas_img
    tex.interpolation = "Linear"
    tex.extension = "EXTEND"
    return tex


def make_toy_materials(atlas_img):
    """Create shared PBR materials for a model using palette_atlas.png."""
    mats = {}

    def build_pbr(name, roughness, metallic=0.0, emission_strength=0.0, alpha=1.0, emit_tint=None):
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
        nt = mat.node_tree
        nodes = nt.nodes
        links = nt.links
        nodes.clear()
        out = nodes.new("ShaderNodeOutputMaterial")
        bsdf = nodes.new("ShaderNodeBsdfPrincipled")
        tex = _make_tex_node(nodes, atlas_img)

        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

        if emission_strength > 0.0:
            if emit_tint is not None:
                mix = nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = 1.0
                mix.inputs[7].default_value = emit_tint
                links.new(tex.outputs["Color"], mix.inputs[6])
                links.new(mix.outputs[2], bsdf.inputs["Emission Color"])
            else:
                links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emission_strength

        if alpha < 1.0:
            bsdf.inputs["Alpha"].default_value = alpha
            if hasattr(mat, "blend_method"):
                mat.blend_method = "BLEND"

        links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    mats["matte"] = build_pbr("Mat_Toy_Matte", roughness=0.82, metallic=0.0)
    mats["metal"] = build_pbr("Mat_Toy_Metal", roughness=0.70, metallic=0.0)
    # docs/contracts/10-assets.md keeps metal for the buckles and the winch.
    mats["steel"] = build_pbr("Mat_Toy_Steel", roughness=0.70, metallic=0.85)
    mats["emissive"] = build_pbr("Mat_Toy_Emissive", roughness=0.80, metallic=0.0, emission_strength=1.5)
    mats["rune_indigo"] = build_pbr(
        "Mat_Rune_Indigo",
        roughness=0.78,
        metallic=0.0,
        emission_strength=1.6,
        emit_tint=(0.78, 0.55, 1.0, 1.0),
    )
    mats["glass"] = build_pbr("Mat_Toy_Glass", roughness=0.25, metallic=0.0, alpha=0.45)
    return mats


def assign_box_uv(mesh, target_uv, radius=0.005):
    """Map all loop UVs cleanly inside [u-radius, u+radius] x [v-radius, v+radius]."""
    u_c, v_c = target_uv
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data

    # Compute bounding box to project softly inside the tiny safe cell
    xs = [v.co.x for v in mesh.vertices] or [0.0]
    ys = [v.co.y for v in mesh.vertices] or [0.0]
    zs = [v.co.z for v in mesh.vertices] or [0.0]
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    min_z, max_z = min(zs), max(zs)
    span_x = max(max_x - min_x, 1e-4)
    span_y = max(max_y - min_y, 1e-4)
    span_z = max(max_z - min_z, 1e-4)

    for poly in mesh.polygons:
        nx, ny, nz = abs(poly.normal.x), abs(poly.normal.y), abs(poly.normal.z)
        for li in poly.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            if nz >= nx and nz >= ny:
                tx = (co.x - min_x) / span_x
                ty = (co.y - min_y) / span_y
            elif ny >= nx:
                tx = (co.x - min_x) / span_x
                ty = (co.z - min_z) / span_z
            else:
                tx = (co.y - min_y) / span_y
                ty = (co.z - min_z) / span_z
            uv_layer[li].uv = (
                u_c + (tx * 2.0 - 1.0) * radius,
                v_c + (ty * 2.0 - 1.0) * radius,
            )


def create_part(
    name,
    bm,
    mat,
    palette_key,
    bevel_width=0.015,
    bevel_segments=2,
    smooth=True,
    weighted_normal=True,
    subsurf=0,
):
    """Turn a bmesh into a clean beveled, smooth-shaded object with strict palette UVs."""
    face_out(bm)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)

    if subsurf > 0:
        sub = obj.modifiers.new("Subsurf", "SUBSURF")
        sub.levels = subsurf
        sub.render_levels = subsurf

    if bevel_width > 0.0:
        bev = obj.modifiers.new("Bevel", "BEVEL")
        bev.width = bevel_width
        bev.segments = bevel_segments
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(32.0)
        bev.use_clamp_overlap = True

    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    if subsurf > 0:
        bpy.ops.object.modifier_apply(modifier="Subsurf")
    if bevel_width > 0.0:
        bpy.ops.object.modifier_apply(modifier="Bevel")

    if smooth:
        bpy.ops.object.shade_smooth()

    if weighted_normal and smooth:
        wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
        wn.keep_sharp = False
        wn.weight = 50
        bpy.ops.object.modifier_apply(modifier="WeightedNormal")

    target_uv = PALETTE[palette_key] if isinstance(palette_key, str) else palette_key
    assign_box_uv(obj.data, target_uv, radius=0.005)
    obj.select_set(False)
    return obj


def join_objects(objs, name, origin=(0.0, 0.0, 0.0), location=(0.0, 0.0, 0.0), max_tris=None):
    """Join list of objects into one mesh object with clean transform and scale (1,1,1)."""
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = name
    if joined.data:
        joined.data.name = name + "_Mesh"
    # Shift vertices so pivot is at origin, while object transform stays at location
    ox, oy, oz = origin
    if ox != 0.0 or oy != 0.0 or oz != 0.0:
        for v in joined.data.vertices:
            v.co.x -= ox
            v.co.y -= oy
            v.co.z -= oz
    joined.location = location
    joined.rotation_euler = (0.0, 0.0, 0.0)
    joined.scale = (1.0, 1.0, 1.0)
    joined.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    if max_tris is not None:
        t = count_tris(joined)
        assert t <= max_tris, f"Submesh '{name}' exceeded budget: {t} > {max_tris} tris"
    return joined


def count_tris(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    count = len(bm.faces)
    bm.free()
    return count


def count_scene_tris(objs):
    return sum(count_tris(o) for o in objs if o.type == "MESH")


def export_glb(filepath, objs):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        if o.type != "MESH":
            continue
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    tris = count_scene_tris(objs)
    size_kb = os.path.getsize(filepath) / 1024.0
    print(f"[EXPORT] {os.path.basename(filepath)}: {tris} tris, {size_kb:.1f} KB")
    return tris


# ---------------------------------------------------------------------------
# BMesh procedural builders
# ---------------------------------------------------------------------------

def bm_box(size, center=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    sx, sy, sz = size
    bmesh.ops.create_cube(bm, size=1.0)
    mat_scale = Matrix.Diagonal((sx, sy, sz, 1.0))
    mat_rot = Matrix.Rotation(rot_euler[2], 4, "Z") @ Matrix.Rotation(rot_euler[1], 4, "Y") @ Matrix.Rotation(rot_euler[0], 4, "X")
    mat_trans = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=mat_trans @ mat_rot @ mat_scale, verts=bm.verts)
    return bm


def bm_prism(outline, z_bottom, z_top, center=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0)):
    """Raise a closed (x, y) outline, counterclockwise, from z_bottom to z_top."""
    bm = bmesh.new()
    low = [bm.verts.new((x, y, z_bottom)) for x, y in outline]
    high = [bm.verts.new((x, y, z_top)) for x, y in outline]
    bm.faces.new(list(reversed(low)))
    bm.faces.new(high)
    count = len(outline)
    for i in range(count):
        n = (i + 1) % count
        bm.faces.new((low[i], low[n], high[n], high[i]))
    mat_rot = Matrix.Rotation(rot_euler[2], 4, "Z") @ Matrix.Rotation(rot_euler[1], 4, "Y") @ Matrix.Rotation(rot_euler[0], 4, "X")
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(center)) @ mat_rot, verts=bm.verts)
    return bm


def bm_cylinder(r_bottom, r_top, height, segments=18, center=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segments,
        radius1=r_bottom,
        radius2=r_top,
        depth=height,
    )
    mat_rot = Matrix.Rotation(rot_euler[2], 4, "Z") @ Matrix.Rotation(rot_euler[1], 4, "Y") @ Matrix.Rotation(rot_euler[0], 4, "X")
    mat_trans = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=mat_trans @ mat_rot, verts=bm.verts)
    return bm


def bm_sphere(radius, u_segs=20, v_segs=12, scale=(1.0, 1.0, 1.0), center=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u_segs, v_segments=v_segs, radius=radius)
    mat_scale = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    mat_rot = Matrix.Rotation(rot_euler[2], 4, "Z") @ Matrix.Rotation(rot_euler[1], 4, "Y") @ Matrix.Rotation(rot_euler[0], 4, "X")
    mat_trans = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=mat_trans @ mat_rot @ mat_scale, verts=bm.verts)
    return bm


def ring_profile(strips, outer_only=False):
    """Angles around the thickness of a ring. outer_only leaves out the side that lies on what the ring goes around."""
    if outer_only:
        return [math.radians(-105.0 + 210.0 * i / strips) for i in range(strips + 1)]
    return [2.0 * math.pi * i / strips for i in range(strips)]


def bm_torus(major_r, minor_r, major_segs=24, minor_segs=10, center=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0), outer_only=False):
    bm = bmesh.new()
    rings = []
    for i in range(major_segs):
        ang_maj = 2.0 * math.pi * i / major_segs
        ca, sa = math.cos(ang_maj), math.sin(ang_maj)
        ring = []
        for ang_min in ring_profile(minor_segs, outer_only):
            r = major_r + minor_r * math.cos(ang_min)
            z = minor_r * math.sin(ang_min)
            v = bm.verts.new((r * ca, r * sa, z))
            ring.append(v)
        rings.append(ring)

    for i in range(major_segs):
        r1 = rings[i]
        r2 = rings[(i + 1) % major_segs]
        for j in range(minor_segs):
            jn = (j + 1) % len(r1)
            bm.faces.new((r1[j], r2[j], r2[jn], r1[jn]))

    mat_scale = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    mat_rot = Matrix.Rotation(rot_euler[2], 4, "Z") @ Matrix.Rotation(rot_euler[1], 4, "Y") @ Matrix.Rotation(rot_euler[0], 4, "X")
    mat_trans = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=mat_trans @ mat_rot @ mat_scale, verts=bm.verts)
    return bm


def bm_tube_curve(points, radii, segments=16, cap_ends=True, scale_xy=None):
    """Sweep a circular or elliptical profile along 3D points."""
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    n = len(pts)
    rings = []
    prev_up = Vector((0.0, 0.0, 1.0))

    for i in range(n):
        if i == 0:
            tangent = (pts[1] - pts[0]).normalized()
        elif i == n - 1:
            tangent = (pts[-1] - pts[-2]).normalized()
        else:
            tangent = (pts[i + 1] - pts[i - 1]).normalized()

        if abs(tangent.dot(prev_up)) > 0.96:
            ref = Vector((1.0, 0.0, 0.0))
        else:
            ref = prev_up
        side = tangent.cross(ref).normalized()
        up = side.cross(tangent).normalized()
        prev_up = up

        rx = radii[i][0] if isinstance(radii[i], (tuple, list)) else radii[i]
        rz = radii[i][1] if isinstance(radii[i], (tuple, list)) else radii[i]
        if scale_xy is not None:
            rx *= scale_xy[i][0]
            rz *= scale_xy[i][1]

        ring = []
        for s in range(segments):
            ang = 2.0 * math.pi * s / segments
            offset = side * (math.cos(ang) * rx) + up * (math.sin(ang) * rz)
            ring.append(bm.verts.new(pts[i] + offset))
        rings.append(ring)

    for i in range(n - 1):
        r1 = rings[i]
        r2 = rings[i + 1]
        for s in range(segments):
            sn = (s + 1) % segments
            bm.faces.new((r1[s], r1[sn], r2[sn], r2[s]))

    if cap_ends:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])

    return bm


def smooth_path(points, steps=4):
    """Catmull-Rom through every point, which may have any number of coordinates."""
    rows = [tuple(float(c) for c in p) for p in points]
    rows = [tuple(2.0 * a - b for a, b in zip(rows[0], rows[1]))] + rows
    rows.append(tuple(2.0 * a - b for a, b in zip(rows[-1], rows[-2])))
    path = []
    for i in range(1, len(rows) - 2):
        for step in range(steps):
            t = step / steps
            path.append(tuple(
                0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t
                       + (3.0 * b - a - 3.0 * c + d) * t * t * t)
                for a, b, c, d in zip(rows[i - 1], rows[i], rows[i + 1], rows[i + 2])
            ))
    path.append(rows[-2])
    return path


def bm_soft_tube(points, radii, segments=10, steps=3, round_ends=True):
    """bm_tube_curve along a smooth path, with round ends in place of the flat ones."""
    pairs = [r if isinstance(r, (tuple, list)) else (r, r) for r in radii]
    path = smooth_path([tuple(p) + tuple(r) for p, r in zip(points, pairs)], steps)
    spine = [Vector(row[:3]) for row in path]
    sizes = [(max(row[3], 1e-4), max(row[4], 1e-4)) for row in path]
    if round_ends:
        for at, beside in ((0, 1), (-1, -2)):
            outward = (spine[at] - spine[beside]).normalized()
            size, end = sizes[at], spine[at]
            caps = [(end + outward * min(size) * math.sin(a), (size[0] * math.cos(a), size[1] * math.cos(a)))
                    for a in (math.radians(40.0), math.radians(74.0))]
            if at == 0:
                spine = [caps[1][0], caps[0][0]] + spine
                sizes = [caps[1][1], caps[0][1]] + sizes
            else:
                spine += [caps[0][0], caps[1][0]]
                sizes += [caps[0][1], caps[1][1]]
    return bm_tube_curve(spine, sizes, segments=segments, cap_ends=True)


def bm_loft(rings, closed=False, cap_ends=True, open_rings=False):
    """Skin over rings of points, all with the same count; closed joins the last one to the first."""
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    count = len(rows[0])
    for i in range(len(rows) if closed else len(rows) - 1):
        low, high = rows[i], rows[(i + 1) % len(rows)]
        for s in range(count - 1 if open_rings else count):
            n = (s + 1) % count
            bm.faces.new((low[s], low[n], high[n], high[s]))
    if cap_ends and not closed:
        bm.faces.new(list(reversed(rows[0])))
        bm.faces.new(rows[-1])
    return bm


def bm_lathe(profile_rz, segments=20, center=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0)):
    """Revolve (radius, z) profile around Z axis."""
    bm = bmesh.new()
    rings = []
    bottom_cap = None
    top_cap = None

    pts = list(profile_rz)
    if pts[0][0] <= 1e-5:
        bottom_cap = bm.verts.new((0.0, 0.0, pts[0][1]))
        pts = pts[1:]
    if pts and pts[-1][0] <= 1e-5:
        top_cap = bm.verts.new((0.0, 0.0, pts[-1][1]))
        pts = pts[:-1]

    for r, z in pts:
        ring = []
        for s in range(segments):
            ang = 2.0 * math.pi * s / segments
            ring.append(bm.verts.new((r * math.cos(ang), r * math.sin(ang), z)))
        rings.append(ring)

    for i in range(len(rings) - 1):
        r1 = rings[i]
        r2 = rings[i + 1]
        for s in range(segments):
            sn = (s + 1) % segments
            bm.faces.new((r1[s], r1[sn], r2[sn], r2[s]))

    if rings:
        if bottom_cap is not None:
            for s in range(segments):
                sn = (s + 1) % segments
                bm.faces.new((bottom_cap, rings[0][sn], rings[0][s]))
        else:
            bm.faces.new(list(reversed(rings[0])))

        if top_cap is not None:
            for s in range(segments):
                sn = (s + 1) % segments
                bm.faces.new((top_cap, rings[-1][s], rings[-1][sn]))
        else:
            bm.faces.new(rings[-1])

    mat_rot = Matrix.Rotation(rot_euler[2], 4, "Z") @ Matrix.Rotation(rot_euler[1], 4, "Y") @ Matrix.Rotation(rot_euler[0], 4, "X")
    mat_trans = Matrix.Translation(Vector(center))
    bmesh.ops.transform(bm, matrix=mat_trans @ mat_rot, verts=bm.verts)
    return bm
