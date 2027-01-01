import math
import os
import random
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

sys.path.insert(0, os.path.dirname(__file__))
import common


def _oval_ring(center, rx, ry, rz=0.0, rot_x=0.0, rot_y=0.0, rot_z=0.0, segs=16, pinch_front=1.0):
    rot_mat = Euler((rot_x, rot_y, rot_z), "XYZ").to_matrix()
    c = Vector(center)
    pts = []
    for i in range(segs):
        ang = (2.0 * math.pi * i) / segs
        x = math.cos(ang) * rx
        y = math.sin(ang) * ry
        if y > 0:
            y *= pinch_front
        pts.append(c + rot_mat @ Vector((x, y, rz)))
    return pts


def _finish_submesh(name, bm, mats):
    obj = common.new_bmesh_object(name, mats)
    common.finalize_bmesh(obj, bm, bevel_width=0.0, weighted_normal=True)
    return obj


def build_pigeon():
    common.reset_scene()
    mats = common.get_or_create_materials()

    # --- 1. PigeonBody: Lofted plump breast/torso + iridescent collar + layered curved tail ---
    bm_body = bmesh.new()
    uv_b = bm_body.loops.layers.uv.new("UVMap")

    # Plump continuous avian body lofted from tail root (-Y) over a round belly up to a proud chest.
    # Each ring faces along the body: center, half width, half height, tilt.
    body_specs = [
        ((0, -0.52, 0.62), 0.08, 0.06, -84),
        ((0, -0.38, 0.62), 0.22, 0.18, -82),
        ((0, -0.14, 0.64), 0.40, 0.32, -76),
        ((0, 0.10, 0.70), 0.46, 0.38, -62),
        ((0, 0.24, 0.84), 0.40, 0.35, -36),
        ((0, 0.28, 0.98), 0.29, 0.28, -10),
        ((0, 0.28, 1.04), 0.22, 0.21, 0),
    ]
    centers, widths, depths, tilts = common.smooth_path(*zip(*body_specs), steps=2)
    body_rings = [
        _oval_ring(c, rx, ry, rot_x=math.radians(tilt), segs=18)
        for c, rx, ry, tilt in zip(centers, widths, depths, tilts)
    ]
    body_faces = common.add_loft(bm_body, uv_b, body_rings, color="mint", mat_idx=0)
    # The pale breast follows the quads of the loft, from the belly to the collar, so its edge is clean
    breast_faces = [f for i, f in enumerate(body_faces) if i // 18 in range(4, 12) and 1 <= i % 18 <= 7]
    common.set_bm_uv(bm_body, uv_b, breast_faces, "mint_light")

    # Iridescent indigo chest bib
    common.add_torus(
        bm_body, uv_b, major_r=0.265, minor_r=0.062, center=(0, 0.27, 1.01),
        rot=(math.radians(24), 0, 0), color="indigo", mat_idx=0, major_segs=18, minor_segs=6
    )
    # Layered rounded tail feathers fanning backward (-Y)
    for ti in range(-2, 3):
        ang = ti * 0.18
        dx = math.sin(ang)
        dy = -math.cos(ang)
        pts = [
            (ti * 0.045, -0.44, 0.63),
            (ti * 0.045 + dx * 0.20, -0.44 + dy * 0.20, 0.65 + abs(ti) * 0.012),
            (ti * 0.045 + dx * 0.40, -0.44 + dy * 0.40, 0.69 + abs(ti) * 0.020),
        ]
        common.add_curved_blade(
            bm_body, uv_b, pts, widths=[0.14, 0.16, 0.09], thicknesses=[0.048, 0.038, 0.022],
            up_vec=(0, 0, 1), color="cold_tile_dark" if ti % 2 == 0 else "indigo_dark", mat_idx=0, segs_around=10
        )
    obj_body = _finish_submesh("PigeonBody", bm_body, mats)

    # --- 2. PigeonWings: Gracefully arched symmetric wings with layered chunky rounded feathers ---
    bm_wings = bmesh.new()
    uv_w = bm_wings.loops.layers.uv.new("UVMap")
    for side in (-1, 1):
        # Smoothly arched avian wing spar curving up then gently sweeping outward
        common.add_tube_along_points(
            bm_wings, uv_w,
            [
                (side * 0.34, 0.04, 0.88),
                (side * 0.58, 0.00, 1.09),
                (side * 0.84, -0.07, 1.20),
                (side * 1.04, -0.15, 1.19),
            ],
            [0.14, 0.11, 0.08, 0.045], color="mint", mat_idx=0, segs=10, cap_ends=True
        )
        # Primary layered chunky rounded feathers curving backward along the arched wing
        for fi in range(6):
            t = fi / 5.0
            rx = side * (0.40 + t * 0.58)
            ry = -0.01 - t * 0.11
            rz = 0.92 + math.sin(t * math.pi * 0.72) * 0.28
            f_len = 0.34 + math.sin(t * math.pi * 0.78) * 0.12
            p0 = (rx, ry, rz)
            p1 = (rx + side * (0.04 + t * 0.06), ry - f_len * 0.52, rz + 0.015)
            p2 = (rx + side * (0.07 + t * 0.11), ry - f_len, rz - 0.025)
            f_col = "cold_tile_dark" if fi >= 4 else ("mint_dark" if fi % 2 else "mint")
            common.add_curved_blade(
                bm_wings, uv_w, [p0, p1, p2],
                widths=[0.15, 0.16, 0.095], thicknesses=[0.055, 0.044, 0.024],
                up_vec=(side * -0.15, 0.1, 1.0), color=f_col, mat_idx=0, segs_around=10
            )
        # Upper plush covert feather layer overlapping cleanly
        for fi in range(4):
            t = fi / 3.0
            rx = side * (0.42 + t * 0.38)
            ry = 0.01 - t * 0.06
            rz = 0.96 + math.sin(t * math.pi * 0.7) * 0.22
            p0 = (rx, ry, rz)
            p1 = (rx + side * 0.02, ry - 0.11, rz + 0.015)
            p2 = (rx + side * 0.04, ry - 0.21, rz - 0.01)
            common.add_curved_blade(
                bm_wings, uv_w, [p0, p1, p2],
                widths=[0.14, 0.145, 0.085], thicknesses=[0.046, 0.036, 0.020],
                up_vec=(side * -0.15, 0.1, 1.0), color="mint_light", mat_idx=0, segs_around=8
            )
    obj_wings = _finish_submesh("PigeonWings", bm_wings, mats)

    # --- 3. PigeonHead: Neck, cranium, crest tufts, eyes with curved eyelids, hooked beak ---
    bm_head = bmesh.new()
    uv_h = bm_head.loops.layers.uv.new("UVMap")
    head_rings = [
        _oval_ring((0, 0.28, 1.00), 0.22, 0.21, segs=16),
        _oval_ring((0, 0.33, 1.15), 0.18, 0.18, segs=16),
        _oval_ring((0, 0.38, 1.28), 0.22, 0.23, segs=16),
        _oval_ring((0, 0.38, 1.42), 0.19, 0.20, segs=16),
        _oval_ring((0, 0.36, 1.50), 0.09, 0.10, segs=16),
    ]
    common.add_loft(bm_head, uv_h, head_rings, color="mint", mat_idx=0)
    # Curved 3-feather head crest tuft
    for ci, (ox, oz, len_c) in enumerate([(-0.04, 0.0, 0.16), (0.0, 0.02, 0.22), (0.04, 0.0, 0.15)]):
        common.add_curved_blade(
            bm_head, uv_h,
            [(ox, 0.35, 1.49), (ox * 1.4, 0.29, 1.58 + oz), (ox * 1.8, 0.21, 1.55 + len_c * 0.55)],
            widths=[0.055, 0.048, 0.015], thicknesses=[0.03, 0.022, 0.01],
            up_vec=(0, 1, 0.3), color="indigo", mat_idx=0, segs_around=6
        )
    # Bulging comical eyes + sculpted curved upper & lower eyelids
    for side, p_scale, p_off in [(-1, 1.12, (0.0, 0.01, 0.01)), (1, 0.88, (0.0, 0.01, -0.012))]:
        ex, ey, ez = side * 0.165, 0.49, 1.35
        common.add_uv_sphere(
            bm_head, uv_h, radius=0.096, center=(ex, ey, ez), scale=(0.92, 0.96, 1.0),
            color="cream_light", mat_idx=0, u_segs=14, v_segs=10
        )
        common.add_uv_sphere(
            bm_head, uv_h, radius=0.048 * p_scale,
            center=(ex + side * 0.032 + p_off[0], ey + 0.070 + p_off[1], ez + p_off[2]),
            scale=(0.9, 0.65, 1.0), color="indigo_dark", mat_idx=0, u_segs=10, v_segs=8
        )
        # Upper curved eyelid wrapping top of eye
        common.add_curved_blade(
            bm_head, uv_h,
            [(ex - side * 0.06, ey - 0.01, ez + 0.065), (ex, ey + 0.055, ez + 0.082), (ex + side * 0.065, ey + 0.02, ez + 0.055)],
            widths=[0.045, 0.065, 0.040], thicknesses=[0.026, 0.032, 0.022],
            up_vec=(side * 0.3, 0.3, 1.0), color="mint_dark", mat_idx=0, segs_around=6
        )
        # Lower curved eyelid pouch
        common.add_curved_blade(
            bm_head, uv_h,
            [(ex - side * 0.05, ey + 0.01, ez - 0.065), (ex, ey + 0.055, ez - 0.078), (ex + side * 0.055, ey + 0.02, ez - 0.058)],
            widths=[0.035, 0.05, 0.035], thicknesses=[0.022, 0.026, 0.020],
            up_vec=(side * 0.3, 0.3, -1.0), color="mint_light", mat_idx=0, segs_around=6
        )

    # Fleshy cere & curved hooked comical yellow beak
    common.add_uv_sphere(
        bm_head, uv_h, radius=0.066, center=(0, 0.56, 1.31), scale=(1.15, 0.9, 0.78),
        color="cream", mat_idx=0, u_segs=10, v_segs=8
    )
    common.add_curved_blade(
        bm_head, uv_h,
        [(0, 0.56, 1.30), (0, 0.70, 1.28), (0, 0.82, 1.24), (0, 0.86, 1.19)],
        widths=[0.14, 0.10, 0.055, 0.018], thicknesses=[0.095, 0.072, 0.042, 0.018],
        up_vec=(0, 0, 1), color="market_yellow", mat_idx=0, segs_around=10
    )
    common.add_curved_blade(
        bm_head, uv_h,
        [(0, 0.55, 1.23), (0, 0.67, 1.20), (0, 0.75, 1.18)],
        widths=[0.11, 0.075, 0.028], thicknesses=[0.055, 0.042, 0.020],
        up_vec=(0, 0, 1), color="market_yellow_dark", mat_idx=0, segs_around=8
    )
    obj_head = _finish_submesh("PigeonHead", bm_head, mats)

    # --- 4. PigeonLegs: Drumsticks + scaly shins + arched clawed bird feet ---
    bm_legs = bmesh.new()
    uv_l = bm_legs.loops.layers.uv.new("UVMap")
    for side in (-1, 1):
        hip = (side * 0.19, -0.04, 0.46)
        knee = (side * 0.22, -0.10, 0.26)
        ankle = (side * 0.21, -0.02, 0.07)
        common.add_capsule_limb(bm_legs, uv_l, hip, knee, 0.125, 0.072, color="mint_dark", mat_idx=0, segs=10, rings=2)
        common.add_capsule_limb(bm_legs, uv_l, knee, ankle, 0.048, 0.042, color="market_yellow_dark", mat_idx=0, segs=8, rings=2)
        for toe_ang, toe_len in [(-0.44, 0.22), (0.0, 0.26), (0.44, 0.22)]:
            mid = (ankle[0] + math.sin(toe_ang) * toe_len * 0.55, ankle[1] + math.cos(toe_ang) * toe_len * 0.55, 0.048)
            tip = (ankle[0] + math.sin(toe_ang) * toe_len, ankle[1] + math.cos(toe_ang) * toe_len, 0.022)
            claw = (ankle[0] + math.sin(toe_ang) * (toe_len + 0.045), ankle[1] + math.cos(toe_ang) * (toe_len + 0.045), 0.008)
            common.add_capsule_limb(bm_legs, uv_l, (ankle[0], ankle[1], 0.045), mid, 0.032, 0.026, color="market_yellow", mat_idx=0, segs=8, rings=1)
            common.add_capsule_limb(bm_legs, uv_l, mid, tip, 0.026, 0.020, color="market_yellow", mat_idx=0, segs=8, rings=1)
            common.add_cone(
                bm_legs, uv_l, r1=0.018, r2=0.004, depth=0.055,
                center=((tip[0] + claw[0]) * 0.5, (tip[1] + claw[1]) * 0.5, 0.016),
                rot=(math.radians(-105), 0, -toe_ang), color="terracotta_dark", mat_idx=0, segs=6
            )
        common.add_capsule_limb(
            bm_legs, uv_l, (ankle[0], ankle[1], 0.045), (ankle[0], ankle[1] - 0.14, 0.024),
            0.030, 0.016, color="market_yellow", mat_idx=0, segs=8, rings=1
        )
    obj_legs = _finish_submesh("PigeonLegs", bm_legs, mats)

    # Clean Armature shared across all 4 sub-meshes
    arm = common.build_armature("PigeonRig", [
        ("root", (0, 0, 0), (0, 0.2, 0), None),
        ("pelvis", (0, -0.08, 0.56), (0, -0.04, 0.72), "root"),
        ("chest", (0, -0.04, 0.72), (0, 0.22, 0.98), "pelvis"),
        ("neck", (0, 0.22, 0.98), (0, 0.34, 1.24), "chest"),
        ("head", (0, 0.34, 1.24), (0, 0.42, 1.46), "neck"),
        ("beak", (0, 0.54, 1.28), (0, 0.82, 1.22), "head"),
        ("wing_l_1", (-0.30, 0.0, 0.86), (-0.70, -0.05, 1.12), "chest"),
        ("wing_l_2", (-0.70, -0.05, 1.12), (-1.04, -0.18, 1.26), "wing_l_1"),
        ("wing_r_1", (0.30, 0.0, 0.86), (0.70, -0.05, 1.12), "chest"),
        ("wing_r_2", (0.70, -0.05, 1.12), (1.04, -0.18, 1.26), "wing_r_1"),
        ("tail", (0, -0.40, 0.65), (0, -0.84, 0.66), "pelvis"),
        ("leg_l", (-0.20, -0.04, 0.42), (-0.22, -0.02, 0.06), "pelvis"),
        ("foot_l", (-0.22, -0.02, 0.04), (-0.22, 0.20, 0.04), "leg_l"),
        ("leg_r", (0.20, -0.04, 0.42), (0.22, -0.02, 0.06), "pelvis"),
        ("foot_r", (0.22, -0.02, 0.04), (0.22, 0.20, 0.04), "leg_r"),
    ])

    common.skin_mesh_to_armature(obj_body, arm, [
        ("tail", lambda p: p.y <= -0.40),
        ("chest", lambda p: p.z >= 0.72 or p.y > 0.08),
        ("pelvis", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_wings, arm, [
        ("wing_l_2", lambda p: p.x <= -0.68),
        ("wing_l_1", lambda p: p.x < 0),
        ("wing_r_2", lambda p: p.x >= 0.68),
        ("wing_r_1", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_head, arm, [
        ("beak", lambda p: p.y > 0.54 and p.z < 1.34),
        ("head", lambda p: p.z >= 1.20),
        ("neck", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_legs, arm, [
        ("foot_l", lambda p: p.x < 0 and p.z <= 0.10),
        ("leg_l", lambda p: p.x < 0),
        ("foot_r", lambda p: p.x > 0 and p.z <= 0.10),
        ("leg_r", lambda p: True),
    ])

    objs = [obj_body, obj_wings, obj_head, obj_legs]
    out_path = os.path.join(common.MODELS_DIR, "enemy_pigeon.glb")
    common.export_glb(out_path, rigged=True)
    per_mesh = {o.name: common.tri_count([o]) for o in objs}
    return out_path, common.tri_count(objs), per_mesh


def build_inspector():
    common.reset_scene()
    mats = common.get_or_create_materials()

    # --- 1. InspectorCoat: Tailored flared trenchcoat, lapels, belt, shirt, coral tie ---
    bm_coat = bmesh.new()
    uv_c = bm_coat.loops.layers.uv.new("UVMap")

    # Flared tailored trenchcoat lofted from flared hem Z=0.44 up to broad shoulders Z=1.54
    coat_rings = [
        _oval_ring((0, -0.02, 0.44), 0.36, 0.31, segs=20, pinch_front=0.88),
        _oval_ring((0, -0.02, 0.72), 0.29, 0.25, segs=20, pinch_front=0.90),
        _oval_ring((0, -0.01, 1.07), 0.21, 0.19, segs=20),
        _oval_ring((0, -0.01, 1.32), 0.24, 0.20, segs=20),
        _oval_ring((0, -0.01, 1.53), 0.28, 0.21, segs=20),
    ]
    common.add_loft(bm_coat, uv_c, coat_rings, color="indigo_dark", mat_idx=0)

    # Tailored coat waist belt + belt loops + double-prong brass buckle
    common.add_torus(
        bm_coat, uv_c, major_r=0.215, minor_r=0.032, center=(0, -0.01, 1.07),
        color="indigo", mat_idx=0, major_segs=20, minor_segs=6
    )
    common.add_box(
        bm_coat, uv_c, size=(0.11, 0.04, 0.085), center=(0, 0.20, 1.07),
        color="sky_gold", mat_idx=1, bevel=0.012, bevel_segs=1
    )
    # Broad padded shoulders & tailored notched lapels + standing collar
    for side in (-1, 1):
        common.add_box(
            bm_coat, uv_c, size=(0.18, 0.25, 0.085), center=(side * 0.24, -0.01, 1.52),
            rot=(0, side * math.radians(7), 0), color="indigo", mat_idx=0, bevel=0.024
        )
        # Sculpted lapel flap angling outward from chest
        common.add_curved_blade(
            bm_coat, uv_c,
            [(side * 0.06, 0.20, 1.30), (side * 0.13, 0.20, 1.44), (side * 0.12, 0.12, 1.57)],
            widths=[0.08, 0.12, 0.10], thicknesses=[0.035, 0.035, 0.035],
            up_vec=(0, 1, 0.2), color="indigo", mat_idx=0, segs_around=6
        )
        # Popped coat back collar
        common.add_curved_blade(
            bm_coat, uv_c,
            [(side * 0.13, 0.06, 1.56), (side * 0.11, -0.10, 1.62), (0, -0.15, 1.63)],
            widths=[0.09, 0.11, 0.11], thicknesses=[0.032, 0.032, 0.032],
            up_vec=(0, -0.8, 0.5), color="indigo", mat_idx=0, segs_around=6
        )
    # Inner cream shirt V-front & brass coat buttons
    common.add_box(
        bm_coat, uv_c, size=(0.15, 0.06, 0.34), center=(0, 0.18, 1.37),
        rot=(math.radians(-7), 0, 0), color="cream", mat_idx=0, bevel=0.012, bevel_segs=1
    )
    # Oversized sculpted coral necktie
    common.add_box(
        bm_coat, uv_c, size=(0.075, 0.05, 0.07), center=(0, 0.22, 1.50),
        color="coral", mat_idx=0, bevel=0.014, bevel_segs=1
    )
    common.add_curved_blade(
        bm_coat, uv_c,
        [(0, 0.22, 1.48), (0, 0.23, 1.34), (0, 0.25, 1.18)],
        widths=[0.055, 0.085, 0.105], thicknesses=[0.035, 0.03, 0.025],
        up_vec=(0, 1, 0), color="coral", mat_idx=0, segs_around=6
    )
    for bz in (1.20, 1.34, 0.90):
        for side in (-1, 1):
            common.add_uv_sphere(
                bm_coat, uv_c, radius=0.022, center=(side * 0.095, 0.21, bz),
                color="sky_gold", mat_idx=1, u_segs=6, v_segs=4
            )
    obj_coat = _finish_submesh("InspectorCoat", bm_coat, mats)

    # --- 2. InspectorHeadCap: Gaunt angular head, mustache, brass spectacles, peaked inspector cap ---
    bm_hc = bmesh.new()
    uv_hc = bm_hc.loops.layers.uv.new("UVMap")
    common.add_capsule_limb(
        bm_hc, uv_hc, (0, 0.0, 1.52), (0, 0.03, 1.66), 0.068, 0.058,
        color="cream_dark", mat_idx=0, segs=10, rings=1
    )
    # Angular sculpted head (chin -> cheekbones -> brow -> crown)
    head_rings = [
        _oval_ring((0, 0.05, 1.64), 0.075, 0.095, segs=14),
        _oval_ring((0, 0.04, 1.72), 0.125, 0.145, segs=14),
        _oval_ring((0, 0.04, 1.81), 0.138, 0.155, segs=14),
        _oval_ring((0, 0.03, 1.88), 0.115, 0.130, segs=14),
    ]
    common.add_loft(bm_hc, uv_hc, head_rings, color="cream", mat_idx=0)
    # Hooked bureaucratic nose + bushy curved mustache + heavy brow
    common.add_curved_blade(
        bm_hc, uv_hc,
        [(0, 0.17, 1.78), (0, 0.22, 1.75), (0, 0.20, 1.72)],
        widths=[0.04, 0.036, 0.028], thicknesses=[0.048, 0.042, 0.032],
        up_vec=(1, 0, 0), color="terracotta_light", mat_idx=0, segs_around=8
    )
    for side in (-1, 1):
        common.add_curved_blade(
            bm_hc, uv_hc,
            [(0, 0.18, 1.70), (side * 0.06, 0.17, 1.69), (side * 0.12, 0.14, 1.66)],
            widths=[0.045, 0.05, 0.02], thicknesses=[0.035, 0.032, 0.015],
            up_vec=(0, 1, 0.2), color="cold_tile_dark", mat_idx=0, segs_around=6
        )
        # Brass spectacles + glowing amber eyes
        common.add_torus(
            bm_hc, uv_hc, major_r=0.044, minor_r=0.009, center=(side * 0.056, 0.165, 1.79),
            rot=(math.radians(90), 0, 0), color="sky_gold", mat_idx=1, major_segs=12, minor_segs=4
        )
        common.add_uv_sphere(
            bm_hc, uv_hc, radius=0.034, center=(side * 0.056, 0.16, 1.79), scale=(1, 0.45, 1),
            color="amber_light", mat_idx=2, u_segs=8, v_segs=6
        )

    # Crisp structured Peaked Inspector Cap ("quepe de fiscal") up to Z=2.12m
    cap_rings = [
        _oval_ring((0, 0.04, 1.85), 0.146, 0.160, segs=18),
        _oval_ring((0, 0.04, 1.92), 0.148, 0.162, segs=18),
        _oval_ring((0, 0.02, 2.02), 0.195, 0.205, segs=18),
        _oval_ring((0, 0.02, 2.10), 0.208, 0.215, segs=18),
    ]
    common.add_loft(bm_hc, uv_hc, cap_rings, color="indigo_dark", mat_idx=0)
    # Coral cap band & brass chinstrap cord
    common.add_torus(
        bm_hc, uv_hc, major_r=0.152, minor_r=0.028, center=(0, 0.04, 1.885),
        color="coral", mat_idx=0, major_segs=18, minor_segs=5
    )
    common.add_torus(
        bm_hc, uv_hc, major_r=0.154, minor_r=0.011, center=(0, 0.04, 1.855),
        color="sky_gold", mat_idx=1, major_segs=18, minor_segs=4
    )
    # Curved glossy visor brim (+Y)
    common.add_curved_blade(
        bm_hc, uv_hc,
        [(0, 0.16, 1.85), (0, 0.24, 1.82), (0, 0.28, 1.80)],
        widths=[0.24, 0.21, 0.11], thicknesses=[0.026, 0.022, 0.014],
        up_vec=(0, 0.3, 1), color="cold_tile_dark", mat_idx=0, segs_around=8
    )
    # Guild cap shield badge
    common.add_box(
        bm_hc, uv_hc, size=(0.068, 0.025, 0.078), center=(0, 0.20, 1.97),
        rot=(math.radians(-10), 0, 0), color="sky_gold", mat_idx=1, bevel=0.008, bevel_segs=1
    )
    obj_hc = _finish_submesh("InspectorHeadCap", bm_hc, mats)

    # --- 3. InspectorLimbs: Thin trousers, buckled boots, sleeved arms & cuffs, gloved hands ---
    bm_limbs = bmesh.new()
    uv_l = bm_limbs.loops.layers.uv.new("UVMap")
    for side in (-1, 1):
        lx = side * 0.13
        # Sculpted boot (heel, arched sole, toe cap, ankle cuff, brass buckle)
        common.add_box(
            bm_limbs, uv_l, size=(0.125, 0.25, 0.095), center=(lx, 0.05, 0.048),
            color="indigo_dark", mat_idx=0, bevel=0.022, bevel_segs=1
        )
        common.add_uv_sphere(
            bm_limbs, uv_l, radius=0.065, center=(lx, 0.14, 0.055), scale=(0.95, 1.15, 0.75),
            color="indigo_dark", mat_idx=0, u_segs=10, v_segs=6
        )
        common.add_cone(
            bm_limbs, uv_l, r1=0.075, r2=0.065, depth=0.17, center=(lx, -0.01, 0.15),
            color="indigo_dark", mat_idx=0, segs=12, bevel_caps=0.01
        )
        common.add_box(
            bm_limbs, uv_l, size=(0.08, 0.03, 0.048), center=(lx, 0.095, 0.115),
            color="sky_gold", mat_idx=1, bevel=0.006, bevel_segs=1
        )
        common.add_capsule_limb(bm_limbs, uv_l, (lx, -0.01, 0.22), (lx, 0.0, 0.56), 0.062, 0.068, color="cold_tile_dark", mat_idx=0, segs=10, rings=1)
        common.add_capsule_limb(bm_limbs, uv_l, (lx, 0.0, 0.56), (lx * 0.9, 0.0, 0.96), 0.068, 0.078, color="cold_tile_dark", mat_idx=0, segs=10, rings=1)

    l_sh, l_el, l_hd = (-0.28, -0.01, 1.48), (-0.38, 0.06, 1.24), (-0.36, 0.30, 1.28)
    r_sh, r_el, r_hd = (0.28, -0.01, 1.48), (0.42, 0.08, 1.32), (0.48, 0.32, 1.44)
    for sh, el, hd in [(l_sh, l_el, l_hd), (r_sh, r_el, r_hd)]:
        common.add_capsule_limb(bm_limbs, uv_l, sh, el, 0.066, 0.056, color="indigo_dark", mat_idx=0, segs=10, rings=2)
        common.add_capsule_limb(bm_limbs, uv_l, el, hd, 0.058, 0.064, color="indigo_dark", mat_idx=0, segs=10, rings=2)
        # Coat sleeve cuff collar + gloved hand
        cuff_dir = (Vector(hd) - Vector(el)).normalized()
        cuff_pos = Vector(hd) - cuff_dir * 0.04
        common.add_uv_sphere(bm_limbs, uv_l, radius=0.068, center=cuff_pos, scale=(1, 1, 0.7), color="indigo", mat_idx=0, u_segs=10, v_segs=6)
        common.add_uv_sphere(bm_limbs, uv_l, radius=0.055, center=hd, color="cream", mat_idx=0, u_segs=10, v_segs=6)
    obj_limbs = _finish_submesh("InspectorLimbs", bm_limbs, mats)

    # --- 4. InspectorGear: Luminous Clipboard (-X) + Giant Guild Stamp (+X) ---
    bm_gear = bmesh.new()
    uv_g = bm_gear.loops.layers.uv.new("UVMap")

    # Luminous Clipboard facing forward (+Y) with beveled metal clip, cream paper sheet & glowing arcane lines
    cb_center = Vector((-0.42, 0.38, 1.32))
    cb_rot = (math.radians(-68), math.radians(-14), math.radians(20))
    cb_mat = Euler(cb_rot, "XYZ").to_matrix()
    common.add_box(bm_gear, uv_g, size=(0.35, 0.46, 0.036), center=cb_center, rot=cb_rot, color="honey_wood_dark", mat_idx=0, bevel=0.014, bevel_segs=1)
    # Crisp cream paper sheet on +Z front face (pointing +Y toward viewer)
    common.add_box(bm_gear, uv_g, size=(0.28, 0.37, 0.014), center=cb_center + cb_mat @ Vector((0, -0.01, 0.022)), rot=cb_rot, color="cream_light", mat_idx=0, bevel=0.005, bevel_segs=1)
    # Beveled metallic spring clip at top of paper
    common.add_box(bm_gear, uv_g, size=(0.14, 0.055, 0.032), center=cb_center + cb_mat @ Vector((0, 0.185, 0.028)), rot=cb_rot, color="cold_tile_light", mat_idx=1, bevel=0.008, bevel_segs=1)
    common.add_torus(bm_gear, uv_g, major_r=0.032, minor_r=0.008, center=cb_center + cb_mat @ Vector((0, 0.215, 0.030)), rot=cb_rot, color="sky_gold", mat_idx=1, major_segs=12, minor_segs=6)
    # Glowing arcane form lines & guild seal stamp mark (Emission Strength 1.5)
    for ly in (0.10, 0.04, -0.02):
        common.add_box(bm_gear, uv_g, size=(0.20, 0.022, 0.008), center=cb_center + cb_mat @ Vector((0, ly, 0.031)), rot=cb_rot, color="amber_light", mat_idx=2, bevel=0.002, bevel_segs=1)
    common.add_uv_sphere(bm_gear, uv_g, radius=0.046, center=cb_center + cb_mat @ Vector((0.05, -0.11, 0.030)), scale=(1, 1, 0.3), color="coral_light", mat_idx=2, u_segs=10, v_segs=6)

    # Giant Guild Stamp ("carimbo gigante")
    st_rot = (math.radians(-35), math.radians(15), 0)
    st_mat = Euler(st_rot, "XYZ").to_matrix()
    st_base = Vector(r_hd)
    # Sculpted lathe-turned wooden handle
    handle_specs = [(0.0, 0.052), (0.06, 0.040), (0.14, 0.066), (0.21, 0.080), (0.26, 0.052)]
    h_rings = [_oval_ring(st_base + st_mat @ Vector((0, 0, hz)), hr, hr, rot_x=st_rot[0], rot_y=st_rot[1], segs=14) for hz, hr in handle_specs]
    common.add_loft(bm_gear, uv_g, h_rings, color="honey_wood", mat_idx=0)
    common.add_cone(bm_gear, uv_g, r1=0.082, r2=0.058, depth=0.06, center=st_base + st_mat @ Vector((0, 0, -0.02)), rot=st_rot, color="sky_gold", mat_idx=1, segs=14)
    common.add_box(bm_gear, uv_g, size=(0.31, 0.23, 0.11), center=st_base + st_mat @ Vector((0, 0, -0.10)), rot=st_rot, color="honey_wood_dark", mat_idx=0, bevel=0.022, bevel_segs=1)
    common.add_box(bm_gear, uv_g, size=(0.33, 0.25, 0.055), center=st_base + st_mat @ Vector((0, 0, -0.175)), rot=st_rot, color="coral", mat_idx=0, bevel=0.015, bevel_segs=1)
    obj_gear = _finish_submesh("InspectorGear", bm_gear, mats)

    arm = common.build_armature("InspectorRig", [
        ("root", (0, 0, 0), (0, 0.2, 0), None),
        ("hips", (0, 0, 0.96), (0, 0, 1.12), "root"),
        ("spine", (0, 0, 1.12), (0, 0, 1.32), "hips"),
        ("chest", (0, 0, 1.32), (0, 0, 1.54), "spine"),
        ("neck", (0, 0, 1.54), (0, 0.03, 1.66), "chest"),
        ("head", (0, 0.03, 1.66), (0, 0.04, 1.86), "neck"),
        ("cap", (0, 0.04, 1.86), (0, 0.04, 2.08), "head"),
        ("arm_l_upper", l_sh, l_el, "chest"),
        ("arm_l_lower", l_el, l_hd, "arm_l_upper"),
        ("hand_l", l_hd, (-0.42, 0.42, 1.32), "arm_l_lower"),
        ("arm_r_upper", r_sh, r_el, "chest"),
        ("arm_r_lower", r_el, r_hd, "arm_r_upper"),
        ("hand_r", r_hd, (0.48, 0.44, 1.52), "arm_r_lower"),
        ("leg_l_upper", (-0.13, 0, 0.96), (-0.13, 0, 0.56), "hips"),
        ("leg_l_lower", (-0.13, 0, 0.56), (-0.13, -0.01, 0.14), "leg_l_upper"),
        ("foot_l", (-0.13, -0.01, 0.06), (-0.13, 0.16, 0.06), "leg_l_lower"),
        ("leg_r_upper", (0.13, 0, 0.96), (0.13, 0, 0.56), "hips"),
        ("leg_r_lower", (0.13, 0, 0.56), (0.13, -0.01, 0.14), "leg_r_upper"),
        ("foot_r", (0.13, -0.01, 0.06), (0.13, 0.16, 0.06), "leg_r_lower"),
    ])

    common.skin_mesh_to_armature(obj_coat, arm, [
        ("chest", lambda p: p.z >= 1.32),
        ("spine", lambda p: p.z >= 1.10),
        ("hips", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_hc, arm, [
        ("cap", lambda p: p.z >= 1.84),
        ("head", lambda p: p.z >= 1.63),
        ("neck", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_limbs, arm, [
        ("hand_l", lambda p: p.x <= -0.32 and p.y > 0.20),
        ("arm_l_lower", lambda p: p.x <= -0.30 and p.y > 0.03 and p.z > 1.15),
        ("arm_l_upper", lambda p: p.x <= -0.22 and p.z > 1.15),
        ("hand_r", lambda p: p.x >= 0.34 and p.y > 0.18),
        ("arm_r_lower", lambda p: p.x >= 0.34 and p.y > 0.03 and p.z > 1.15),
        ("arm_r_upper", lambda p: p.x >= 0.22 and p.z > 1.15),
        ("foot_l", lambda p: p.x < 0 and p.z <= 0.18),
        ("leg_l_lower", lambda p: p.x < 0 and p.z <= 0.55),
        ("leg_l_upper", lambda p: p.x < 0),
        ("foot_r", lambda p: p.x > 0 and p.z <= 0.18),
        ("leg_r_lower", lambda p: p.x > 0 and p.z <= 0.55),
        ("leg_r_upper", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_gear, arm, [
        ("hand_l", lambda p: p.x < 0),
        ("hand_r", lambda p: True),
    ])

    objs = [obj_coat, obj_hc, obj_limbs, obj_gear]
    out_path = os.path.join(common.MODELS_DIR, "enemy_inspector.glb")
    common.export_glb(out_path, rigged=True)
    per_mesh = {o.name: common.tri_count([o]) for o in objs}
    return out_path, common.tri_count(objs), per_mesh


def build_mannequin():
    common.reset_scene()
    mats = common.get_or_create_materials()

    def add_joint(bm, uv, pos, r, ring_rot=(0, 0, 0)):
        u_segs, v_segs = (10, 6) if r >= 0.05 else (8, 5)
        common.add_uv_sphere(bm, uv, radius=r, center=pos, color="cold_tile_dark", mat_idx=0, u_segs=u_segs, v_segs=v_segs)
        common.add_torus(bm, uv, major_r=r + 0.002, minor_r=0.009, center=pos, rot=ring_rot, color="sky_gold", mat_idx=1, major_segs=10, minor_segs=4)

    # --- 1. MannequinTorso: Contoured porcelain ribcage, pinched waist socket, pelvis cup ---
    bm_t = bmesh.new()
    uv_t = bm_t.loops.layers.uv.new("UVMap")
    pelvis_rings = [
        _oval_ring((0, 0.0, 0.97), 0.135, 0.095, segs=18),
        _oval_ring((0, 0.0, 1.03), 0.155, 0.115, segs=18),
        _oval_ring((0, 0.0, 1.09), 0.115, 0.090, segs=18),
    ]
    common.add_loft(bm_t, uv_t, pelvis_rings, color="cream", mat_idx=0)
    add_joint(bm_t, uv_t, (0, 0.0, 1.135), 0.072)

    rib_rings = [
        _oval_ring((0, 0.0, 1.18), 0.105, 0.085, segs=18),
        _oval_ring((0, 0.015, 1.28), 0.138, 0.105, segs=18),
        _oval_ring((0, 0.02, 1.39), 0.175, 0.120, segs=18),
        _oval_ring((0, 0.0, 1.46), 0.195, 0.112, segs=18),
        _oval_ring((0, 0.0, 1.50), 0.095, 0.078, segs=18),
    ]
    common.add_loft(bm_t, uv_t, rib_rings, color="cream_light", mat_idx=0)
    # Recessed neck socket collar & vintage store tag
    common.add_torus(bm_t, uv_t, major_r=0.058, minor_r=0.012, center=(0, 0.0, 1.51), color="cold_tile_dark", mat_idx=0, major_segs=12, minor_segs=4)
    common.add_box(bm_t, uv_t, size=(0.055, 0.012, 0.036), center=(0.085, 0.122, 1.40), rot=(math.radians(-12), 0, math.radians(-10)), color="promo_red", mat_idx=0, bevel=0.004, bevel_segs=1)
    obj_torso = _finish_submesh("MannequinTorso", bm_t, mats)

    # --- 2. MannequinHead: Unsettling tilted smooth sculpted egg/jawline head + neck joint ---
    bm_h = bmesh.new()
    uv_h = bm_h.loops.layers.uv.new("UVMap")
    add_joint(bm_h, uv_h, (0, 0.0, 1.54), 0.042)
    common.add_capsule_limb(bm_h, uv_h, (0, 0.0, 1.55), (0.012, 0.01, 1.63), 0.040, 0.036, color="cream", mat_idx=0, segs=10, rings=1)
    h_rot = Euler((math.radians(7), math.radians(16), math.radians(-6)), "XYZ").to_matrix()
    h_base = Vector((0.018, 0.015, 1.63))
    head_specs = [
        (0.0, 0.040, 0.056), (0.022, 0.070, 0.092), (0.06, 0.098, 0.118), (0.11, 0.112, 0.128),
        (0.16, 0.108, 0.122), (0.20, 0.086, 0.098), (0.222, 0.054, 0.062), (0.231, 0.016, 0.018),
    ]
    h_rings = []
    for hz, rx, ry in head_specs:
        ring = []
        for s in range(18):
            ang = (2.0 * math.pi * s) / 18
            ring.append(h_base + h_rot @ Vector((math.cos(ang) * rx, math.sin(ang) * ry, hz)))
        h_rings.append(ring)
    common.add_loft(bm_h, uv_h, h_rings, color="cream_light", mat_idx=0)
    # A nose and two empty sockets and nothing else, so one can tell from afar where it looks
    common.add_curved_blade(
        bm_h, uv_h,
        [h_base + h_rot @ Vector(p) for p in ((0, 0.116, 0.145), (0, 0.140, 0.105), (0, 0.126, 0.080))],
        widths=[0.014, 0.030, 0.024], thicknesses=[0.016, 0.030, 0.016],
        up_vec=h_rot @ Vector((0, 1, 0)), color="cream_light", mat_idx=0, segs_around=6
    )
    for side in (-1, 1):
        common.add_uv_sphere(
            bm_h, uv_h, radius=0.027, center=h_base + h_rot @ Vector((side * 0.046, 0.108, 0.128)),
            scale=(1.0, 0.42, 0.72), rot=(math.radians(7), math.radians(16), math.radians(-6 - side * 22)),
            color="cream_dark", mat_idx=0, u_segs=8, v_segs=6
        )
    obj_head = _finish_submesh("MannequinHead", bm_h, mats)

    # --- 3. MannequinArms: Ball-jointed shoulders, elbows, wrists, palms, splayed fingers ---
    bm_a = bmesh.new()
    uv_a = bm_a.loops.layers.uv.new("UVMap")
    for side in (-1, 1):
        sh = (side * 0.225, 0.0, 1.44)
        el = (side * 0.285, 0.03, 1.18)
        wr = (side * 0.255, 0.21, 0.98)
        add_joint(bm_a, uv_a, sh, 0.056, ring_rot=(0, math.radians(90), 0))
        common.add_capsule_limb(bm_a, uv_a, (sh[0] + side * 0.035, sh[1], sh[2] - 0.03), (el[0] - side * 0.01, el[1], el[2] + 0.03), 0.046, 0.038, color="cream_light", mat_idx=0, segs=10, rings=2)
        add_joint(bm_a, uv_a, el, 0.044)
        common.add_capsule_limb(bm_a, uv_a, (el[0], el[1] + 0.02, el[2] - 0.03), (wr[0], wr[1] - 0.02, wr[2] + 0.03), 0.038, 0.030, color="cream_light", mat_idx=0, segs=10, rings=2)
        add_joint(bm_a, uv_a, wr, 0.032)
        palm = (wr[0], wr[1] + 0.05, wr[2] - 0.04)
        common.add_box(bm_a, uv_a, size=(0.032, 0.068, 0.078), center=palm, rot=(math.radians(38), 0, side * math.radians(-12)), color="cream", mat_idx=0, bevel=0.010, bevel_segs=1)
        for fi, foff in enumerate((-0.026, -0.009, 0.009, 0.026)):
            f0 = (palm[0] - side * 0.005, palm[1] + 0.025 + foff * 0.4, palm[2] - 0.035)
            f1 = (f0[0] - side * 0.012, f0[1] + 0.055, f0[2] - 0.055 + abs(fi - 1.5) * 0.008)
            common.add_capsule_limb(bm_a, uv_a, f0, f1, 0.011, 0.008, color="cream_light", mat_idx=0, segs=6, rings=1)
        common.add_capsule_limb(bm_a, uv_a, (palm[0] - side * 0.015, palm[1] + 0.015, palm[2]), (palm[0] - side * 0.045, palm[1] + 0.055, palm[2] - 0.035), 0.012, 0.009, color="cream_light", mat_idx=0, segs=6, rings=1)
    obj_arms = _finish_submesh("MannequinArms", bm_a, mats)

    # --- 4. MannequinLegs: Ball-jointed hips, knees, ankles, tapered thighs/calves, arched feet ---
    bm_lg = bmesh.new()
    uv_lg = bm_lg.loops.layers.uv.new("UVMap")
    for side in (-1, 1):
        lx = side * 0.115
        # Sculpted arched mannequin foot at Z=0
        common.add_curved_blade(
            bm_lg, uv_lg,
            [(lx, -0.05, 0.035), (lx + side * 0.008, 0.04, 0.038), (lx + side * 0.016, 0.13, 0.024)],
            widths=[0.078, 0.088, 0.068], thicknesses=[0.058, 0.048, 0.036],
            up_vec=(0, 0, 1), color="cream", mat_idx=0, segs_around=10
        )
        add_joint(bm_lg, uv_lg, (lx, -0.01, 0.085), 0.038)
        common.add_capsule_limb(bm_lg, uv_lg, (lx, -0.01, 0.135), (lx, 0.01, 0.48), 0.036, 0.054, color="cream_light", mat_idx=0, segs=12, rings=2)
        add_joint(bm_lg, uv_lg, (lx, 0.015, 0.525), 0.052)
        common.add_capsule_limb(bm_lg, uv_lg, (lx, 0.01, 0.58), (lx * 0.92, 0.0, 0.93), 0.052, 0.068, color="cream_light", mat_idx=0, segs=12, rings=2)
        add_joint(bm_lg, uv_lg, (lx * 0.92, 0.0, 0.975), 0.058, ring_rot=(0, math.radians(90), 0))
    obj_legs = _finish_submesh("MannequinLegs", bm_lg, mats)

    arm = common.build_armature("MannequinRig", [
        ("root", (0, 0, 0), (0, 0.2, 0), None),
        ("hips", (0, 0, 0.98), (0, 0, 1.13), "root"),
        ("spine", (0, 0, 1.13), (0, 0, 1.28), "hips"),
        ("chest", (0, 0, 1.28), (0, 0, 1.50), "spine"),
        ("neck", (0, 0, 1.50), (0.01, 0.01, 1.63), "chest"),
        ("head", (0.01, 0.01, 1.63), (0.03, 0.02, 1.85), "neck"),
        ("arm_l_upper", (-0.225, 0.0, 1.44), (-0.285, 0.03, 1.18), "chest"),
        ("arm_l_lower", (-0.285, 0.03, 1.18), (-0.255, 0.21, 0.98), "arm_l_upper"),
        ("hand_l", (-0.255, 0.21, 0.98), (-0.255, 0.30, 0.88), "arm_l_lower"),
        ("arm_r_upper", (0.225, 0.0, 1.44), (0.285, 0.03, 1.18), "chest"),
        ("arm_r_lower", (0.285, 0.03, 1.18), (0.255, 0.21, 0.98), "arm_r_upper"),
        ("hand_r", (0.255, 0.21, 0.98), (0.255, 0.30, 0.88), "arm_r_lower"),
        ("leg_l_upper", (-0.11, 0.0, 0.97), (-0.115, 0.015, 0.525), "hips"),
        ("leg_l_lower", (-0.115, 0.015, 0.525), (-0.115, -0.01, 0.085), "leg_l_upper"),
        ("foot_l", (-0.115, -0.01, 0.04), (-0.115, 0.14, 0.03), "leg_l_lower"),
        ("leg_r_upper", (0.11, 0.0, 0.97), (0.115, 0.015, 0.525), "hips"),
        ("leg_r_lower", (0.115, 0.015, 0.525), (0.115, -0.01, 0.085), "leg_r_upper"),
        ("foot_r", (0.115, -0.01, 0.04), (0.115, 0.14, 0.03), "leg_r_lower"),
    ])

    common.skin_mesh_to_armature(obj_torso, arm, [
        ("chest", lambda p: p.z >= 1.28),
        ("spine", lambda p: p.z >= 1.12),
        ("hips", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_head, arm, [
        ("head", lambda p: p.z >= 1.62),
        ("neck", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_arms, arm, [
        ("hand_l", lambda p: p.x < 0 and p.y > 0.17 and p.z < 1.02),
        ("arm_l_lower", lambda p: p.x < 0 and p.z < 1.20),
        ("arm_l_upper", lambda p: p.x < 0),
        ("hand_r", lambda p: p.x > 0 and p.y > 0.17 and p.z < 1.02),
        ("arm_r_lower", lambda p: p.x > 0 and p.z < 1.20),
        ("arm_r_upper", lambda p: True),
    ])
    common.skin_mesh_to_armature(obj_legs, arm, [
        ("foot_l", lambda p: p.x < 0 and p.z <= 0.09),
        ("leg_l_lower", lambda p: p.x < 0 and p.z <= 0.53),
        ("leg_l_upper", lambda p: p.x < 0),
        ("foot_r", lambda p: p.x > 0 and p.z <= 0.09),
        ("leg_r_lower", lambda p: p.x > 0 and p.z <= 0.53),
        ("leg_r_upper", lambda p: True),
    ])

    objs = [obj_torso, obj_head, obj_arms, obj_legs]
    out_path = os.path.join(common.MODELS_DIR, "enemy_mannequin.glb")
    common.export_glb(out_path, rigged=True)
    per_mesh = {o.name: common.tri_count([o]) for o in objs}
    return out_path, common.tri_count(objs), per_mesh


def build_rift_shadow():
    common.reset_scene()
    mats = common.get_or_create_materials()

    def add_wisp(bm, uv, points, widths, thicknesses, color, segs_around=6):
        spine, wide, thick = common.smooth_path(points, widths, thicknesses, steps=3)
        common.add_curved_blade(
            bm, uv, spine, wide, thick, up_vec=(0, 1, 0), color=color, mat_idx=0, segs_around=segs_around
        )

    # --- 1. RiftCloak: Sculpted swirling shard-veil + organic hooded skull-cowl (NO boxy head!) ---
    bm_c = bmesh.new()
    uv_c = bm_c.loops.layers.uv.new("UVMap")
    for i in range(12):
        ang = (2.0 * math.pi * i) / 12.0 + 0.12
        r = 0.50 + 0.08 * math.sin(i * 2.0)
        p0, p1, p2 = [
            (math.cos(ang + turn) * r * out, y, 1.43 + math.sin(ang + turn) * r * out * 1.08)
            for turn, out, y in ((0.0, 0.56, -0.13), (0.36, 1.02, -0.05), (0.84, 1.52, 0.12 * math.cos(i)))
        ]
        col = "indigo_dark" if i % 2 == 0 else "indigo"
        add_wisp(bm_c, uv_c, [p0, p1, p2], [0.09, 0.25, 0.02], [0.05, 0.09, 0.016], col)
    # Sculpted curved crown horns up to Z=2.62m & tattered veil wisps down to Z=0.22m
    for side in (-1, 1):
        add_wisp(
            bm_c, uv_c, [(side * 0.10, -0.04, 1.84), (side * 0.42, -0.02, 2.30), (side * 0.32, 0.14, 2.62)],
            [0.22, 0.15, 0.02], [0.12, 0.08, 0.016], "indigo_dark", segs_around=8
        )
        add_wisp(
            bm_c, uv_c, [(side * 0.20, -0.04, 1.16), (side * 0.30, 0.02, 0.58), (side * 0.16, -0.08, 0.24)],
            [0.06, 0.15, 0.02], [0.04, 0.07, 0.016], "indigo", segs_around=8
        )

    # Organic sculpted dark hooded skull-cowl (curved lofted cowl wrapping a shadowed void face!)
    hood_rings = [
        _oval_ring((0, -0.02, 1.50), 0.07, 0.07, rot_x=math.radians(4), segs=16, pinch_front=0.8),
        _oval_ring((0, 0.0, 1.57), 0.16, 0.17, rot_x=math.radians(6), segs=16, pinch_front=0.8),
        _oval_ring((0, 0.02, 1.66), 0.22, 0.24, rot_x=math.radians(8), segs=16, pinch_front=0.82),
        _oval_ring((0, 0.04, 1.82), 0.24, 0.27, rot_x=math.radians(12), segs=16, pinch_front=0.86),
        _oval_ring((0, 0.06, 1.98), 0.21, 0.25, rot_x=math.radians(18), segs=16, pinch_front=0.92),
        _oval_ring((0, 0.12, 2.12), 0.12, 0.18, rot_x=math.radians(24), segs=16, pinch_front=1.15),
        _oval_ring((0, 0.20, 2.18), 0.04, 0.07, rot_x=math.radians(28), segs=16, pinch_front=1.2),
    ]
    common.add_loft(bm_c, uv_c, hood_rings, color="indigo_dark", mat_idx=0)
    # Sculpted curved cowl brow-crest & jagged cheekbone shards framing the glowing eyes
    for side in (-1, 1):
        common.add_curved_blade(
            bm_c, uv_c,
            [(side * 0.17, 0.12, 1.72), (side * 0.20, 0.23, 1.88), (side * 0.08, 0.28, 2.06)],
            widths=[0.11, 0.12, 0.06], thicknesses=[0.07, 0.07, 0.04],
            up_vec=(side * 0.4, 0.8, 0.2), color="indigo", mat_idx=0, segs_around=8
        )
    obj_cloak = _finish_submesh("RiftCloak", bm_c, mats)

    # --- 2. RiftTendrils: Sweeping asymmetrical void claw tendrils reaching +Y ---
    bm_t = bmesh.new()
    uv_t = bm_t.loops.layers.uv.new("UVMap")
    tendrils = [
        ([(-0.46, -0.05, 1.48), (-0.82, 0.18, 1.56), (-0.98, 0.50, 1.48), (-0.84, 0.86, 1.32)], [0.05, 0.094, 0.056, 0.012], "indigo_dark"),
        ([(0.46, -0.05, 1.52), (0.84, 0.22, 1.66), (1.02, 0.54, 1.52), (0.86, 0.88, 1.36)], [0.05, 0.094, 0.056, 0.012], "indigo_dark"),
        ([(-0.36, -0.10, 1.12), (-0.70, 0.12, 1.02), (-0.86, 0.42, 0.92), (-0.68, 0.72, 0.98)], [0.04, 0.076, 0.044, 0.011], "indigo"),
        ([(0.36, -0.10, 1.16), (0.72, 0.14, 1.06), (0.90, 0.44, 0.96), (0.72, 0.74, 1.04)], [0.04, 0.076, 0.044, 0.011], "indigo"),
        ([(-0.24, -0.12, 1.78), (-0.54, 0.08, 2.04), (-0.60, 0.36, 2.24), (-0.42, 0.62, 2.30)], [0.036, 0.068, 0.040, 0.010], "indigo_dark"),
        ([(0.24, -0.12, 1.80), (0.56, 0.10, 2.08), (0.62, 0.38, 2.28), (0.44, 0.66, 2.36)], [0.036, 0.068, 0.040, 0.010], "indigo_dark"),
    ]
    for pts, radii, col in tendrils:
        spine, thick = common.smooth_path(pts, radii, steps=3)
        common.add_tube_along_points(bm_t, uv_t, spine, thick, color=col, mat_idx=0, segs=7, cap_ends=True)
    obj_tendrils = _finish_submesh("RiftTendrils", bm_t, mats)

    # --- 3. RiftCore: Cohesive glowing fracture crystal core, dual orbit rings, & 3 hooded eldritch eyes ---
    bm_core = bmesh.new()
    uv_cr = bm_core.loops.layers.uv.new("UVMap")
    common.add_cone(bm_core, uv_cr, r1=0.16, r2=0.0, depth=0.38, center=(0, 0.06, 1.62), color="indigo_light", mat_idx=2, segs=8)
    common.add_cone(bm_core, uv_cr, r1=0.16, r2=0.0, depth=0.38, center=(0, 0.06, 1.24), rot=(math.pi, 0, 0), color="indigo_light", mat_idx=2, segs=8)
    common.add_uv_sphere(bm_core, uv_cr, radius=0.105, center=(0, 0.08, 1.43), scale=(0.8, 0.8, 1.45), color="coral_light", mat_idx=2, u_segs=12, v_segs=8)
    common.add_torus(bm_core, uv_cr, major_r=0.34, minor_r=0.024, center=(0, 0.05, 1.43), rot=(math.radians(72), math.radians(24), 0), color="indigo_light", mat_idx=2, major_segs=20, minor_segs=6)
    common.add_torus(bm_core, uv_cr, major_r=0.25, minor_r=0.018, center=(0, 0.06, 1.43), rot=(math.radians(-64), math.radians(32), 0), color="coral_light", mat_idx=2, major_segs=18, minor_segs=6)
    # 3 curved glowing eldritch eyes nestled inside the sculpted hood
    for epos, esize, erot_y, ecol in [
        ((-0.095, 0.25, 1.87), (0.046, 0.036, 0.028), math.radians(-20), "amber_light"),
        ((0.095, 0.25, 1.86), (0.044, 0.036, 0.026), math.radians(22), "amber_light"),
        ((0.0, 0.245, 1.97), (0.026, 0.036, 0.055), math.radians(5), "coral_light"),
    ]:
        common.add_uv_sphere(bm_core, uv_cr, radius=1.0, center=epos, scale=esize, rot=(0, erot_y, 0), color=ecol, mat_idx=2, u_segs=10, v_segs=8)
    obj_core = _finish_submesh("RiftCore", bm_core, mats)

    objs = [obj_cloak, obj_tendrils, obj_core]
    out_path = os.path.join(common.MODELS_DIR, "enemy_rift_shadow.glb")
    common.export_glb(out_path, rigged=False)
    per_mesh = {o.name: common.tri_count([o]) for o in objs}
    return out_path, common.tri_count(objs), per_mesh


def build_pigeon_nest():
    """A deep bowl of woven twigs, with room for the pigeon and for the hats it steals (bed at Z=0.09)."""
    common.reset_scene()
    mats = common.get_or_create_materials()
    rng = random.Random(7)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")

    # The packed straw under the twigs: outer wall, rim, inner wall and bed, as (radius, height).
    # Uneven by the angle, so that the rim is no ring.
    segs = 20
    profile = [(0.60, 0.0), (0.74, 0.07), (0.77, 0.17), (0.72, 0.26), (0.64, 0.27), (0.56, 0.20), (0.50, 0.10), (0.24, 0.085)]
    rings = []
    for radius, height in profile:
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            swell = 1.0 + 0.025 * math.sin(3 * ang + 0.8) + 0.015 * math.sin(7 * ang)
            ring.append((math.cos(ang) * radius * swell, math.sin(ang) * radius * swell,
                         height * (1.0 + 0.10 * math.sin(2 * ang + 2.0))))
        rings.append(ring)
    faces = common.add_loft(bm, uv, rings, color="honey_wood_dark", mat_idx=0)
    common.set_bm_uv(bm, uv, faces[5 * segs:7 * segs] + faces[-1:], "honey_wood")

    def add_twig(points, radius, color):
        radii = [radius * (1.0 - 0.45 * i / (len(points) - 1)) for i in range(len(points))]
        common.add_tube_along_points(bm, uv, points, radii, color=color, mat_idx=0, segs=5)

    # Courses of bowed twigs that go round the bowl, each climbing or sinking a little across the next
    straws = ("sky_gold_dark", "honey_wood_light", "sky_gold_dark", "honey_wood", "market_yellow_dark")
    for radius, height, count in ((0.74, 0.07, 9), (0.785, 0.15, 10), (0.755, 0.24, 10), (0.69, 0.285, 10), (0.60, 0.24, 8), (0.55, 0.16, 7)):
        for i in range(count):
            start = 2.0 * math.pi * (i + rng.uniform(-0.2, 0.2)) / count
            sweep = rng.uniform(0.75, 1.15)
            climb = rng.uniform(-0.05, 0.05)
            bow = rng.uniform(0.010, 0.030)
            points = []
            for k in range(6):
                t = k / 5.0
                out = radius + bow * math.sin(t * math.pi * 2.0) + rng.uniform(-0.008, 0.008)
                ang = start + sweep * t
                points.append((math.cos(ang) * out, math.sin(ang) * out, height + climb * (t - 0.5) + 0.02 * math.sin(t * math.pi)))
            add_twig(points, rng.uniform(0.022, 0.032), rng.choice(straws))
    for i in range(14):
        ang, across = rng.uniform(0.0, math.tau), rng.uniform(0.0, math.tau)
        half = Vector((math.cos(across), math.sin(across), 0.0)) * rng.uniform(0.08, 0.17)
        at = Vector((math.cos(ang), math.sin(ang), 0.0)) * (0.42 * math.sqrt(rng.random())) + Vector((0, 0, 0.097))
        add_twig([at - half, at + half], 0.015, rng.choice(straws))
    # Loose ends that stick out of the rim
    for i in range(16):
        ang = 2.0 * math.pi * (i + rng.uniform(-0.3, 0.3)) / 16
        along = ang + rng.choice((-1, 1)) * rng.uniform(0.6, 1.1)
        root = Vector((math.cos(ang) * 0.70, math.sin(ang) * 0.70, rng.uniform(0.12, 0.25)))
        way = Vector((math.cos(along), math.sin(along), rng.uniform(0.35, 0.75))).normalized()
        length = rng.uniform(0.20, 0.32)
        bend = Vector((0, 0, -0.03))
        add_twig([root, root + way * length * 0.5, root + way * length + bend], rng.uniform(0.013, 0.019),
                 rng.choice(("honey_wood_dark", "honey_wood", "sky_gold_dark")))

    # What it moulted, and a price tag of the market worked into the straw
    for ang, lean, color in ((0.9, 0.5, "mint"), (2.5, -0.4, "cold_tile_dark"), (4.4, 0.3, "mint_light")):
        root = Vector((math.cos(ang) * 0.66, math.sin(ang) * 0.66, 0.26))
        out = Vector((math.cos(ang + lean), math.sin(ang + lean), 0.0))
        common.add_curved_blade(
            bm, uv, [root, root + out * 0.10 + Vector((0, 0, 0.10)), root + out * 0.24 + Vector((0, 0, 0.17))],
            widths=[0.03, 0.095, 0.03], thicknesses=[0.016, 0.018, 0.010],
            up_vec=(0, 0, 1), color=color, mat_idx=0, segs_around=6
        )
    common.add_box(bm, uv, size=(0.17, 0.018, 0.11), center=(0.30, 0.765, 0.19), rot=(math.radians(-14), math.radians(13), math.radians(-21)),
                   color="market_yellow", mat_idx=0, bevel=0.006, bevel_segs=1)
    common.add_box(bm, uv, size=(0.11, 0.012, 0.028), center=(0.304, 0.777, 0.20), rot=(math.radians(-14), math.radians(13), math.radians(-21)),
                   color="promo_red", mat_idx=0, bevel=0.003, bevel_segs=1)

    obj = _finish_submesh("PigeonNest", bm, mats)
    out_path = os.path.join(common.MODELS_DIR, "prop_pigeon_nest.glb")
    common.export_glb(out_path, rigged=False)
    return out_path, common.tri_count([obj]), {obj.name: common.tri_count([obj])}


def main():
    os.makedirs(common.MODELS_DIR, exist_ok=True)
    for fn in (build_pigeon, build_inspector, build_mannequin, build_rift_shadow, build_pigeon_nest):
        path, total, per_mesh = fn()
        name = os.path.basename(path)
        size_b = os.path.getsize(path)
        print(f"EXPORTED {name}: total={total} tris, per_mesh={per_mesh}, {size_b / 1024:.1f} KB")
        # The game joins each of them into one mesh, and one mesh may have 5,000 (tests/perf_check.gd).
        assert total <= 5000, f"{name} exceeded 5,000 tris: {total}"


if __name__ == "__main__":
    main()
