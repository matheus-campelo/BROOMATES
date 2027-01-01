"""Generate the 4 vehicle prop GLBs in assets/models/ (every sub-mesh <= 4,200 tris).

The grimoire, the contract, the altar and the book stand are in build_reading_props.py.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import toy_lib as tl


def build_winch():
    """prop_winch.glb: separate Bracket, Drum (centered (0,0,0) on X), and Hook (pivot (0,0,0) pointing -Z)."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    bracket_parts, drum_parts, hook_parts = [], [], []

    # 1. Bracket (mounting brackets, crossbar, fairlead nozzle at (0, 0.06, -0.18))
    for side in (-1.0, 1.0):
        bm_br = tl.bm_cylinder(0.036, 0.036, 0.40, segments=12, center=(side * 0.17, -0.14, 0.04), rot_euler=(1.22, 0.0, 0.0))
        bracket_parts.append(tl.create_part(f"BracketArm_{side}", bm_br, mats["matte"], "wood_dark", bevel_width=0.008, bevel_segments=1))
        bm_cap = tl.bm_sphere(0.044, u_segs=10, v_segs=8, center=(side * 0.17, 0.0, 0.0))
        bracket_parts.append(tl.create_part(f"BracketCap_{side}", bm_cap, mats["metal"], "slate", bevel_width=0.0, smooth=True))

    bm_cross = tl.bm_box((0.36, 0.06, 0.06), center=(0.0, -0.22, 0.06))
    bracket_parts.append(tl.create_part("BracketCrossbar", bm_cross, mats["metal"], "slate_dark", bevel_width=0.010, bevel_segments=1))

    bm_neck = tl.bm_cylinder(0.036, 0.048, 0.14, segments=12, center=(0.0, 0.04, -0.10), rot_euler=(-0.35, 0.0, 0.0))
    bracket_parts.append(tl.create_part("FairleadNeck", bm_neck, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))
    bm_fair = tl.bm_torus(0.064, 0.026, major_segs=18, minor_segs=8, center=(0.0, 0.06, -0.18), rot_euler=(0.0, 0.0, 0.0))
    bracket_parts.append(tl.create_part("FairleadRing", bm_fair, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # 2. Drum (centered at (0,0,0) on X axis so winch.gd rotate_x spins cleanly)
    bm_ax = tl.bm_cylinder(0.032, 0.032, 0.48, segments=12, center=(0.0, 0.0, 0.0), rot_euler=(0.0, math.pi * 0.5, 0.0))
    drum_parts.append(tl.create_part("Axle", bm_ax, mats["metal"], "slate", bevel_width=0.0, smooth=True))

    bm_dr = tl.bm_cylinder(0.098, 0.098, 0.24, segments=18, center=(0.0, 0.0, 0.0), rot_euler=(0.0, math.pi * 0.5, 0.0))
    drum_parts.append(tl.create_part("DrumCore", bm_dr, mats["matte"], "yellow_mkt", bevel_width=0.0, smooth=True))
    for rx in (-0.075, -0.025, 0.025, 0.075):
        bm_coil = tl.bm_torus(0.096, 0.018, major_segs=18, minor_segs=8, center=(rx, 0.0, 0.0), rot_euler=(0.0, math.pi * 0.5, 0.0))
        drum_parts.append(tl.create_part("RopeCoil", bm_coil, mats["matte"], "cream_dark", bevel_width=0.0, smooth=True))

    for side in (-1.0, 1.0):
        bm_fl = tl.bm_cylinder(0.148, 0.148, 0.038, segments=20, center=(side * 0.12, 0.0, 0.0), rot_euler=(0.0, math.pi * 0.5, 0.0))
        drum_parts.append(tl.create_part(f"Flange_{side}", bm_fl, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    bm_cr = tl.bm_box((0.035, 0.055, 0.19), center=(0.245, 0.0, 0.07))
    drum_parts.append(tl.create_part("CrankArm", bm_cr, mats["metal"], "slate", bevel_width=0.008, bevel_segments=1))
    bm_gr = tl.bm_cylinder(0.032, 0.028, 0.11, segments=12, center=(0.30, 0.0, 0.15), rot_euler=(0.0, math.pi * 0.5, 0.0))
    drum_parts.append(tl.create_part("CrankGrip", bm_gr, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    # 3. Hook (local origin at top of shank (0,0,0) pointing -Z; placed below fairlead at (0, 0.06, -0.22))
    bm_shank = tl.bm_cylinder(0.030, 0.030, 0.18, segments=12, center=(0.0, 0.0, -0.09))
    hook_parts.append(tl.create_part("HookShank", bm_shank, mats["metal"], "slate", bevel_width=0.0, smooth=True))
    bm_weight = tl.bm_sphere(0.082, u_segs=16, v_segs=10, center=(0.0, 0.0, -0.19))
    hook_parts.append(tl.create_part("HookWeight", bm_weight, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    for i in range(3):
        ang = 2.0 * math.pi * i / 3.0
        ca, sa = math.cos(ang), math.sin(ang)
        claw_pts = [
            (0.0, 0.0, -0.22),
            (ca * 0.09, sa * 0.09, -0.24),
            (ca * 0.16, sa * 0.16, -0.19),
            (ca * 0.17, sa * 0.17, -0.12),
        ]
        bm_claw = tl.bm_tube_curve(claw_pts, [0.028, 0.026, 0.024, 0.016], segments=10, cap_ends=True)
        hook_parts.append(tl.create_part(f"HookClaw_{i}", bm_claw, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))

        bm_barb = tl.bm_cylinder(0.042, 0.004, 0.075, segments=10, center=(ca * 0.17, sa * 0.17, -0.09))
        hook_parts.append(tl.create_part(f"HookBarb_{i}", bm_barb, mats["metal"], "slate_light", bevel_width=0.0, smooth=True))

    objs = [
        tl.join_objects(bracket_parts, "Bracket", max_tris=4200),
        tl.join_objects(drum_parts, "Drum", max_tris=4200),
        tl.join_objects(hook_parts, "Hook", location=(0.0, 0.06, -0.20), max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_winch.glb"), objs)


def build_broom_seat():
    """prop_broom_seat.glb: sculpted leather saddle cushion, clean rolled trim backrest, stirrup brackets & footpegs."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    cushion_parts, frame_parts = [], []

    # Wooden saddle post & horizontal footpeg crossbar (matching broom_seat.tscn)
    bm_post = tl.bm_cylinder(0.058, 0.048, 0.14, segments=14, center=(0.0, 0.0, 0.0))
    frame_parts.append(tl.create_part("SeatPost", bm_post, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))

    # Brass shaft clamp collar at bottom of post (clear saddle mount detail)
    bm_clamp = tl.bm_torus(0.068, 0.016, major_segs=16, minor_segs=6, center=(0.0, 0.0, -0.045))
    frame_parts.append(tl.create_part("PostClamp", bm_clamp, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    bm_bar = tl.bm_cylinder(0.032, 0.032, 0.84, segments=12, center=(0.0, 0.08, -0.21), rot_euler=(0.0, math.pi * 0.5, 0.0))
    frame_parts.append(tl.create_part("FootPegBar", bm_bar, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))
    for side in (-1.0, 1.0):
        bm_knob = tl.bm_sphere(0.056, u_segs=12, v_segs=8, scale=(1.1, 1.0, 1.0), center=(side * 0.44, 0.08, -0.21))
        frame_parts.append(tl.create_part(f"PegKnob_{side}", bm_knob, mats["matte"], "wood", bevel_width=0.0, smooth=True))
        bm_ring = tl.bm_torus(0.036, 0.010, major_segs=12, minor_segs=6, center=(side * 0.36, 0.08, -0.21), rot_euler=(0.0, math.pi * 0.5, 0.0))
        frame_parts.append(tl.create_part(f"PegCollar_{side}", bm_ring, mats["metal"], "gold", bevel_width=0.0, smooth=True))

        # Curved leather & brass stirrup strap connecting saddle plate down around shaft zone to FootPegBar
        strap_pts = [
            (side * 0.14, 0.02, 0.055),
            (side * 0.21, 0.04, -0.01),
            (side * 0.23, 0.06, -0.10),
            (side * 0.20, 0.08, -0.18),
            (side * 0.18, 0.08, -0.21),
        ]
        bm_strap = tl.bm_tube_curve(strap_pts, [(0.018, 0.032), (0.018, 0.030), (0.018, 0.030), (0.018, 0.028), (0.020, 0.026)], segments=8, cap_ends=True)
        frame_parts.append(tl.create_part(f"StirrupStrap_{side}", bm_strap, mats["matte"], "terracotta_dark", bevel_width=0.0, smooth=True))

        # Brass anchor ring where stirrup wraps FootPegBar
        bm_anc = tl.bm_torus(0.038, 0.012, major_segs=12, minor_segs=6, center=(side * 0.18, 0.08, -0.21), rot_euler=(0.0, math.pi * 0.5, 0.0))
        frame_parts.append(tl.create_part(f"StirrupRing_{side}", bm_anc, mats["metal"], "gold", bevel_width=0.0, smooth=True))

        # Brass buckle near top of stirrup strap
        bm_buck = tl.bm_box((0.036, 0.058, 0.042), center=(side * 0.215, 0.045, -0.02))
        frame_parts.append(tl.create_part(f"StirrupBuckle_{side}", bm_buck, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    # Brass mounting bracket under cushion
    bm_plate = tl.bm_box((0.30, 0.24, 0.035), center=(0.0, -0.01, 0.055))
    frame_parts.append(tl.create_part("SaddleBracket", bm_plate, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    # Sculpted padded leather saddle cushion
    bm_cush = tl.bm_sphere(0.28, u_segs=18, v_segs=12, scale=(1.08, 0.96, 0.38), center=(0.0, 0.0, 0.115))
    cushion_parts.append(tl.create_part("SaddleCushion", bm_cush, mats["matte"], "terracotta", bevel_width=0.0, smooth=True))

    # Raised stitched cream piping along cushion rim (offset outside surface to prevent z-fighting)
    bm_pipe = tl.bm_torus(0.278, 0.018, major_segs=24, minor_segs=8, center=(0.0, 0.0, 0.115), scale=(1.07, 0.95, 1.0))
    cushion_parts.append(tl.create_part("CushionPiping", bm_pipe, mats["matte"], "cream", bevel_width=0.0, smooth=True))

    # Curved wrap-around backrest (mint/teal pad with top strictly below z=0.375)
    back_pts = [
        (-0.24, -0.15, 0.235),
        (-0.14, -0.23, 0.250),
        (0.0, -0.26, 0.255),
        (0.14, -0.23, 0.250),
        (0.24, -0.15, 0.235),
    ]
    bm_back = tl.bm_tube_curve(back_pts, [(0.056, 0.105), (0.062, 0.115), (0.066, 0.120), (0.062, 0.115), (0.056, 0.105)], segments=12, cap_ends=True)
    cushion_parts.append(tl.create_part("BackrestPad", bm_back, mats["matte"], "mint", bevel_width=0.0, smooth=True))

    # Clean smooth rolled cream bolster resting cleanly ABOVE BackrestPad & slightly wider (zero clipping/z-fighting!)
    trim_pts = [
        (-0.235, -0.155, 0.352),
        (-0.14, -0.23, 0.378),
        (0.0, -0.26, 0.388),
        (0.14, -0.23, 0.378),
        (0.235, -0.155, 0.352),
    ]
    bm_trim = tl.bm_tube_curve(trim_pts, [(0.072, 0.044), (0.078, 0.048), (0.082, 0.052), (0.078, 0.048), (0.072, 0.044)], segments=12, cap_ends=True)
    cushion_parts.append(tl.create_part("BackrestTrim", bm_trim, mats["matte"], "cream", bevel_width=0.0, smooth=True))

    for rx in (-0.12, 0.0, 0.12):
        bm_stud = tl.bm_sphere(0.020, u_segs=8, v_segs=6, center=(rx, -0.326, 0.255))
        frame_parts.append(tl.create_part("BackStud", bm_stud, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    objs = [
        tl.join_objects(cushion_parts, "SeatCushion", max_tris=4200),
        tl.join_objects(frame_parts, "SeatFrame", max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_broom_seat.glb"), objs)


def build_arcane_horn():
    """prop_arcane_horn.glb: Clamp, separate Bell (pivot (0,0,0) facing +Y), separate Bulb (at (0,-0.21,0))."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    clamp_parts, bell_parts, bulb_parts = [], [], []

    # 1. Clamp (mounting bracket below horn)
    bm_cl = tl.bm_cylinder(0.032, 0.032, 0.28, segments=12, center=(-0.10, -0.02, -0.08), rot_euler=(0.0, 1.05, 0.0))
    clamp_parts.append(tl.create_part("ClampArm", bm_cl, mats["metal"], "slate", bevel_width=0.0, smooth=True))
    bm_ring = tl.bm_torus(0.046, 0.015, major_segs=14, minor_segs=6, center=(0.0, -0.02, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    clamp_parts.append(tl.create_part("ClampCollar", bm_ring, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))

    # 2. Bell (pivot (0,0,0): coiled brass bugle curl + flared brass bell toward +Y + dark inner throat)
    bell_prof = [
        (0.028, -0.14),
        (0.034, -0.02),
        (0.046, 0.12),
        (0.085, 0.21),
        (0.165, 0.29),
        (0.190, 0.315),
        (0.160, 0.325),
        (0.135, 0.285),
        (0.001, 0.275),
    ]
    bm_bell = tl.bm_lathe(bell_prof, segments=22, center=(0.0, 0.0, 0.0), rot_euler=(-math.pi * 0.5, 0.0, 0.0))
    bell_parts.append(tl.create_part("HornBell", bm_bell, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Curled horn loop coil
    bm_curl = tl.bm_torus(0.080, 0.026, major_segs=20, minor_segs=8, center=(0.0, -0.08, 0.06), rot_euler=(0.0, math.pi * 0.5, 0.0))
    bell_parts.append(tl.create_part("HornCurl", bm_curl, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Dark wood inner throat disk
    bm_thr = tl.bm_cylinder(0.145, 0.145, 0.015, segments=18, center=(0.0, 0.285, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    bell_parts.append(tl.create_part("HornThroat", bm_thr, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))

    # 3. Bulb (centered at (0, -0.21, 0) Blender / (0, 0, +0.21) Godot so tween squash scales cleanly)
    bulb_prof = [
        (0.001, -0.125),
        (0.068, -0.105),
        (0.102, -0.035),
        (0.095, 0.045),
        (0.052, 0.100),
        (0.034, 0.125),
        (0.001, 0.130),
    ]
    bm_bulb = tl.bm_lathe(bulb_prof, segments=18, center=(0.0, 0.0, 0.0), rot_euler=(-math.pi * 0.5, 0.0, 0.0))
    bulb_parts.append(tl.create_part("SqueezeBulb", bm_bulb, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))
    bm_fer = tl.bm_torus(0.038, 0.012, major_segs=14, minor_segs=6, center=(0.0, 0.105, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    bulb_parts.append(tl.create_part("BulbFerrule", bm_fer, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    objs = [
        tl.join_objects(clamp_parts, "Clamp", max_tris=4200),
        tl.join_objects(bell_parts, "Bell", max_tris=4200),
        tl.join_objects(bulb_parts, "Bulb", location=(0.0, -0.21, 0.0), max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_arcane_horn.glb"), objs)


def build_bait_chicken():
    """prop_bait_chicken.glb: hilarious chunky wind-up rubber hen, facing +Y, separate Key at (0,-0.24,0.03)."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    body_parts, key_parts = [], []

    # 1. Body: seamless sculpted organic rubber hen (tail -> plump belly -> arched neck -> head)
    hen_pts = [
        (0.0, -0.25, 0.19),
        (0.0, -0.17, 0.09),
        (0.0, -0.03, 0.02),
        (0.0, 0.11, 0.06),
        (0.0, 0.17, 0.22),
        (0.0, 0.19, 0.38),
        (0.0, 0.19, 0.45),
    ]
    hen_rads = [
        (0.055, 0.095),
        (0.145, 0.130),
        (0.195, 0.168),
        (0.170, 0.155),
        (0.088, 0.088),
        (0.112, 0.112),
        (0.065, 0.055),
    ]
    bm_hen = tl.bm_tube_curve(hen_pts, hen_rads, segments=16, cap_ends=True)
    body_parts.append(tl.create_part("HenBody", bm_hen, mats["matte"], "yellow_mkt", bevel_width=0.0, smooth=True))

    # Flared plump wing feathers on left & right
    for side in (-1.0, 1.0):
        w_pts = [
            (side * 0.17, 0.05, 0.06),
            (side * 0.22, -0.05, 0.04),
            (side * 0.19, -0.16, 0.07),
        ]
        bm_w = tl.bm_tube_curve(w_pts, [(0.038, 0.085), (0.042, 0.095), (0.022, 0.055)], segments=10, cap_ends=True)
        body_parts.append(tl.create_part(f"Wing_{side}", bm_w, mats["matte"], "yellow_mkt_light", bevel_width=0.0, smooth=True))

    # Sculpted triple red comb on crown + floppy wattle under beak
    for cy, cz, cr in [(0.23, 0.50, 0.045), (0.18, 0.525, 0.055), (0.13, 0.495, 0.042)]:
        bm_c = tl.bm_sphere(cr, u_segs=10, v_segs=8, scale=(0.55, 1.0, 1.35), center=(0.0, cy, cz))
        body_parts.append(tl.create_part("CombLobe", bm_c, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))
    bm_wat = tl.bm_sphere(0.045, u_segs=10, v_segs=8, scale=(0.65, 0.75, 1.45), center=(0.0, 0.28, 0.30))
    body_parts.append(tl.create_part("Wattle", bm_wat, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))

    # Expressive wide goofy eyes + pupils
    for side in (-1.0, 1.0):
        bm_scl = tl.bm_sphere(0.038, u_segs=10, v_segs=8, scale=(0.9, 0.55, 1.05), center=(side * 0.068, 0.275, 0.42))
        body_parts.append(tl.create_part(f"EyeWhite_{side}", bm_scl, mats["matte"], "cream_light", bevel_width=0.0, smooth=True))
        bm_pup = tl.bm_sphere(0.020, u_segs=8, v_segs=6, scale=(0.9, 0.5, 1.0), center=(side * 0.072, 0.294, 0.422))
        body_parts.append(tl.create_part(f"EyePupil_{side}", bm_pup, mats["matte"], "indigo_dark", bevel_width=0.0, smooth=True))

    # Open shouting golden beak pointing +Y
    bm_bk1 = tl.bm_cylinder(0.044, 0.008, 0.11, segments=12, center=(0.0, 0.33, 0.39), rot_euler=(-1.35, 0.0, 0.0))
    bm_bk2 = tl.bm_cylinder(0.036, 0.008, 0.09, segments=12, center=(0.0, 0.32, 0.345), rot_euler=(-1.85, 0.0, 0.0))
    body_parts.append(tl.create_part("UpperBeak", bm_bk1, mats["matte"], "amber", bevel_width=0.0, smooth=True))
    body_parts.append(tl.create_part("LowerBeak", bm_bk2, mats["matte"], "amber_dark", bevel_width=0.0, smooth=True))

    # Chunky webbed golden feet resting near z=-0.18
    for side in (-1.0, 1.0):
        bm_ft = tl.bm_box((0.12, 0.17, 0.042), center=(side * 0.095, 0.03, -0.165), rot_euler=(0.0, 0.0, side * -0.18))
        body_parts.append(tl.create_part(f"Foot_{side}", bm_ft, mats["matte"], "amber", bevel_width=0.014, bevel_segments=1))

    # 2. Key (wind-up brass key at location (0, -0.24, 0.03) rotating around local -Y/Z)
    bm_sh = tl.bm_cylinder(0.018, 0.018, 0.13, segments=10, center=(0.0, -0.065, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    key_parts.append(tl.create_part("KeyShaft", bm_sh, mats["metal"], "gold", bevel_width=0.0, smooth=True))
    for side in (-1.0, 1.0):
        bm_kr = tl.bm_torus(0.046, 0.014, major_segs=16, minor_segs=6, center=(side * 0.052, -0.145, 0.0), rot_euler=(0.0, 0.0, 0.0))
        key_parts.append(tl.create_part(f"KeyRing_{side}", bm_kr, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    objs = [
        tl.join_objects(body_parts, "Body", max_tris=4200),
        tl.join_objects(key_parts, "Key", location=(0.0, -0.24, 0.03), max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_bait_chicken.glb"), objs)


def main():
    tw = build_winch()
    ts = build_broom_seat()
    th = build_arcane_horn()
    tb = build_bait_chicken()
    print(f"[PROPS DONE] tris: winch={tw}, seat={ts}, horn={th}, bait={tb}")


if __name__ == "__main__":
    main()
