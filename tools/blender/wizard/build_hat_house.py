import bpy
import bmesh
import math
import mathutils
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
PALETTE_PATH = os.path.join(ROOT, "assets", "materials", "palette_atlas.png")
OUT_GLB = os.path.join(ROOT, "assets", "models", "prop_hat_house.glb")

# Palette Atlas Blender UV centers (512x512, within +-0.015)
UV_WOOD_BASE = (0.125, 0.875)
UV_WOOD_DARK = (0.125, 0.78125)
UV_TERRACOTTA_BASE = (0.375, 0.875)
UV_TERRACOTTA_DARK = (0.375, 0.78125)
UV_CREAM_LIGHT = (0.625, 0.96875)
UV_CREAM_BASE = (0.625, 0.875)
UV_CREAM_DARK = (0.625, 0.78125)

UV_MINT_LIGHT = (0.125, 0.71875)
UV_MINT_BASE = (0.125, 0.625)
UV_MINT_DARK = (0.125, 0.53125)
UV_MARKET_YELLOW = (0.375, 0.625)
UV_TILE_LIGHT = (0.875, 0.71875)
UV_TILE_BASE = (0.875, 0.625)
UV_TILE_DARK = (0.875, 0.53125)

UV_AMBER_LIGHT = (0.375, 0.46875)


def make_materials():
    img = bpy.data.images.load(PALETTE_PATH)
    img.name = "palette_atlas"

    def make_mat(name, roughness, metallic, emission_strength=0.0):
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
        if emission_strength > 0.0:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emission_strength
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    return (
        make_mat("mat_house_matte", roughness=0.82, metallic=0.0),
        make_mat("mat_house_metal", roughness=0.35, metallic=0.80),
        make_mat("mat_house_glow", roughness=0.25, metallic=0.0, emission_strength=1.5),
    )


def set_uv(bm, faces, uv_center, mat_index=0, half_size=0.004):
    uv_layer = bm.loops.layers.uv.verify()
    cu, cv = uv_center
    offs = [(-half_size, -half_size), (half_size, -half_size), (half_size, half_size), (-half_size, half_size)]
    for f in faces:
        f.material_index = mat_index
        f.smooth = True
        for i, loop in enumerate(f.loops):
            ou, ov = offs[i % 4]
            loop[uv_layer].uv = (cu + ou, cv + ov)


def create_obj(name, bm, mats):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    for m in mats:
        obj.data.materials.append(m)
    return obj


def add_beveled_box(bm, pos, dim, rot_euler=(0.0, 0.0, 0.0), bevel_w=0.03, segs=1):
    before = set(bm.faces)
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    mat = (
        mathutils.Matrix.Translation(pos)
        @ mathutils.Euler(rot_euler).to_matrix().to_4x4()
        @ mathutils.Matrix.Diagonal((dim[0], dim[1], dim[2], 1.0))
    )
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    bmesh.ops.bevel(bm, geom=list({e for v in verts for e in v.link_edges}), offset=bevel_w, segments=segs, affect='EDGES', clamp_overlap=True)
    return [f for f in bm.faces if f not in before]


def add_lofted_tube(bm, points, radii, segs=18, cap_ends=True):
    rings = []
    n = len(points)
    prev_up = mathutils.Vector((0.0, 1.0, 0.0))
    for i, (pt, rad) in enumerate(zip(points, radii)):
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
            ring.append(bm.verts.new(pt + side * (math.cos(ang) * rx) + up * (math.sin(ang) * ry)))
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


def build_plinth_and_chimney(mats):
    bm = bmesh.new()

    # Chamfered cobblestone plinth base (Z=0..0.38)
    _, plinth_faces = add_lofted_tube(
        bm,
        [mathutils.Vector((0, 0, 0.0)), mathutils.Vector((0, 0, 0.08)), mathutils.Vector((0, 0, 0.32)), mathutils.Vector((0, 0, 0.38))],
        [2.12, 2.16, 2.08, 1.98],
        segs=18,
        cap_ends=True,
    )
    set_uv(bm, plinth_faces, UV_TILE_BASE, mat_index=0)

    # Chunky stepped stone doorstep in front (+Y)
    sf1 = add_beveled_box(bm, (0.0, 2.08, 0.10), (1.65, 0.68, 0.20), bevel_w=0.04)
    set_uv(bm, sf1, UV_TILE_LIGHT, mat_index=0)
    sf2 = add_beveled_box(bm, (0.0, 2.28, 0.05), (1.42, 0.42, 0.10), bevel_w=0.03)
    set_uv(bm, sf2, UV_TILE_BASE, mat_index=0)

    # Crooked stone chimney rising through the hat roof on back-left (-X, -Y)
    ch_pts = [
        mathutils.Vector((-1.22, -0.42, 3.25)),
        mathutils.Vector((-1.32, -0.46, 4.35)),
        mathutils.Vector((-1.38, -0.48, 5.20)),
        mathutils.Vector((-1.38, -0.48, 5.38)),
    ]
    _, ch_faces = add_lofted_tube(bm, ch_pts, [0.34, 0.29, 0.27, 0.37], segs=12, cap_ends=True)
    set_uv(bm, ch_faces, UV_TERRACOTTA_BASE, mat_index=0)

    # Stone chimney collar lip
    _, cap_faces = add_lofted_tube(
        bm,
        [mathutils.Vector((-1.38, -0.48, 5.22)), mathutils.Vector((-1.38, -0.48, 5.42))],
        [0.37, 0.35],
        segs=12,
        cap_ends=True,
    )
    set_uv(bm, cap_faces, UV_TILE_LIGHT, mat_index=0)

    return create_obj("CobblePlinth", bm, mats)


def build_walls(mats):
    bm = bmesh.new()

    # Rounded plaster cottage walls (Z=0.32..3.08)
    _, wall_faces = add_lofted_tube(
        bm,
        [mathutils.Vector((0, 0, 0.32)), mathutils.Vector((0, 0, 1.75)), mathutils.Vector((0, 0, 3.08))],
        [1.96, 1.88, 1.74],
        segs=20,
        cap_ends=True,
    )
    set_uv(bm, wall_faces, UV_CREAM_BASE, mat_index=0)

    # 6 chunky chamfered timber beam posts framing the cottage
    for k in range(6):
        ang = math.radians(32.0) + k * math.pi / 3.0
        # Skip beam directly on front door (+Y = pi/2)
        if abs(math.sin(ang) - 1.0) < 0.08:
            continue
        r = 1.88
        px, py = math.cos(ang) * r, math.sin(ang) * r
        bf = add_beveled_box(
            bm,
            (px, py, 1.65),
            (0.18, 0.16, 2.72),
            rot_euler=(math.radians(3.5 * math.sin(ang)), math.radians(-3.5 * math.cos(ang)), ang + math.pi * 0.5),
            bevel_w=0.025,
        )
        set_uv(bm, bf, UV_WOOD_DARK, mat_index=0)

    return create_obj("CottageWalls", bm, mats)


def build_door_and_windows(mats):
    bm = bmesh.new()

    # Front arched door (+Y)
    frame_f = add_beveled_box(bm, (0.0, 1.84, 0.96), (1.36, 0.28, 1.48), bevel_w=0.04)
    set_uv(bm, frame_f, UV_WOOD_DARK, mat_index=0)

    # Arch top of door frame
    _, arch_f = add_lofted_tube(
        bm,
        [mathutils.Vector((0.0, 1.72, 1.56)), mathutils.Vector((0.0, 1.98, 1.56))],
        [0.66, 0.66],
        segs=14,
        cap_ends=True,
    )
    set_uv(bm, arch_f, UV_WOOD_DARK, mat_index=0)

    # Recessed planked terracotta door leaf
    door_f = add_beveled_box(bm, (0.0, 1.93, 0.95), (1.06, 0.22, 1.38), bevel_w=0.03)
    set_uv(bm, door_f, UV_TERRACOTTA_BASE, mat_index=0)

    _, door_arch = add_lofted_tube(
        bm,
        [mathutils.Vector((0.0, 1.84, 1.56)), mathutils.Vector((0.0, 2.04, 1.56))],
        [0.53, 0.53],
        segs=14,
        cap_ends=True,
    )
    set_uv(bm, door_arch, UV_TERRACOTTA_BASE, mat_index=0)

    # Warm glowing transom window pane above door
    _, pane_f = add_lofted_tube(
        bm,
        [mathutils.Vector((0.0, 1.98, 1.56)), mathutils.Vector((0.0, 2.08, 1.56))],
        [0.24, 0.24],
        segs=12,
        cap_ends=True,
    )
    set_uv(bm, pane_f, UV_AMBER_LIGHT, mat_index=2)

    # Beveled brass doorknob
    knob_f = add_beveled_box(bm, (0.36, 2.08, 0.94), (0.11, 0.11, 0.11), bevel_w=0.03)
    set_uv(bm, knob_f, UV_MARKET_YELLOW, mat_index=1)

    # Two round glowing cottage windows on front-left and front-right
    for ang_deg in (-52.0, 52.0):
        ang = math.radians(90.0 + ang_deg)
        dir_xy = mathutils.Vector((math.cos(ang), math.sin(ang), 0.0))
        p_in = dir_xy * 1.72 + mathutils.Vector((0.0, 0.0, 1.78))
        p_out = dir_xy * 1.96 + mathutils.Vector((0.0, 0.0, 1.78))
        _, wf = add_lofted_tube(bm, [p_in, p_out], [0.42, 0.40], segs=14, cap_ends=True)
        set_uv(bm, wf, UV_WOOD_DARK, mat_index=0)

        p_glass_out = dir_xy * 2.00 + mathutils.Vector((0.0, 0.0, 1.78))
        _, gf = add_lofted_tube(bm, [p_in, p_glass_out], [0.30, 0.30], segs=12, cap_ends=True)
        set_uv(bm, gf, UV_AMBER_LIGHT, mat_index=2)

        # Window sill + cross-mullion bar
        rot_z = ang - math.pi * 0.5
        sill_pos = dir_xy * 1.96 + mathutils.Vector((0.0, 0.0, 1.38))
        sf = add_beveled_box(bm, sill_pos, (0.72, 0.24, 0.11), rot_euler=(0.0, 0.0, rot_z), bevel_w=0.025)
        set_uv(bm, sf, UV_WOOD_BASE, mat_index=0)

        mull_pos = dir_xy * 2.00 + mathutils.Vector((0.0, 0.0, 1.78))
        mf1 = add_beveled_box(bm, mull_pos, (0.58, 0.06, 0.06), rot_euler=(0.0, 0.0, rot_z), bevel_w=0.012)
        mf2 = add_beveled_box(bm, mull_pos, (0.06, 0.06, 0.58), rot_euler=(0.0, 0.0, rot_z), bevel_w=0.012)
        set_uv(bm, mf1 + mf2, UV_WOOD_DARK, mat_index=0)

    return create_obj("DoorAndWindows", bm, mats)


def build_hat_roof(mats):
    bm = bmesh.new()

    # Wide wavy wizard-hat roof brim with rolled wooden/gold trim lip (Z~2.95)
    segs = 26
    profile = [
        (1.65, 2.92),
        (2.75, 2.86),
        (3.04, 2.95),
        (3.04, 3.10),
        (2.75, 3.15),
        (1.78, 3.24),
    ]
    brim_rings = []
    for i in range(segs):
        ang = 2.0 * math.pi * i / segs
        wave = 0.14 * math.cos(2.0 * ang) + 0.08 * math.sin(ang)
        ring = []
        for r, z in profile:
            t = max(0.0, (r - 1.65) / 1.39)
            ring.append(bm.verts.new((math.cos(ang) * r, math.sin(ang) * r, z + wave * t)))
        brim_rings.append(ring)

    top_f, rim_f, under_f = [], [], []
    for i in range(segs):
        r0 = brim_rings[i]
        r1 = brim_rings[(i + 1) % segs]
        for p in range(len(profile)):
            pn = (p + 1) % len(profile)
            f = bm.faces.new((r0[p], r1[p], r1[pn], r0[pn]))
            if p in (0, 1):
                under_f.append(f)
            elif p == 2:
                rim_f.append(f)
            else:
                top_f.append(f)
    bmesh.ops.recalc_face_normals(bm, faces=top_f + rim_f + under_f)
    set_uv(bm, top_f, UV_MINT_BASE, mat_index=0)
    set_uv(bm, under_f, UV_MINT_DARK, mat_index=0)
    set_uv(bm, rim_f, UV_MARKET_YELLOW, mat_index=1)

    # Crooked layered wizard-hat roof cone with sculpted cloth fold pinches
    cone_pts = [
        mathutils.Vector((0.0, 0.0, 3.05)),
        mathutils.Vector((0.05, -0.02, 3.75)),
        mathutils.Vector((0.18, -0.06, 4.45)),   # fold 1
        mathutils.Vector((0.42, -0.10, 5.15)),
        mathutils.Vector((0.78, -0.14, 5.75)),   # fold 2
        mathutils.Vector((1.22, -0.16, 6.20)),
        mathutils.Vector((1.62, -0.16, 6.08)),
    ]
    cone_rads = [1.96, 1.62, 1.24, 0.96, 0.62, 0.28, 0.09]
    cone_rings, cone_faces = add_lofted_tube(bm, cone_pts, cone_rads, segs=22, cap_ends=True)
    for r_idx, pull in ((2, -0.14), (4, -0.10)):
        for v in cone_rings[r_idx]:
            if v.co.x > cone_pts[r_idx].x:
                v.co.x += pull
                v.co.z -= 0.07
    bmesh.ops.recalc_face_normals(bm, faces=cone_faces)
    set_uv(bm, cone_faces, UV_MINT_BASE, mat_index=0)

    return create_obj("HatRoof", bm, mats)


def build_roof_band_and_star(mats):
    bm = bmesh.new()

    # Terracotta hatband around roof base
    _, band_faces = add_lofted_tube(
        bm,
        [mathutils.Vector((0.02, -0.01, 3.12)), mathutils.Vector((0.04, -0.02, 3.55))],
        [1.98, 1.78],
        segs=22,
        cap_ends=True,
    )
    set_uv(bm, band_faces, UV_TERRACOTTA_BASE, mat_index=0)

    # Chunky beveled brass buckle on front (+Y) of hatband
    for pos, dim in [
        ((0.0, 1.88, 3.48), (0.64, 0.14, 0.11)),
        ((0.0, 1.92, 3.18), (0.64, 0.14, 0.11)),
        ((-0.26, 1.90, 3.33), (0.12, 0.14, 0.41)),
        ((0.26, 1.90, 3.33), (0.12, 0.14, 0.41)),
        ((0.10, 1.93, 3.33), (0.30, 0.10, 0.09)),
    ]:
        bf = add_beveled_box(bm, pos, dim, rot_euler=(math.radians(-14), 0.0, 0.0), bevel_w=0.02)
        set_uv(bm, bf, UV_MARKET_YELLOW, mat_index=1)

    # Cord + dangling 5-pointed gold star hanging from roof tip
    _, cord_f = add_lofted_tube(
        bm,
        [mathutils.Vector((1.62, -0.16, 6.08)), mathutils.Vector((1.62, -0.16, 5.55))],
        [0.035, 0.030],
        segs=8,
        cap_ends=True,
    )
    set_uv(bm, cord_f, UV_WOOD_DARK, mat_index=0)

    star_c = mathutils.Vector((1.62, -0.16, 5.32))
    sf = bm.verts.new(star_c + mathutils.Vector((0.0, 0.11, 0.0)))
    sb = bm.verts.new(star_c + mathutils.Vector((0.0, -0.11, 0.0)))
    rv = []
    for k in range(10):
        ang = math.radians(90.0) + k * math.pi / 5.0
        r = 0.28 if k % 2 == 0 else 0.12
        rv.append(bm.verts.new(star_c + mathutils.Vector((math.cos(ang) * r, 0.0, math.sin(ang) * r))))
    sfaces = []
    for k in range(10):
        kn = (k + 1) % 10
        sfaces.append(bm.faces.new((sf, rv[k], rv[kn])))
        sfaces.append(bm.faces.new((sb, rv[kn], rv[k])))
    bmesh.ops.recalc_face_normals(bm, faces=sfaces)
    set_uv(bm, sfaces, UV_MARKET_YELLOW, mat_index=1)

    return create_obj("RoofBandAndStar", bm, mats)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = make_materials()
    objs = [
        build_plinth_and_chimney(mats),
        build_walls(mats),
        build_door_and_windows(mats),
        build_hat_roof(mats),
        build_roof_band_and_star(mats),
    ]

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
        print(f"SUBMESH {obj.name}: tris={tris}")
        if tris > 4500:
            raise RuntimeError(f"{obj.name} exceeded 4500 tris: {tris}")

    bpy.ops.object.select_all(action='DESELECT')
    for obj in objs:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]

    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_materials='EXPORT',
        export_image_format='AUTO',
    )
    print(f"EXPORTED prop_hat_house.glb: total_tris={total_tris}, size={os.path.getsize(OUT_GLB)} bytes")
    if total_tris > 5000:
        raise RuntimeError(f"prop_hat_house.glb exceeded 5000 total tris: {total_tris}")


if __name__ == "__main__":
    main()
