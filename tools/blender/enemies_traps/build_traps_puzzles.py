import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

sys.path.insert(0, os.path.dirname(__file__))
import common


def _add_hollow_drum(bm, uv, inner_r, outer_r, depth, center=(0, 0, 0), rot=(0, 0, 0),
                     segs=24, color="cold_tile", mat_idx=0):
    rot_mat = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_mat = Matrix.Translation(Vector(center))
    xform = trans_mat @ rot_mat

    half_d = depth * 0.5
    rings = []
    profile = [
        (outer_r, half_d),
        (outer_r, -half_d),
        (inner_r, -half_d),
        (inner_r, half_d),
    ]
    for r, z in profile:
        ring = []
        for i in range(segs):
            ang = (2.0 * math.pi * i) / segs
            pt = xform @ Vector((r * math.cos(ang), r * math.sin(ang), z))
            ring.append(bm.verts.new(pt))
        rings.append(ring)

    before = set(bm.faces)
    for p_idx in range(4):
        p_next = (p_idx + 1) % 4
        for i in range(segs):
            i_next = (i + 1) % segs
            f = bm.faces.new((rings[p_idx][i], rings[p_idx][i_next], rings[p_next][i_next], rings[p_next][i]))
            f.material_index = mat_idx
            f.smooth = True
    faces = [f for f in bm.faces if f not in before]
    common.set_bm_uv(bm, uv, faces, color)
    return faces


def _finish(name, bm, mats):
    obj = common.new_bmesh_object(name, mats)
    common.finalize_bmesh(obj, bm, bevel_width=0.0, weighted_normal=True)
    return obj


def build_industrial_fan():
    common.reset_scene()
    mats = common.get_or_create_materials()
    hub_z = 0.88

    # 1. FanHousing (skids, A-frame gussets, drum shroud with rivets, rear cooling motor, top beacon)
    bm_h = bmesh.new()
    uv_h = bm_h.loops.layers.uv.new("UVMap")
    common.add_box(bm_h, uv_h, size=(1.48, 0.96, 0.11), center=(0, 0.0, 0.055), color="cold_tile_dark", mat_idx=0, bevel=0.025)
    for sx in (-1, 1):
        for sy in (-1, 1):
            common.add_box(bm_h, uv_h, size=(0.18, 0.18, 0.06), center=(sx * 0.68, sy * 0.42, 0.03), color="coral", mat_idx=0, bevel=0.015, bevel_segs=1)
        # Tapered A-frame side bracket + pivot cap
        common.add_box(bm_h, uv_h, size=(0.12, 0.46, 0.82), center=(sx * 0.72, 0.0, 0.50), color="cold_tile", mat_idx=0, bevel=0.02, bevel_segs=1)
        common.add_box(bm_h, uv_h, size=(0.14, 0.22, 0.24), center=(sx * 0.72, 0.0, 0.20), color="cold_tile_dark", mat_idx=0, bevel=0.015, bevel_segs=1)
        common.add_cone(bm_h, uv_h, r1=0.09, r2=0.09, depth=0.08, center=(sx * 0.78, 0.0, hub_z), rot=(0, math.radians(90), 0), color="cold_tile_light", mat_idx=1, segs=12, bevel_caps=0.01)

    _add_hollow_drum(bm_h, uv_h, inner_r=0.61, outer_r=0.73, depth=0.56, center=(0, 0.0, hub_z), rot=(math.radians(90), 0, 0), segs=24, color="cold_tile", mat_idx=0)
    common.add_torus(bm_h, uv_h, major_r=0.67, minor_r=0.044, center=(0, 0.28, hub_z), rot=(math.radians(90), 0, 0), color="market_yellow", mat_idx=0, major_segs=22, minor_segs=6)
    common.add_torus(bm_h, uv_h, major_r=0.67, minor_r=0.038, center=(0, -0.28, hub_z), rot=(math.radians(90), 0, 0), color="coral", mat_idx=0, major_segs=22, minor_segs=6)

    # Perimeter rivets around front bezel
    for ri in range(8):
        ang = ri * (math.pi * 0.25) + math.pi / 8.0
        common.add_uv_sphere(bm_h, uv_h, radius=0.022, center=(math.cos(ang) * 0.67, 0.315, hub_z + math.sin(ang) * 0.67), color="cold_tile_light", mat_idx=1, u_segs=6, v_segs=4)

    # Rear ribbed motor pod + top warning beacon
    common.add_cone(bm_h, uv_h, r1=0.22, r2=0.18, depth=0.34, center=(0, -0.22, hub_z), rot=(math.radians(90), 0, 0), color="cold_tile_dark", mat_idx=0, segs=14, bevel_caps=0.012)
    for fi in range(3):
        common.add_torus(bm_h, uv_h, major_r=0.21, minor_r=0.018, center=(0, -0.14 - fi * 0.08, hub_z), rot=(math.radians(90), 0, 0), color="cold_tile_light", mat_idx=1, major_segs=14, minor_segs=6)
    common.add_box(bm_h, uv_h, size=(0.24, 0.24, 0.08), center=(0, 0.0, 1.63), color="cold_tile_dark", mat_idx=0, bevel=0.015, bevel_segs=1)
    common.add_uv_sphere(bm_h, uv_h, radius=0.092, center=(0, 0.0, 1.71), scale=(1, 1, 1.1), color="amber_light", mat_idx=2, u_segs=12, v_segs=8)
    obj_housing = _finish("FanHousing", bm_h, mats)

    # 2. FanCage (protective wire cage front & rear)
    bm_c = bmesh.new()
    uv_c = bm_c.loops.layers.uv.new("UVMap")
    for cy_off in (0.34, -0.34):
        for cr in (0.24, 0.44):
            common.add_torus(bm_c, uv_c, major_r=cr, minor_r=0.016, center=(0, cy_off, hub_z), rot=(math.radians(90), 0, 0), color="cold_tile_light", mat_idx=1, major_segs=16, minor_segs=6)
        for ang in (0.0, math.pi * 0.5, math.pi * 0.25, -math.pi * 0.25):
            common.add_cone(bm_c, uv_c, r1=0.015, r2=0.015, depth=1.28, center=(0, cy_off, hub_z), rot=(0, ang, 0), color="cold_tile_light", mat_idx=1, segs=6)
    obj_cage = _finish("FanCage", bm_c, mats)

    # 3. Blades (separate rotating propeller at hub (0, 0.06, hub_z) with swept airfoil blades)
    bm_b = bmesh.new()
    uv_b = bm_b.loops.layers.uv.new("UVMap")
    common.add_cone(bm_b, uv_b, r1=0.145, r2=0.035, depth=0.24, center=(0, 0.06, 0), rot=(math.radians(-90), 0, 0), color="cold_tile_light", mat_idx=1, segs=14, bevel_caps=0.01)
    common.add_uv_sphere(bm_b, uv_b, radius=0.045, center=(0, 0.18, 0), color="coral", mat_idx=0, u_segs=10, v_segs=8)

    for bi in range(4):
        ang = bi * (math.pi * 0.5)
        rot_mat = Matrix.Rotation(ang, 4, "Y")
        # Swept curved propeller blade using add_curved_blade
        spine = [
            rot_mat @ Vector((0.12, 0.0, 0.0)),
            rot_mat @ Vector((0.32, 0.03, 0.04)),
            rot_mat @ Vector((0.50, 0.02, 0.05)),
        ]
        tip_spine = [
            rot_mat @ Vector((0.46, 0.02, 0.048)),
            rot_mat @ Vector((0.57, 0.01, 0.045)),
        ]
        up_v = rot_mat @ Vector((0.0, 1.0, -0.62))
        common.add_curved_blade(bm_b, uv_b, spine, widths=[0.11, 0.21, 0.19], thicknesses=[0.032, 0.028, 0.022], up_vec=up_v, color="market_yellow", mat_idx=0, segs_around=8)
        common.add_curved_blade(bm_b, uv_b, tip_spine, widths=[0.195, 0.15], thicknesses=[0.024, 0.016], up_vec=up_v, color="coral", mat_idx=0, segs_around=8)

    obj_blades = _finish("Blades", bm_b, mats)
    obj_blades.location = Vector((0.0, 0.06, hub_z))

    objs = [obj_housing, obj_cage, obj_blades]
    out_path = os.path.join(common.MODELS_DIR, "trap_industrial_fan.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count(objs), {o.name: common.tri_count([o]) for o in objs}


def build_spring_mine():
    common.reset_scene()
    mats = common.get_or_create_materials()

    # 1. MineBase
    bm_b = bmesh.new()
    uv_b = bm_b.loops.layers.uv.new("UVMap")
    common.add_cone(bm_b, uv_b, r1=0.49, r2=0.45, depth=0.09, center=(0, 0, 0.045), color="cold_tile_dark", mat_idx=0, segs=8, bevel_caps=0.015)
    common.add_cone(bm_b, uv_b, r1=0.28, r2=0.26, depth=0.04, center=(0, 0, 0.10), color="cold_tile", mat_idx=0, segs=14, bevel_caps=0.008)
    for i in range(8):
        ang = (2.0 * math.pi * i) / 8.0 + math.pi / 8.0
        common.add_cone(bm_b, uv_b, r1=0.030, r2=0.026, depth=0.035, center=(math.cos(ang) * 0.40, math.sin(ang) * 0.40, 0.098), color="cold_tile_light", mat_idx=1, segs=6)
        if i % 2 == 0:
            common.add_box(bm_b, uv_b, size=(0.14, 0.10, 0.06), center=(math.cos(ang) * 0.44, math.sin(ang) * 0.44, 0.035), rot=(0, 0, ang), color="market_yellow", mat_idx=0, bevel=0.012, bevel_segs=1)
    common.add_box(bm_b, uv_b, size=(0.10, 0.10, 0.05), center=(0, 0.43, 0.045), rot=(0, 0, math.radians(45)), color="coral", mat_idx=0, bevel=0.01, bevel_segs=1)
    obj_base = _finish("MineBase", bm_b, mats)

    # 2. MineSpring
    bm_s = bmesh.new()
    uv_s = bm_s.loops.layers.uv.new("UVMap")
    turns = 4.25
    steps = 54
    pts = []
    for s in range(steps + 1):
        t = s / steps
        ang = t * turns * 2.0 * math.pi
        r = 0.24 - 0.02 * math.sin(t * math.pi)
        z = 0.10 + t * 0.27
        pts.append((math.cos(ang) * r, math.sin(ang) * r, z))
    common.add_tube_along_points(bm_s, uv_s, pts, radii=0.042, color="cold_tile_light", mat_idx=1, segs=8, cap_ends=True)
    obj_spring = _finish("MineSpring", bm_s, mats)

    # 3. MinePad
    bm_p = bmesh.new()
    uv_p = bm_p.loops.layers.uv.new("UVMap")
    common.add_cone(bm_p, uv_p, r1=0.43, r2=0.40, depth=0.075, center=(0, 0, 0.39), color="coral", mat_idx=0, segs=20, bevel_caps=0.016)
    common.add_torus(bm_p, uv_p, major_r=0.41, minor_r=0.032, center=(0, 0, 0.39), color="market_yellow", mat_idx=0, major_segs=20, minor_segs=8)
    for i in range(4):
        ang = i * (math.pi * 0.5) + math.pi * 0.25
        common.add_box(bm_p, uv_p, size=(0.14, 0.09, 0.03), center=(math.cos(ang) * 0.27, math.sin(ang) * 0.27, 0.435), rot=(0, 0, ang), color="market_yellow", mat_idx=0, bevel=0.008, bevel_segs=1)
    common.add_torus(bm_p, uv_p, major_r=0.185, minor_r=0.022, center=(0, 0, 0.438), color="amber_light", mat_idx=2, major_segs=18, minor_segs=6)
    common.add_uv_sphere(bm_p, uv_p, radius=0.165, center=(0, 0, 0.425), scale=(1.0, 1.0, 0.58), color="coral_light", mat_idx=0, u_segs=16, v_segs=10)
    obj_pad = _finish("MinePad", bm_p, mats)

    objs = [obj_base, obj_spring, obj_pad]
    out_path = os.path.join(common.MODELS_DIR, "trap_spring_mine.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count(objs), {o.name: common.tri_count([o]) for o in objs}


def build_conveyor():
    common.reset_scene()
    mats = common.get_or_create_materials()

    # Exact footprint: 4.0m long (Y: -2.0..+2.0) x 1.6m wide (X: -0.8..+0.8)
    # 1. ConveyorFrame
    bm_f = bmesh.new()
    uv_f = bm_f.loops.layers.uv.new("UVMap")
    for sx in (-1, 1):
        for ly in (-1.65, 0.0, 1.65):
            common.add_box(bm_f, uv_f, size=(0.16, 0.22, 0.16), center=(sx * 0.66, ly, 0.08), color="cold_tile_dark", mat_idx=0, bevel=0.018, bevel_segs=1)
            common.add_box(bm_f, uv_f, size=(0.20, 0.26, 0.04), center=(sx * 0.66, ly, 0.02), color="cold_tile_light", mat_idx=1, bevel=0.008, bevel_segs=1)
        common.add_box(bm_f, uv_f, size=(0.13, 3.84, 0.22), center=(sx * 0.725, 0.0, 0.22), color="mint", mat_idx=0, bevel=0.022, bevel_segs=1)
        common.add_box(bm_f, uv_f, size=(0.07, 3.70, 0.06), center=(sx * 0.725, 0.0, 0.345), color="market_yellow", mat_idx=0, bevel=0.012, bevel_segs=1)
        for sy in (-1, 1):
            common.add_box(bm_f, uv_f, size=(0.16, 0.14, 0.24), center=(sx * 0.72, sy * 1.93, 0.22), color="coral", mat_idx=0, bevel=0.018, bevel_segs=1)
        # Side roller bearing caps along rails
        for ry in (-1.86, -0.90, 0.0, 0.90, 1.86):
            common.add_cone(bm_f, uv_f, r1=0.042, r2=0.042, depth=0.03, center=(sx * 0.79, ry, 0.20), rot=(0, math.radians(90), 0), color="cold_tile_light", mat_idx=1, segs=8)

    common.add_box(bm_f, uv_f, size=(0.10, 0.38, 0.22), center=(0.72, -1.55, 0.24), color="cold_tile_dark", mat_idx=0, bevel=0.015, bevel_segs=1)
    common.add_uv_sphere(bm_f, uv_f, radius=0.032, center=(0.768, -1.55, 0.28), color="acid_green_light", mat_idx=2, u_segs=8, v_segs=6)
    obj_frame = _finish("ConveyorFrame", bm_f, mats)

    # 2. ConveyorBelt (exposed rollers + belt track + slats + +Y chevron arrows)
    bm_b = bmesh.new()
    uv_b = bm_b.loops.layers.uv.new("UVMap")
    for ry, rad in [(-1.86, 0.115), (1.86, 0.115)] + [(-1.35 + i * 0.45, 0.065) for i in range(7)]:
        common.add_cone(bm_b, uv_b, r1=rad, r2=rad, depth=1.34, center=(0, ry, 0.19 if rad > 0.1 else 0.14), rot=(0, math.radians(90), 0), color="cold_tile_light", mat_idx=1, segs=12, bevel_caps=0.0)
    common.add_box(bm_b, uv_b, size=(1.32, 3.72, 0.12), center=(0, 0.0, 0.22), color="cold_tile_dark", mat_idx=0, bevel=0.018, bevel_segs=1)
    for i in range(10):
        common.add_box(bm_b, uv_b, size=(1.24, 0.055, 0.025), center=(0, -1.62 + i * 0.36, 0.288), color="cold_tile", mat_idx=0, bevel=0.006, bevel_segs=1)
    for ay in (-1.20, -0.40, 0.40, 1.20):
        for sx in (-1, 1):
            common.add_box(bm_b, uv_b, size=(0.38, 0.11, 0.035), center=(sx * 0.13, ay - 0.09, 0.305), rot=(0, 0, sx * math.radians(-38)), color="amber_light", mat_idx=2, bevel=0.008, bevel_segs=1)
    obj_belt = _finish("ConveyorBelt", bm_b, mats)

    objs = [obj_frame, obj_belt]
    out_path = os.path.join(common.MODELS_DIR, "trap_conveyor.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count(objs), {o.name: common.tri_count([o]) for o in objs}


def build_weight_plate_door():
    common.reset_scene()
    mats = common.get_or_create_materials()

    # 1. DoorFrame
    bm_f = bmesh.new()
    uv_f = bm_f.loops.layers.uv.new("UVMap")
    for sx in (-1, 1):
        common.add_box(bm_f, uv_f, size=(0.56, 0.58, 2.75), center=(sx * 1.38, 0.0, 1.375), color="cold_tile", mat_idx=0, bevel=0.025)
        common.add_box(bm_f, uv_f, size=(0.64, 0.68, 0.28), center=(sx * 1.38, 0.0, 0.14), color="market_yellow", mat_idx=0, bevel=0.022, bevel_segs=1)
        common.add_box(bm_f, uv_f, size=(0.66, 0.70, 0.10), center=(sx * 1.38, 0.0, 0.29), color="coral", mat_idx=0, bevel=0.015, bevel_segs=1)
        # Hydraulic piston cylinders on upper frame shoulders
        common.add_cone(bm_f, uv_f, r1=0.09, r2=0.09, depth=0.65, center=(sx * 1.38, 0.0, 2.95), color="cold_tile_light", mat_idx=1, segs=12, bevel_caps=0.01)
    common.add_box(bm_f, uv_f, size=(2.24, 0.50, 0.045), center=(0, 0.0, 0.0225), color="cold_tile_dark", mat_idx=0, bevel=0.01, bevel_segs=1)
    # Overhead hydraulic header lintel with chamfered corner gussets, bolts, & warning stripes
    common.add_box(bm_f, uv_f, size=(3.48, 0.64, 0.56), center=(0, 0.0, 2.83), color="cold_tile_dark", mat_idx=0, bevel=0.035, bevel_segs=2)
    common.add_box(bm_f, uv_f, size=(3.56, 0.68, 0.12), center=(0, 0.0, 3.12), color="market_yellow", mat_idx=0, bevel=0.022, bevel_segs=1)
    common.add_box(bm_f, uv_f, size=(3.52, 0.66, 0.07), center=(0, 0.0, 2.57), color="coral", mat_idx=0, bevel=0.015, bevel_segs=1)
    for sx in (-1, 1):
        # Angled chamfered corner brackets & warning stripes on lintel ends
        common.add_box(bm_f, uv_f, size=(0.36, 0.68, 0.44), center=(sx * 1.48, 0.0, 2.84), color="cold_tile", mat_idx=0, bevel=0.024, bevel_segs=1)
        for wz in (2.74, 2.94):
            common.add_box(bm_f, uv_f, size=(0.24, 0.70, 0.07), center=(sx * 1.48, 0.0, wz), color="market_yellow" if wz > 2.8 else "coral", mat_idx=0, bevel=0.01, bevel_segs=1)
        # Heavy metallic hex bolts across front & back of lintel
        for sy in (-1, 1):
            for bx in (-1.22, -0.86, 0.86, 1.22):
                common.add_cone(bm_f, uv_f, r1=0.034, r2=0.030, depth=0.04, center=(bx, sy * 0.33, 2.84), rot=(math.radians(90), 0, 0), color="cold_tile_light", mat_idx=1, segs=6)
    for sy in (-1, 1):
        for lx, lcol in [(-0.42, "acid_green_light"), (0.0, "amber_light"), (0.42, "coral_light")]:
            common.add_box(bm_f, uv_f, size=(0.32, 0.05, 0.22), center=(lx, sy * 0.31, 2.84), color="cold_tile", mat_idx=0, bevel=0.010, bevel_segs=1)
            common.add_box(bm_f, uv_f, size=(0.24, 0.06, 0.15), center=(lx, sy * 0.33, 2.84), color=lcol, mat_idx=2, bevel=0.010, bevel_segs=1)
    obj_frame = _finish("DoorFrame", bm_f, mats)

    # 2. DoorLeaf
    bm_l = bmesh.new()
    uv_l = bm_l.loops.layers.uv.new("UVMap")
    common.add_box(bm_l, uv_l, size=(2.20, 0.18, 2.50), center=(0, 0.0, 1.28), color="mint", mat_idx=0, bevel=0.02, bevel_segs=1)
    for bz, bcol in [(0.35, "coral"), (0.55, "market_yellow"), (2.15, "market_yellow"), (2.35, "coral")]:
        common.add_box(bm_l, uv_l, size=(2.12, 0.22, 0.12), center=(0, 0.0, bz), color=bcol, mat_idx=0, bevel=0.014, bevel_segs=1)
    # Vertical corrugated armor ribs
    for rx in (-0.75, -0.38, 0.38, 0.75):
        common.add_box(bm_l, uv_l, size=(0.08, 0.21, 1.48), center=(rx, 0.0, 1.35), color="mint_dark", mat_idx=0, bevel=0.01, bevel_segs=1)
    for sy in (-1, 1):
        common.add_torus(bm_l, uv_l, major_r=0.34, minor_r=0.045, center=(0, sy * 0.11, 1.36), rot=(math.radians(90), 0, 0), color="cold_tile_light", mat_idx=1, major_segs=18, minor_segs=6)
        common.add_uv_sphere(bm_l, uv_l, radius=0.14, center=(0, sy * 0.11, 1.36), scale=(1, 0.4, 1), color="amber_light", mat_idx=2, u_segs=12, v_segs=8)
    obj_leaf = _finish("DoorLeaf", bm_l, mats)

    # 3. WeightPlateBase (+Y front side at Y=1.95)
    plate_y = 1.95
    bm_b = bmesh.new()
    uv_b = bm_b.loops.layers.uv.new("UVMap")
    common.add_box(bm_b, uv_b, size=(0.16, 1.15, 0.055), center=(0, 0.78, 0.0275), color="cold_tile_dark", mat_idx=0, bevel=0.012, bevel_segs=1)
    common.add_box(bm_b, uv_b, size=(0.06, 1.12, 0.065), center=(0, 0.78, 0.0325), color="amber_light", mat_idx=2, bevel=0.008, bevel_segs=1)
    common.add_box(bm_b, uv_b, size=(1.50, 1.50, 0.09), center=(0, plate_y, 0.045), color="cold_tile_dark", mat_idx=0, bevel=0.022, bevel_segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            common.add_box(bm_b, uv_b, size=(0.24, 0.24, 0.11), center=(sx * 0.66, plate_y + sy * 0.66, 0.055), color="market_yellow", mat_idx=0, bevel=0.016, bevel_segs=1)
    obj_base = _finish("WeightPlateBase", bm_b, mats)

    # 4. WeightPlatePad (pivoted at (0, 1.95, 0))
    bm_p = bmesh.new()
    uv_p = bm_p.loops.layers.uv.new("UVMap")
    common.add_box(bm_p, uv_p, size=(1.22, 1.22, 0.075), center=(0, 0, 0.115), color="coral", mat_idx=0, bevel=0.018, bevel_segs=1)
    common.add_box(bm_p, uv_p, size=(1.02, 1.02, 0.025), center=(0, 0, 0.155), color="cold_tile_light", mat_idx=1, bevel=0.01, bevel_segs=1)
    common.add_torus(bm_p, uv_p, major_r=0.38, minor_r=0.028, center=(0, 0, 0.172), color="acid_green_light", mat_idx=2, major_segs=18, minor_segs=6)
    for sx in (-0.16, 0.16):
        common.add_box(bm_p, uv_p, size=(0.14, 0.26, 0.02), center=(sx, 0, 0.172), color="market_yellow", mat_idx=0, bevel=0.008, bevel_segs=1)
    obj_pad = _finish("WeightPlatePad", bm_p, mats)
    obj_pad.location = Vector((0.0, plate_y, 0.0))

    objs = [obj_frame, obj_leaf, obj_base, obj_pad]
    out_path = os.path.join(common.MODELS_DIR, "puzzle_weight_plate_door.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count(objs), {o.name: common.tri_count([o]) for o in objs}


def build_weight_plate_door_trim():
    """What the door wears once: the blocks that fill the way in around it, the notice and the lit lamp."""
    common.reset_scene()
    mats = common.get_or_create_materials()

    # 1. Surround. It may not leave its colliders in weight_plate_door.tscn: two sides of
    # 0.4 x 3.5 x 0.3 m and a top of 3.2 x 0.32 x 0.3 m.
    bm_s = bmesh.new()
    uv_s = bm_s.loops.layers.uv.new("UVMap")
    tones = ("terracotta", "terracotta", "terracotta_light", "terracotta", "terracotta", "terracotta_dark")
    # The mortar behind the chamfers, or light would come through where four of them meet
    for sx in (-1, 1):
        common.add_box(bm_s, uv_s, size=(0.40, 0.22, 3.50), center=(sx * 1.80, 0, 1.75), color="honey_wood_dark", mat_idx=0)
    common.add_box(bm_s, uv_s, size=(3.20, 0.22, 0.32), center=(0, 0, 3.34), color="honey_wood_dark", mat_idx=0)
    for side, heights in ((-1, (0.62, 0.50, 0.66, 0.54, 0.64, 0.54)), (1, (0.52, 0.66, 0.54, 0.64, 0.50, 0.64))):
        low = 0.0
        for i, height in enumerate(heights):
            depth = 0.30 if i % 2 == 0 else 0.27
            common.add_box(bm_s, uv_s, size=(0.40, depth, height), center=(side * 1.80, 0, low + height * 0.5),
                           color=tones[(i + 2 * (side > 0)) % 6], mat_idx=0, bevel=0.028, bevel_segs=1)
            low += height
    left = -1.60
    for i, width in enumerate((0.58, 0.70, 0.64, 0.72, 0.56)):
        common.add_box(bm_s, uv_s, size=(width, 0.27 if i % 2 == 0 else 0.30, 0.32), center=(left + width * 0.5, 0, 3.34),
                       color=tones[(i + 3) % 6], mat_idx=0, bevel=0.028, bevel_segs=1)
        left += width
    obj_surround = _finish("Surround", bm_s, mats)

    # 2. Notice: cardboard from a box of the market, taped on crooked. The words are a Label3D of the scene.
    bm_n = bmesh.new()
    uv_n = bm_n.loops.layers.uv.new("UVMap")
    common.add_box(bm_n, uv_n, size=(1.66, 0.03, 0.44), color="cream_light", mat_idx=0, bevel=0.010, bevel_segs=1)
    common.add_box(bm_n, uv_n, size=(1.72, 0.018, 0.50), center=(0, -0.008, 0), color="honey_wood_light", mat_idx=0, bevel=0.007, bevel_segs=1)
    # The lower two hold it by its sides, clear of the first and last letters of the longer line.
    for x, z, turn, length in ((-0.80, 0.20, 40, 0.26), (0.80, 0.20, -34, 0.26), (-0.90, -0.13, 14, 0.20), (0.90, -0.15, -9, 0.20)):
        common.add_box(bm_n, uv_n, size=(length, 0.012, 0.075), center=(x, 0.014, z), rot=(0, math.radians(turn), 0),
                       color="market_yellow", mat_idx=0, bevel=0.005, bevel_segs=1)
    obj_notice = _finish("Notice", bm_n, mats)
    obj_notice.location = Vector((0.05, 0.125, 1.98))
    obj_notice.rotation_euler = (0, math.radians(3), 0)

    # 3. Lamp: one lens through the lintel, lit on both sides. The scene gives it its color and moves it
    # over the three dark ones of the door.
    bm_l = bmesh.new()
    uv_l = bm_l.loops.layers.uv.new("UVMap")
    common.add_box(bm_l, uv_l, size=(0.28, 0.72, 0.19), color="coral_light", mat_idx=2, bevel=0.035, bevel_segs=3)
    for sy in (-1, 1):
        common.add_uv_sphere(bm_l, uv_l, radius=0.085, center=(0, sy * 0.355, 0), scale=(1.28, 0.42, 0.80),
                             color="coral_light", mat_idx=2, u_segs=14, v_segs=8)
    obj_lamp = _finish("Lamp", bm_l, mats)
    obj_lamp.location = Vector((0.42, 0.0, 2.84))

    objs = [obj_surround, obj_notice, obj_lamp]
    out_path = os.path.join(common.MODELS_DIR, "puzzle_weight_plate_door_trim.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count(objs), {o.name: common.tri_count([o]) for o in objs}


def build_launch_seesaw():
    common.reset_scene()
    mats = common.get_or_create_materials()
    axle_z = 0.52

    # 1. Fulcrum
    bm_f = bmesh.new()
    uv_f = bm_f.loops.layers.uv.new("UVMap")
    common.add_box(bm_f, uv_f, size=(1.44, 1.16, 0.10), center=(0, 0.0, 0.05), color="cold_tile_dark", mat_idx=0, bevel=0.022, bevel_segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            common.add_cone(bm_f, uv_f, r1=0.045, r2=0.040, depth=0.05, center=(sx * 0.60, sy * 0.46, 0.11), color="cold_tile_light", mat_idx=1, segs=8)
        common.add_box(bm_f, uv_f, size=(0.15, 0.54, 0.48), center=(sx * 0.59, 0.0, 0.30), color="cold_tile", mat_idx=0, bevel=0.02, bevel_segs=1)
        common.add_box(bm_f, uv_f, size=(0.18, 0.68, 0.14), center=(sx * 0.59, 0.0, 0.14), color="cold_tile_dark", mat_idx=0, bevel=0.015, bevel_segs=1)
        common.add_cone(bm_f, uv_f, r1=0.11, r2=0.11, depth=0.18, center=(sx * 0.59, 0.0, axle_z), rot=(0, math.radians(90), 0), color="coral", mat_idx=0, segs=14, bevel_caps=0.012)
    common.add_cone(bm_f, uv_f, r1=0.075, r2=0.075, depth=1.42, center=(0, 0.0, axle_z), rot=(0, math.radians(90), 0), color="cold_tile_light", mat_idx=1, segs=14, bevel_caps=0.01)
    for sy in (-1, 1):
        common.add_box(bm_f, uv_f, size=(0.82, 0.16, 0.10), center=(0, sy * 0.44, 0.14), color="coral", mat_idx=0, bevel=0.02, bevel_segs=1)
    obj_fulcrum = _finish("Fulcrum", bm_f, mats)

    # 2. Plank (origin at axle (0, 0, axle_z))
    bm_p = bmesh.new()
    uv_p = bm_p.loops.layers.uv.new("UVMap")
    # 3 side-by-side beveled honey-wood deck planks for rich tactile look
    for px in (-0.33, 0.0, 0.33):
        common.add_box(bm_p, uv_p, size=(0.31, 3.80, 0.15), center=(px, 0.0, 0.09), color="honey_wood", mat_idx=0, bevel=0.02, bevel_segs=1)
    common.add_box(bm_p, uv_p, size=(1.10, 0.42, 0.18), center=(0, 0.0, 0.01), color="cold_tile_light", mat_idx=1, bevel=0.018, bevel_segs=1)
    for sx in (-1, 1):
        common.add_box(bm_p, uv_p, size=(0.06, 3.74, 0.17), center=(sx * 0.52, 0.0, 0.09), color="cold_tile_light", mat_idx=1, bevel=0.012, bevel_segs=1)
        for ry in (-1.5, -0.75, 0.0, 0.75, 1.5):
            common.add_uv_sphere(bm_p, uv_p, radius=0.020, center=(sx * 0.555, ry, 0.09), color="sky_gold", mat_idx=1, u_segs=6, v_segs=4)

    common.add_cone(bm_p, uv_p, r1=0.40, r2=0.38, depth=0.025, center=(0, 1.38, 0.172), color="coral", mat_idx=0, segs=18, bevel_caps=0.006)
    common.add_cone(bm_p, uv_p, r1=0.25, r2=0.23, depth=0.032, center=(0, 1.38, 0.176), color="market_yellow", mat_idx=0, segs=16, bevel_caps=0.006)
    common.add_cone(bm_p, uv_p, r1=0.10, r2=0.09, depth=0.038, center=(0, 1.38, 0.180), color="amber_light", mat_idx=2, segs=12)
    common.add_box(bm_p, uv_p, size=(1.02, 0.10, 0.09), center=(0, 1.84, 0.20), color="coral", mat_idx=0, bevel=0.016, bevel_segs=1)

    common.add_box(bm_p, uv_p, size=(0.86, 0.88, 0.025), center=(0, -1.36, 0.172), color="mint", mat_idx=0, bevel=0.01, bevel_segs=1)
    for ti in range(3):
        common.add_box(bm_p, uv_p, size=(0.74, 0.11, 0.03), center=(0, -1.62 + ti * 0.26, 0.182), color="market_yellow", mat_idx=0, bevel=0.008, bevel_segs=1)
    common.add_box(bm_p, uv_p, size=(1.02, 0.10, 0.09), center=(0, -1.84, 0.20), color="market_yellow", mat_idx=0, bevel=0.016, bevel_segs=1)

    obj_plank = _finish("Plank", bm_p, mats)
    obj_plank.location = Vector((0.0, 0.0, axle_z))

    objs = [obj_fulcrum, obj_plank]
    out_path = os.path.join(common.MODELS_DIR, "puzzle_launch_seesaw.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count(objs), {o.name: common.tri_count([o]) for o in objs}


def main():
    os.makedirs(common.MODELS_DIR, exist_ok=True)
    for fn in (build_industrial_fan, build_spring_mine, build_conveyor, build_weight_plate_door, build_weight_plate_door_trim,
               build_launch_seesaw):
        path, total, per_mesh = fn()
        name = os.path.basename(path)
        size_b = os.path.getsize(path)
        print(f"EXPORTED {name}: total={total} tris, per_mesh={per_mesh}, {size_b / 1024:.1f} KB")
        assert total <= 5000, f"{name} exceeded 5,000 tris: {total}"
        for mname, mtris in per_mesh.items():
            assert mtris <= 4500, f"{name}/{mname} exceeded 4,500 single-mesh tris: {mtris}"


if __name__ == "__main__":
    main()
