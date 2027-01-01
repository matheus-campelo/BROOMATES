import bpy
import bmesh
import math
import mathutils
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PALETTE_PATH = os.path.join(ROOT, "assets", "materials", "palette_atlas.png")
OUT_DIR = os.path.join(ROOT, "assets", "models")

# The bushy brows of char_wizard.glb end 0.018 above HatBone, the origin of every hat, and
# stand out 0.27 from it: a hat narrower than that there has to sit above them.

# Palette Atlas Blender UV centers (512x512, within +-0.015)
UV_WOOD_LIGHT = (0.125, 0.96875)
UV_WOOD_BASE = (0.125, 0.875)
UV_WOOD_DARK = (0.125, 0.78125)
UV_TERRACOTTA_BASE = (0.375, 0.875)
UV_TERRACOTTA_DARK = (0.375, 0.78125)
UV_CREAM_LIGHT = (0.625, 0.96875)
UV_CREAM_BASE = (0.625, 0.875)
UV_CREAM_DARK = (0.625, 0.78125)

UV_MINT_BASE = (0.125, 0.625)
UV_MARKET_YELLOW = (0.375, 0.625)
UV_PROMO_RED = (0.625, 0.625)
UV_PROMO_RED_DARK = (0.625, 0.53125)
UV_TILE_LIGHT = (0.875, 0.71875)
UV_TILE_BASE = (0.875, 0.625)
UV_TILE_DARK = (0.875, 0.53125)

UV_INDIGO_LIGHT = (0.125, 0.46875)
UV_INDIGO_BASE = (0.125, 0.375)
UV_INDIGO_DARK = (0.125, 0.28125)
UV_CORAL_BASE = (0.875, 0.375)
UV_CORAL_LIGHT = (0.875, 0.46875)

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from steady import sort_faces  # noqa: E402


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_palette_materials():
    img = bpy.data.images.load(PALETTE_PATH)
    img.name = "palette_atlas"

    def make_mat(name, roughness, metallic):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        tex.interpolation = 'Linear'
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    mat_matte = make_mat("mat_palette_matte", roughness=0.82, metallic=0.0)
    mat_metal = make_mat("mat_palette_metal", roughness=0.70, metallic=0.85)
    return mat_matte, mat_metal


def set_uv_patch(bm, faces, uv_center, mat_index=0, half_size=0.004):
    uv_layer = bm.loops.layers.uv.verify()
    cu, cv = uv_center
    offsets = [(-half_size, -half_size), (half_size, -half_size), (half_size, half_size), (-half_size, half_size)]
    for f in faces:
        f.material_index = mat_index
        f.smooth = True
        for i, loop in enumerate(f.loops):
            ou, ov = offsets[i % 4]
            loop[uv_layer].uv = (cu + ou, cv + ov)


def create_mesh_object(name, bm, mat_matte, mat_metal):
    me = bpy.data.meshes.new(name)
    sort_faces(bm)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_matte)
    obj.data.materials.append(mat_metal)
    return obj


def make_way_for_the_mouth(obj):
    """A fall lifts the beard by as much as 33 degrees, which brings its lower half before the
    mouth: this shape key, which wizard_face.gd sets with the O, holds that half under it.
    Down and back in the beard's own axes, for down alone points forward once it is lifted."""
    obj.shape_key_add(name="Basis", from_mix=False)
    key = obj.shape_key_add(name="mouth_o", from_mix=False)
    for point in key.data:
        low = min(max((-0.05 - point.co.z) / 0.06, 0.0), 1.0)
        point.co.x *= 1.0 + 0.3 * low
        point.co.y -= 0.15 * low
        point.co.z -= 0.12 * low
    key.value = 0.0


def finalize_and_export(objs, out_name, shape=None):
    if not isinstance(objs, list):
        objs = [objs]
    bpy.ops.object.select_all(action='DESELECT')
    total_tris = 0
    for obj in objs:
        bpy.ops.object.select_all(action='DESELECT')
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.shade_smooth()
        wn = obj.modifiers.new(name="WeightedNormal", type='WEIGHTED_NORMAL')
        wn.weight = 50
        wn.keep_sharp = False
        bpy.ops.object.modifier_apply(modifier=wn.name)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        tris = sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
        total_tris += tris
        if tris > 2500:
            raise RuntimeError(f"{out_name} sub-mesh {obj.name} exceeded 2500 tris: {tris}")
        if shape is not None:
            shape(obj)

    bpy.ops.object.select_all(action='DESELECT')
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]

    out_path = os.path.join(OUT_DIR, out_name)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format='GLB',
        use_selection=True,
        export_apply=False,  # its modifiers are applied above, and with True no shape key gets out
        export_yup=True,
        export_normals=True,
        export_materials='EXPORT',
        export_image_format='AUTO',
    )
    print(f"EXPORTED {out_name}: total_tris={total_tris}, meshes={len(objs)}, size={os.path.getsize(out_path)} bytes")
    if total_tris > 2500:
        raise RuntimeError(f"{out_name} exceeded 2500 total tris: {total_tris}")


def add_sculpted_lock(bm, points, radii_xy, segs=10, profile='ALMOND', ridge_depth=0.18, tip_cap=True):
    """Lofts a flowing tapered sculpted lock along 3D spine points (zero spheres!)."""
    rings = []
    n = len(points)
    prev_up = mathutils.Vector((0.0, 1.0, 0.0))
    for i, (pt, rad) in enumerate(zip(points, radii_xy)):
        if i == 0:
            tangent = (points[1] - points[0]).normalized()
        elif i == n - 1:
            tangent = (points[-1] - points[-2]).normalized()
        else:
            tangent = (points[i + 1] - points[i - 1]).normalized()
        if abs(tangent.dot(prev_up)) > 0.95:
            prev_up = mathutils.Vector((1.0, 0.0, 0.0))
        side = tangent.cross(prev_up).normalized()
        up = side.cross(tangent).normalized()
        prev_up = up

        rx, ry = (rad, rad) if isinstance(rad, (int, float)) else rad
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            ca, sa = math.cos(ang), math.sin(ang)
            if profile == 'ALMOND':
                # Sculpted pointed edge sides + plump front/back ridge
                px = ca * rx * (1.0 - 0.15 * abs(sa))
                py = sa * ry * (1.0 + ridge_depth * (1.0 - abs(ca)))
            elif profile == 'CRESCENT':
                px = ca * rx
                py = sa * ry - 0.25 * ry * (ca * ca)
            else:
                px = ca * rx
                py = sa * ry
            ring.append(bm.verts.new(pt + side * px + up * py))
        rings.append(ring)

    faces = []
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            faces.append(bm.faces.new((r0[s], r0[sn], r1[sn], r1[s])))
    # Cap start
    faces.append(bm.faces.new(list(reversed(rings[0]))))
    if tip_cap:
        # Tapered point cap at end
        end_pt = points[-1] + (points[-1] - points[-2]).normalized() * (max(radii_xy[-1] if isinstance(radii_xy[-1], tuple) else (radii_xy[-1],)) * 0.85)
        tip_v = bm.verts.new(end_pt)
        r_last = rings[-1]
        for s in range(segs):
            sn = (s + 1) % segs
            faces.append(bm.faces.new((r_last[s], r_last[sn], tip_v)))
    else:
        faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return faces


def add_lofted_tube(bm, points, radii, segs=14, cap_ends=True):
    rings = []
    n = len(points)
    prev_up = mathutils.Vector((0.0, 0.0, 1.0))
    prev_tangent = None
    for i, (pt, rad) in enumerate(zip(points, radii)):
        if i == 0:
            tangent = (points[1] - points[0]).normalized()
        elif i == n - 1:
            tangent = (points[-1] - points[-2]).normalized()
        else:
            tangent = (points[i + 1] - points[i - 1]).normalized()
        # Where the path folds back, as in a dished top, a turned frame would cross the walls.
        if prev_tangent is not None and tangent.dot(prev_tangent) < 0.0:
            tangent = -tangent
        prev_tangent = tangent
        if abs(tangent.dot(prev_up)) > 0.95:
            prev_up = mathutils.Vector((0.0, 1.0, 0.0))
        side = tangent.cross(prev_up).normalized()
        up = side.cross(tangent).normalized()
        prev_up = up

        rx, ry = (rad, rad) if isinstance(rad, (int, float)) else rad
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            offset = side * (math.cos(ang) * rx) + up * (math.sin(ang) * ry)
            ring.append(bm.verts.new(pt + offset))
        rings.append(ring)

    faces = []
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            faces.append(bm.faces.new((r0[s], r0[sn], r1[sn], r1[s])))
    if cap_ends:
        faces.append(bm.faces.new(list(reversed(rings[0]))))
        faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return rings, faces


def add_torus_ring(bm, center, major_r, minor_r, major_segs=18, minor_segs=10, rot=None):
    rings = []
    mat_rot = rot.to_matrix() if rot else mathutils.Matrix.Identity(3)
    for i in range(major_segs):
        theta = 2.0 * math.pi * i / major_segs
        dir_xy = mathutils.Vector((math.cos(theta), math.sin(theta), 0.0))
        ring_center = dir_xy * major_r
        ring = []
        for j in range(minor_segs):
            phi = 2.0 * math.pi * j / minor_segs
            local = ring_center + dir_xy * (math.cos(phi) * minor_r) + mathutils.Vector((0.0, 0.0, math.sin(phi) * minor_r))
            ring.append(bm.verts.new(mathutils.Vector(center) + mat_rot @ local))
        rings.append(ring)
    faces = []
    for i in range(major_segs):
        r0 = rings[i]
        r1 = rings[(i + 1) % major_segs]
        for j in range(minor_segs):
            jn = (j + 1) % minor_segs
            faces.append(bm.faces.new((r0[j], r1[j], r1[jn], r0[jn])))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return faces


def add_beveled_box(bm, pos, dim, rot_euler=(0.0, 0.0, 0.0), bevel_w=0.005, segs=1):
    before = set(bm.faces)
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    mat = (
        mathutils.Matrix.Translation(pos)
        @ mathutils.Euler(rot_euler).to_matrix().to_4x4()
        @ mathutils.Matrix.Diagonal((dim[0], dim[1], dim[2], 1.0))
    )
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    bmesh.ops.bevel(bm, geom=list(dict.fromkeys(e for v in verts for e in v.link_edges)), offset=bevel_w, segments=segs, affect='EDGES', clamp_overlap=True)
    return [f for f in bm.faces if f not in before]


# ==============================================================================
# 1. HAT POINTY (Pontudo gigante com estrela - polished folds, stitched patch, brass buckle)
# ==============================================================================
def build_hat_pointy():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    # Thick wavy brim with crisp rolled rim
    segs = 32
    profile = [
        (0.23, -0.056),
        (0.50, -0.070),
        (0.56, -0.058),
        (0.56, -0.040),
        (0.50, -0.032),
        (0.25, -0.014),
    ]
    brim_rings = []
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        wave_z = 0.022 * math.cos(2.0 * ang) + 0.014 * math.sin(ang)
        ring = []
        for r, z in profile:
            t = (r - 0.23) / 0.33
            ring.append(bm.verts.new((math.cos(ang) * r * 1.03, math.sin(ang) * r * 0.98, z + wave_z * t)))
        brim_rings.append(ring)

    brim_top, brim_under = [], []
    for i in range(segs):
        r0 = brim_rings[i]
        r1 = brim_rings[(i + 1) % segs]
        for p in range(len(profile)):
            pn = (p + 1) % len(profile)
            f = bm.faces.new((r0[p], r1[p], r1[pn], r0[pn]))
            if p in (0, 1):
                brim_under.append(f)
            else:
                brim_top.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=brim_top + brim_under)
    set_uv_patch(bm, brim_top, UV_INDIGO_BASE, mat_index=0)
    set_uv_patch(bm, brim_under, UV_INDIGO_LIGHT, mat_index=0)

    # Tall curved cone WITH sculpted cloth-bend crease folds!
    cone_pts = [
        mathutils.Vector((0.0, 0.0, -0.04)),
        mathutils.Vector((0.0, 0.0, 0.06)),
        mathutils.Vector((-0.015, -0.01, 0.16)),
        mathutils.Vector((-0.045, -0.02, 0.27)),  # fold pinch 1
        mathutils.Vector((-0.11, -0.04, 0.38)),
        mathutils.Vector((-0.18, -0.055, 0.47)),  # fold pinch 2
        mathutils.Vector((-0.31, -0.075, 0.58)),
        mathutils.Vector((-0.47, -0.085, 0.54)),
    ]
    cone_segs = 24
    cone_rads = [(0.285, 0.265), (0.265, 0.245), (0.225, 0.210), (0.175, 0.168), (0.145, 0.138), (0.105, 0.102), (0.058, 0.056), (0.015, 0.015)]
    cone_rings, cone_faces = add_lofted_tube(bm, cone_pts, cone_rads, segs=cone_segs, cap_ends=True)
    # Sculpt inward cloth creases on the inner bend (-X) at rings 3 and 5
    for r_idx, depth in ((3, 0.022), (5, 0.016)):
        for v in cone_rings[r_idx]:
            if v.co.x < cone_pts[r_idx].x:
                v.co.x += depth
                v.co.z -= 0.012
    bmesh.ops.recalc_face_normals(bm, faces=cone_faces)
    set_uv_patch(bm, cone_faces, UV_INDIGO_BASE, mat_index=0)

    # Thick beveled leather hatband + small brass side buckle
    _, band_faces = add_lofted_tube(bm, [mathutils.Vector((0, 0, -0.022)), mathutils.Vector((0, 0, 0.055))], [(0.286, 0.266), (0.274, 0.254)], segs=24, cap_ends=True)
    set_uv_patch(bm, band_faces, UV_WOOD_DARK, mat_index=0)

    for bpos, bdim in [
        ((0.18, 0.20, 0.038), (0.075, 0.022, 0.018)),
        ((0.18, 0.20, -0.004), (0.075, 0.022, 0.018)),
        ((0.15, 0.22, 0.017), (0.018, 0.022, 0.060)),
        ((0.21, 0.18, 0.017), (0.018, 0.022, 0.060)),
    ]:
        bf = add_beveled_box(bm, bpos, bdim, rot_euler=(0.0, 0.0, math.radians(-40)), bevel_w=0.003)
        set_uv_patch(bm, bf, UV_MARKET_YELLOW, mat_index=1)

    # Stitched patch with 4 raised thread stitches
    patch_rot = (math.radians(-20), math.radians(-16), math.radians(-26))
    pf = add_beveled_box(bm, (0.10, 0.18, 0.22), (0.115, 0.020, 0.125), rot_euler=patch_rot, bevel_w=0.005)
    set_uv_patch(bm, pf, UV_CREAM_BASE, mat_index=0)
    for sx, sz in [(-0.048, 0.035), (-0.048, -0.035), (0.048, 0.035), (0.048, -0.035)]:
        local_p = mathutils.Euler(patch_rot).to_matrix() @ mathutils.Vector((sx, 0.010, sz))
        sf = add_beveled_box(bm, mathutils.Vector((0.10, 0.18, 0.22)) + local_p, (0.020, 0.010, 0.010), rot_euler=patch_rot, bevel_w=0.002)
        set_uv_patch(bm, sf, UV_WOOD_DARK, mat_index=0)

    # Cord + thicker beveled 5-pointed star charm
    _, cord_faces = add_lofted_tube(
        bm,
        [mathutils.Vector((-0.47, -0.085, 0.54)), mathutils.Vector((-0.47, -0.085, 0.43)), mathutils.Vector((-0.47, -0.085, 0.34))],
        [0.011, 0.009, 0.012],
        segs=8,
        cap_ends=True,
    )
    set_uv_patch(bm, cord_faces, UV_WOOD_DARK, mat_index=0)

    star_c = mathutils.Vector((-0.47, -0.085, 0.285))
    star_f = bm.verts.new(star_c + mathutils.Vector((0.0, 0.028, 0.0)))
    star_b = bm.verts.new(star_c + mathutils.Vector((0.0, -0.028, 0.0)))
    rv = []
    for k in range(10):
        ang = math.radians(90.0) + k * math.pi / 5.0
        r = 0.072 if k % 2 == 0 else 0.032
        rv.append(bm.verts.new(star_c + mathutils.Vector((math.cos(ang) * r, 0.0, math.sin(ang) * r))))
    sfaces = []
    for k in range(10):
        kn = (k + 1) % 10
        sfaces.append(bm.faces.new((star_f, rv[k], rv[kn])))
        sfaces.append(bm.faces.new((star_b, rv[kn], rv[k])))
    bmesh.ops.recalc_face_normals(bm, faces=sfaces)
    set_uv_patch(bm, sfaces, UV_MARKET_YELLOW, mat_index=1)

    obj = create_mesh_object("cosmetic_hat_pointy", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_hat_pointy.glb")


# ==============================================================================
# 2. HAT CONE (Cone de trânsito - corner bumpers, molded collar, hollow top lip)
# ==============================================================================
def build_hat_cone():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    # Heavy rubber base + 4 corner bumper feet
    bf = add_beveled_box(bm, (0, 0, -0.02), (0.60, 0.60, 0.052), bevel_w=0.018, segs=2)
    set_uv_patch(bm, bf, UV_TILE_DARK, mat_index=0)
    for sx in (-0.235, 0.235):
        for sy in (-0.235, 0.235):
            pf = add_beveled_box(bm, (sx, sy, -0.042), (0.11, 0.11, 0.025), bevel_w=0.008)
            set_uv_patch(bm, pf, UV_TILE_BASE, mat_index=0)

    # Molded base collar ring
    _, collar_faces = add_lofted_tube(bm, [mathutils.Vector((0, 0, -0.01)), mathutils.Vector((0, 0, 0.045))], [0.252, 0.238], segs=24, cap_ends=True)
    set_uv_patch(bm, collar_faces, UV_CORAL_BASE, mat_index=0)

    # Cone body + inner hollow lip at top
    pts = [
        mathutils.Vector((0, 0, 0.03)),
        mathutils.Vector((0, 0, 0.14)),
        mathutils.Vector((0, 0, 0.25)),
        mathutils.Vector((0, 0, 0.34)),
        mathutils.Vector((0, 0, 0.44)),
        mathutils.Vector((0, 0, 0.55)),
        mathutils.Vector((0, 0, 0.555)),
        mathutils.Vector((0, 0, 0.48)),
    ]
    rads = [0.230, 0.188, 0.152, 0.123, 0.092, 0.062, 0.044, 0.036]
    _, body_faces = add_lofted_tube(bm, pts, rads, segs=24, cap_ends=True)
    set_uv_patch(bm, body_faces, UV_CORAL_BASE, mat_index=0)

    for z0, z1, r0, r1 in [(0.15, 0.24, 0.192, 0.162), (0.345, 0.425, 0.128, 0.103)]:
        _, sf = add_lofted_tube(bm, [mathutils.Vector((0, 0, z0)), mathutils.Vector((0, 0, z1))], [r0, r1], segs=24, cap_ends=True)
        set_uv_patch(bm, sf, UV_CREAM_LIGHT, mat_index=0)

    rim_faces = add_torus_ring(bm, (0, 0, 0.552), 0.053, 0.015, major_segs=18, minor_segs=8)
    set_uv_patch(bm, rim_faces, UV_CORAL_LIGHT, mat_index=0)

    tilt = mathutils.Matrix.Translation((0.0, 0.0, 0.10)) @ mathutils.Euler((math.radians(-5.0), math.radians(7.0), math.radians(8.0))).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=tilt, verts=bm.verts)

    obj = create_mesh_object("cosmetic_hat_cone", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_hat_cone.glb")


# ==============================================================================
# 3. HAT CHEF (Chapéu de chef - continuous sculpted pleated crown, ZERO spheres!)
# ==============================================================================
def build_hat_chef():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    # Snug headband with crimson stripe + knotted ribbon tails at back
    _, band_faces = add_lofted_tube(bm, [mathutils.Vector((0, 0, -0.05)), mathutils.Vector((0, 0, 0.14))], [(0.285, 0.255), (0.295, 0.265)], segs=28, cap_ends=True)
    set_uv_patch(bm, band_faces, UV_CREAM_BASE, mat_index=0)

    _, stripe_faces = add_lofted_tube(bm, [mathutils.Vector((0, 0, -0.042)), mathutils.Vector((0, 0, 0.018))], [(0.293, 0.263), (0.296, 0.266)], segs=28, cap_ends=True)
    set_uv_patch(bm, stripe_faces, UV_PROMO_RED, mat_index=0)

    for sx in (-1.0, 1.0):
        kf = add_beveled_box(bm, (sx * 0.045, -0.275, -0.015), (0.065, 0.025, 0.038), rot_euler=(math.radians(15), math.radians(sx * -18), math.radians(sx * 12)), bevel_w=0.005)
        set_uv_patch(bm, kf, UV_PROMO_RED, mat_index=0)

    # Continuous sculpted 10-pleat ballooning toque crown (single continuous pleated surface!)
    segs = 40
    pleats = 10
    # (z, base_r, pleat_amp)
    levels = [
        (0.13, 0.285, 0.012),
        (0.17, 0.340, 0.032),
        (0.24, 0.380, 0.044),
        (0.32, 0.370, 0.042),
        (0.40, 0.310, 0.030),
        (0.46, 0.190, 0.016),
        (0.49, 0.080, 0.005),
    ]
    rings = []
    for z, br, amp in levels:
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            # Soft rounded pleats (abs(sin) lobes)
            lobe = abs(math.sin(pleats * 0.5 * ang))
            r = br + amp * lobe
            ring.append(bm.verts.new((math.cos(ang) * r * 1.02, math.sin(ang) * r * 0.95, z + 0.012 * lobe * (z - 0.13) / 0.36)))
        rings.append(ring)

    crown_faces = []
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            crown_faces.append(bm.faces.new((r0[s], r0[sn], r1[sn], r1[s])))
    crown_faces.append(bm.faces.new(list(reversed(rings[0]))))
    crown_faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=crown_faces)
    set_uv_patch(bm, crown_faces, UV_CREAM_LIGHT, mat_index=0)

    obj = create_mesh_object("cosmetic_hat_chef", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_hat_chef.glb")


# ==============================================================================
# 4. HAT TOPHAT (Cartola com fivela dourada - curled brim piping, dished top, folded ribbon)
# ==============================================================================
def build_hat_tophat():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    segs = 32
    profile = [
        (0.24, -0.056),
        (0.39, -0.056),
        (0.43, -0.036),
        (0.43, -0.018),
        (0.385, -0.015),
        (0.25, -0.018),
    ]
    brim_rings = []
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        curl_z = 0.036 * (math.cos(ang) ** 2)
        ring = []
        for r, z in profile:
            t = max(0.0, (r - 0.24) / 0.19)
            ring.append(bm.verts.new((math.cos(ang) * r * 1.03, math.sin(ang) * r * 0.96, z + curl_z * t)))
        brim_rings.append(ring)

    brim_faces = []
    for i in range(segs):
        r0 = brim_rings[i]
        r1 = brim_rings[(i + 1) % segs]
        for p in range(len(profile)):
            pn = (p + 1) % len(profile)
            brim_faces.append(bm.faces.new((r0[p], r1[p], r1[pn], r0[pn])))
    bmesh.ops.recalc_face_normals(bm, faces=brim_faces)
    set_uv_patch(bm, brim_faces, UV_INDIGO_DARK, mat_index=0)

    # Tall flared crown with dished top rim
    crown_pts = [
        mathutils.Vector((0, 0, -0.04)),
        mathutils.Vector((0, 0, 0.10)),
        mathutils.Vector((0, 0, 0.28)),
        mathutils.Vector((0, 0, 0.43)),
        mathutils.Vector((0, 0, 0.448)),
        mathutils.Vector((0, 0, 0.422)),
    ]
    crown_rads = [(0.268, 0.245), (0.258, 0.236), (0.284, 0.262), (0.318, 0.295), (0.298, 0.275), (0.240, 0.220)]
    _, crown_faces = add_lofted_tube(bm, crown_pts, crown_rads, segs=28, cap_ends=True)
    set_uv_patch(bm, crown_faces, UV_INDIGO_DARK, mat_index=0)

    # Crimson silk ribbon band
    _, band_faces = add_lofted_tube(bm, [mathutils.Vector((0, 0, -0.025)), mathutils.Vector((0, 0, 0.088))], [(0.274, 0.251), (0.266, 0.244)], segs=28, cap_ends=True)
    set_uv_patch(bm, band_faces, UV_PROMO_RED, mat_index=0)

    # Beveled golden buckle
    for pos, dim in [
        ((0.0, 0.255, 0.074), (0.145, 0.028, 0.025)),
        ((0.0, 0.255, -0.012), (0.145, 0.028, 0.025)),
        ((-0.060, 0.255, 0.031), (0.025, 0.028, 0.112)),
        ((0.060, 0.255, 0.031), (0.025, 0.028, 0.112)),
        ((0.024, 0.260, 0.031), (0.070, 0.018, 0.019)),
    ]:
        cf = add_beveled_box(bm, pos, dim, bevel_w=0.004)
        set_uv_patch(bm, cf, UV_MARKET_YELLOW, mat_index=1)

    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.065), verts=bm.verts)
    obj = create_mesh_object("cosmetic_hat_tophat", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_hat_tophat.glb")


# ==============================================================================
# 5. HAT BUCKET (Balde furado amassado com alça - stamped ribs, holes, wooden grip)
# ==============================================================================
def build_hat_bucket():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    segs = 26
    z_levels = [-0.06, 0.02, 0.08, 0.11, 0.18, 0.23, 0.26, 0.32]
    radii = [0.305, 0.288, 0.275, 0.282, 0.260, 0.248, 0.255, 0.232]  # stamped bucket ridges!
    rings = []
    for zi, (z, r) in enumerate(zip(z_levels, radii)):
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            dent = 0.0
            if 1 <= zi <= 6:
                dent -= 0.040 * math.exp(-((ang - 1.15) ** 2) / 0.22)
                dent -= 0.035 * math.exp(-((ang - 4.15) ** 2) / 0.20)
            rr = r + dent
            ring.append(bm.verts.new((math.cos(ang) * rr * 1.02, math.sin(ang) * rr * 0.96, z)))
        rings.append(ring)

    side_faces = []
    for zi in range(len(z_levels) - 1):
        r0, r1 = rings[zi], rings[zi + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            if zi in (1, 2) and s in (4, 5):
                continue
            if zi in (5, 6) and s in (11, 12):
                continue
            side_faces.append(bm.faces.new((r0[s], r0[sn], r1[sn], r1[s])))
    top_face = bm.faces.new(rings[-1])
    all_bucket = side_faces + [top_face]
    bmesh.ops.recalc_face_normals(bm, faces=all_bucket)

    rust_faces, tin_faces = [], []
    for f in all_bucket:
        c = f.calc_center_median()
        if (c.z > 0.21 and c.x < -0.04) or (c.z < 0.06 and c.x > 0.09 and c.y > 0.12):
            rust_faces.append(f)
        else:
            tin_faces.append(f)
    set_uv_patch(bm, tin_faces, UV_TILE_BASE, mat_index=0)
    set_uv_patch(bm, rust_faces, UV_TERRACOTTA_BASE, mat_index=0)

    rim_faces = add_torus_ring(bm, (0, 0, -0.06), 0.305, 0.016, major_segs=26, minor_segs=8)
    set_uv_patch(bm, rim_faces, UV_TILE_LIGHT, mat_index=0)

    # Riveted side lugs + bent wire handle + wooden handle grip
    for sx in (-1.0, 1.0):
        lf = add_beveled_box(bm, (sx * 0.295, 0.0, 0.045), (0.025, 0.045, 0.055), bevel_w=0.005)
        set_uv_patch(bm, lf, UV_TILE_LIGHT, mat_index=1)

    handle_pts = []
    for k in range(13):
        t = k / 12.0
        ang = math.pi * (1.0 - t)
        x = math.cos(ang) * 0.315
        y = math.sin(ang) * 0.34 + 0.025 * math.sin(2.0 * math.pi * t)
        z = 0.045 - math.sin(ang) * 0.14 + 0.018 * math.cos(3.0 * math.pi * t)
        handle_pts.append(mathutils.Vector((x, y, z)))
    _, handle_faces = add_lofted_tube(bm, handle_pts, [0.011] * len(handle_pts), segs=8, cap_ends=True)
    set_uv_patch(bm, handle_faces, UV_TILE_LIGHT, mat_index=1)

    # Wooden cylinder grip on handle
    grip_pts = [handle_pts[5], handle_pts[6], handle_pts[7]]
    _, grip_faces = add_lofted_tube(bm, grip_pts, [0.024, 0.026, 0.024], segs=10, cap_ends=True)
    set_uv_patch(bm, grip_faces, UV_WOOD_BASE, mat_index=0)

    obj = create_mesh_object("cosmetic_hat_bucket", bm, mat_matte, mat_metal)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    sol = obj.modifiers.new(name="Solidify", type='SOLIDIFY')
    sol.thickness = 0.014
    sol.offset = 0.0
    bpy.ops.object.modifier_apply(modifier=sol.name)

    obj.location = (0.0, 0.0, 0.08)
    obj.rotation_euler = (math.radians(5.0), math.radians(-6.0), math.radians(-10.0))
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    finalize_and_export(obj, "cosmetic_hat_bucket.glb")


# ==============================================================================
# 6. BEARD CLASSIC (Clássica volumosa - flowing sculpted locks, ZERO spheres!)
# ==============================================================================
def build_beard_classic():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    # Lush sculpted jaw & beard locks sweeping from cheeks down into layered curled tips
    locks = [
        # Center main wavy hero lock (starts below mouth cutout at z=-0.09)
        ([
            mathutils.Vector((0.0, 0.16, -0.09)),
            mathutils.Vector((0.0, 0.23, -0.17)),
            mathutils.Vector((0.01, 0.25, -0.26)),
            mathutils.Vector((0.0, 0.23, -0.34)),
            mathutils.Vector((-0.015, 0.26, -0.39)),
        ], [(0.11, 0.065), (0.125, 0.085), (0.105, 0.075), (0.068, 0.052), (0.026, 0.022)], UV_CREAM_LIGHT),
        # Left & Right inner mid locks
        ([
            mathutils.Vector((-0.11, 0.15, -0.06)),
            mathutils.Vector((-0.14, 0.21, -0.15)),
            mathutils.Vector((-0.13, 0.22, -0.25)),
            mathutils.Vector((-0.09, 0.20, -0.32)),
        ], [(0.085, 0.060), (0.095, 0.075), (0.082, 0.065), (0.032, 0.025)], UV_CREAM_BASE),
        ([
            mathutils.Vector((0.11, 0.15, -0.06)),
            mathutils.Vector((0.14, 0.21, -0.15)),
            mathutils.Vector((0.13, 0.22, -0.25)),
            mathutils.Vector((0.09, 0.20, -0.32)),
        ], [(0.085, 0.060), (0.095, 0.075), (0.082, 0.065), (0.032, 0.025)], UV_CREAM_BASE),
        # Left & Right sweeping cheek/sideburn locks wrapping around jaw
        ([
            mathutils.Vector((-0.25, 0.04, 0.13)),
            mathutils.Vector((-0.27, 0.13, 0.02)),
            mathutils.Vector((-0.25, 0.17, -0.11)),
            mathutils.Vector((-0.21, 0.17, -0.21)),
            mathutils.Vector((-0.17, 0.18, -0.27)),
        ], [(0.065, 0.055), (0.095, 0.075), (0.092, 0.075), (0.068, 0.058), (0.024, 0.022)], UV_CREAM_LIGHT),
        ([
            mathutils.Vector((0.25, 0.04, 0.13)),
            mathutils.Vector((0.27, 0.13, 0.02)),
            mathutils.Vector((0.25, 0.17, -0.11)),
            mathutils.Vector((0.21, 0.17, -0.21)),
            mathutils.Vector((0.17, 0.18, -0.27)),
        ], [(0.065, 0.055), (0.095, 0.075), (0.092, 0.075), (0.068, 0.058), (0.024, 0.022)], UV_CREAM_LIGHT),
    ]
    for pts, rads, uv in locks:
        f = add_sculpted_lock(bm, pts, rads, segs=12, profile='ALMOND', ridge_depth=0.22)
        set_uv_patch(bm, f, uv, mat_index=0)

    # Flowing arched mustache wings meeting seamlessly at center under nose
    for sx in (-1.0, 1.0):
        pts = [
            mathutils.Vector((0.0, 0.255, 0.058)),
            mathutils.Vector((sx * 0.08, 0.262, 0.052)),
            mathutils.Vector((sx * 0.18, 0.238, 0.026)),
            mathutils.Vector((sx * 0.29, 0.195, 0.015)),
            mathutils.Vector((sx * 0.37, 0.175, 0.048)),
        ]
        rads = [(0.048, 0.045), (0.068, 0.060), (0.072, 0.062), (0.052, 0.046), (0.022, 0.020)]
        f = add_sculpted_lock(bm, pts, rads, segs=12, profile='ALMOND', ridge_depth=0.20)
        set_uv_patch(bm, f, UV_CREAM_LIGHT, mat_index=0)

    obj = create_mesh_object("cosmetic_beard_classic", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_beard_classic.glb")


# ==============================================================================
# 7. BEARD MUSTACHE (Bigode postiço enorme - sculpted handlebar & pointed goatee)
# ==============================================================================
def build_beard_mustache():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    for sx in (-1.0, 1.0):
        pts = [
            mathutils.Vector((0.0, 0.262, 0.048)),
            mathutils.Vector((sx * 0.09, 0.270, 0.044)),
            mathutils.Vector((sx * 0.21, 0.255, 0.018)),
            mathutils.Vector((sx * 0.33, 0.228, 0.022)),
            mathutils.Vector((sx * 0.42, 0.218, 0.076)),
            mathutils.Vector((sx * 0.40, 0.220, 0.128)),
            mathutils.Vector((sx * 0.34, 0.222, 0.118)),
        ]
        rads = [(0.052, 0.048), (0.078, 0.070), (0.086, 0.076), (0.068, 0.060), (0.052, 0.045), (0.034, 0.030), (0.016, 0.015)]
        f = add_sculpted_lock(bm, pts, rads, segs=12, profile='ALMOND', ridge_depth=0.18)
        set_uv_patch(bm, f, UV_WOOD_BASE, mat_index=0)

    # Sculpted pointed soul-patch goatee under lower lip (no sphere!)
    goatee_pts = [
        mathutils.Vector((0.0, 0.215, -0.095)),
        mathutils.Vector((0.0, 0.232, -0.128)),
        mathutils.Vector((0.0, 0.225, -0.172)),
    ]
    gf = add_sculpted_lock(bm, goatee_pts, [(0.042, 0.032), (0.046, 0.036), (0.020, 0.018)], segs=10, profile='ALMOND')
    set_uv_patch(bm, gf, UV_WOOD_DARK, mat_index=0)

    obj = create_mesh_object("cosmetic_beard_mustache", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_beard_mustache.glb", make_way_for_the_mouth)


# ==============================================================================
# 8. BEARD BRAIDED (Trançada curta com anéis dourados - true twisted double-helix braids!)
# ==============================================================================
def build_beard_braided():
    clear_scene()
    mat_matte, mat_metal = make_palette_materials()
    bm = bmesh.new()

    # Flowing sculpted mustache + cropped sculpted cheek-and-chin locks
    for sx in (-1.0, 1.0):
        # Mustache wing
        m_pts = [
            mathutils.Vector((0.0, 0.255, 0.056)),
            mathutils.Vector((sx * 0.09, 0.258, 0.048)),
            mathutils.Vector((sx * 0.19, 0.228, 0.016)),
            mathutils.Vector((sx * 0.27, 0.180, -0.015)),
        ]
        mf = add_sculpted_lock(bm, m_pts, [(0.048, 0.042), (0.062, 0.052), (0.058, 0.048), (0.026, 0.024)], segs=10, profile='ALMOND')
        set_uv_patch(bm, mf, UV_CREAM_LIGHT, mat_index=0)

        # Cheek sideburn lock flowing into braid root
        c_pts = [
            mathutils.Vector((sx * 0.24, 0.05, 0.11)),
            mathutils.Vector((sx * 0.25, 0.14, 0.01)),
            mathutils.Vector((sx * 0.19, 0.19, -0.07)),
            mathutils.Vector((sx * 0.11, 0.215, -0.10)),
        ]
        cf = add_sculpted_lock(bm, c_pts, [(0.058, 0.050), (0.078, 0.065), (0.070, 0.058), (0.042, 0.038)], segs=10, profile='ALMOND')
        set_uv_patch(bm, cf, UV_CREAM_BASE, mat_index=0)

        # TRUE TWISTED DOUBLE-HELIX BRAID (2 interwoven spiral strands!)
        bx, by = sx * 0.108, 0.218
        for strand in (0, 1):
            phase0 = math.pi * strand
            s_pts = []
            s_rads = []
            steps = 9
            for k in range(steps):
                t = k / (steps - 1)
                ang = phase0 + t * 2.5 * math.pi * sx
                z = -0.075 - t * 0.165
                r_twist = 0.022 * (1.0 - 0.15 * t)
                s_pts.append(mathutils.Vector((bx + math.cos(ang) * r_twist, by + math.sin(ang) * r_twist * 0.85, z)))
                s_rads.append((0.034, 0.026))
            bf = add_sculpted_lock(bm, s_pts, s_rads, segs=8, profile='ALMOND', tip_cap=False)
            set_uv_patch(bm, bf, UV_CREAM_LIGHT if strand == 0 else UV_CREAM_BASE, mat_index=0)

        # Beveled chunky brass ring clasping the braid
        ring_verts = []
        ring_segs = 10
        r_out, r_in, z_top, z_bot = 0.058, 0.034, -0.212, -0.248
        # Build clean octagonal cuff with beveled edges
        before_r = set(bm.faces)
        prof = [(r_in, z_bot), (r_out, z_bot), (r_out, z_top), (r_in, z_top)]
        rings_b = []
        for s in range(ring_segs):
            a = 2.0 * math.pi * s / ring_segs
            ca, sa = math.cos(a), math.sin(a)
            rings_b.append([bm.verts.new((bx + ca * pr, by + sa * pr, pz)) for pr, pz in prof])
        ring_edges = []
        for s in range(ring_segs):
            sn = (s + 1) % ring_segs
            for p in range(4):
                pn = (p + 1) % 4
                f = bm.faces.new((rings_b[s][p], rings_b[sn][p], rings_b[sn][pn], rings_b[s][pn]))
                ring_edges.extend(f.edges)
        bmesh.ops.bevel(bm, geom=list(dict.fromkeys(ring_edges)), offset=0.004, segments=1, affect='EDGES', clamp_overlap=True)
        ring_faces = [f for f in bm.faces if f not in before_r]
        bmesh.ops.recalc_face_normals(bm, faces=ring_faces)
        set_uv_patch(bm, ring_faces, UV_MARKET_YELLOW, mat_index=1)

        # Sculpted flared brush-tassel tip below ring
        tassel_pts = [
            mathutils.Vector((bx, by, -0.240)),
            mathutils.Vector((bx, by, -0.275)),
            mathutils.Vector((bx + sx * 0.008, by + 0.010, -0.320)),
        ]
        tf = add_sculpted_lock(bm, tassel_pts, [(0.038, 0.034), (0.048, 0.042), (0.020, 0.018)], segs=10, profile='ALMOND')
        set_uv_patch(bm, tf, UV_CREAM_LIGHT, mat_index=0)

    # Low sculpted chin bridge (leaves buck teeth & mouth cleanly visible)
    chin_pts = [
        mathutils.Vector((-0.10, 0.20, -0.13)),
        mathutils.Vector((0.0, 0.22, -0.15)),
        mathutils.Vector((0.10, 0.20, -0.13)),
    ]
    chf = add_sculpted_lock(bm, chin_pts, [(0.045, 0.035), (0.058, 0.046), (0.045, 0.035)], segs=10, profile='ALMOND')
    set_uv_patch(bm, chf, UV_CREAM_BASE, mat_index=0)

    obj = create_mesh_object("cosmetic_beard_braided", bm, mat_matte, mat_metal)
    finalize_and_export(obj, "cosmetic_beard_braided.glb", make_way_for_the_mouth)


def main():
    build_hat_pointy()
    build_hat_cone()
    build_hat_chef()
    build_hat_tophat()
    build_hat_bucket()
    build_beard_classic()
    build_beard_mustache()
    build_beard_braided()


if __name__ == "__main__":
    main()
