"""Hero Overhaul: 4 Stylized Toy PBR broom GLBs in assets/models/ (each sub-mesh <= 4,200 tris, total <= 12,000 tris)."""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import toy_lib as tl


def _add_gnarled_handle(handle_parts, mats, wood_key="wood", knob_key="wood_dark", radius_scale=1.0, gnarl=1.0):
    """Organically curved gnarled wood shaft with knot swellings & turned acorn pommel."""
    pts = [
        (0.0, -1.52, -0.02),
        (0.012 * gnarl, -1.15, -0.005),
        (0.005 * gnarl, -0.75, 0.012),
        (-0.010 * gnarl, -0.25, -0.008),
        (0.0, 0.30, 0.005),
        (0.008 * gnarl, 0.88, 0.018),
        (0.0, 1.32, 0.025),
        (0.0, 1.54, 0.095),
        (0.0, 1.76, 0.205),
        (0.0, 1.97, 0.275),
    ]
    # Natural knot taper: thicker near front elbow & mid-knot, slim at tail root
    radii = [
        0.064 * radius_scale,
        0.072 * radius_scale,
        0.082 * radius_scale,  # subtle knot swell
        0.077 * radius_scale,
        0.086 * radius_scale,  # mid knot swell
        0.092 * radius_scale,
        0.098 * radius_scale,  # elbow swell
        0.086 * radius_scale,
        0.074 * radius_scale,
        0.062 * radius_scale,
    ]
    bm = tl.bm_tube_curve(pts, radii, segments=14, cap_ends=True)
    handle_parts.append(tl.create_part("Shaft", bm, mats["matte"], wood_key, bevel_width=0.0, smooth=True))

    # Carved wood knot collars / burl rings
    for ky, kz, kr in [(-0.75, 0.012, 0.088), (0.30, 0.005, 0.092)]:
        bm_kn = tl.bm_torus(kr * radius_scale, 0.014, major_segs=14, minor_segs=6, center=(0.0, ky, kz), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        handle_parts.append(tl.create_part("WoodKnot", bm_kn, mats["matte"], knob_key, bevel_width=0.0, smooth=True))

    # Turned brass ferrule + sculpted acorn pommel knob at nose (+Y)
    bm_fer = tl.bm_torus(0.066 * radius_scale, 0.016, major_segs=14, minor_segs=6, center=(0.0, 1.93, 0.258), rot_euler=(math.pi * 0.5 - 0.38, 0.0, 0.0))
    handle_parts.append(tl.create_part("PommelFerrule", bm_fer, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    prof = [
        (0.001, -0.07),
        (0.074 * radius_scale, -0.055),
        (0.112 * radius_scale, -0.010),
        (0.114 * radius_scale, 0.025),
        (0.088 * radius_scale, 0.070),
        (0.042 * radius_scale, 0.105),
        (0.001, 0.120),
    ]
    bm_k = tl.bm_lathe(prof, segments=14, center=(0.0, 2.01, 0.285), rot_euler=(-0.42, 0.0, 0.0))
    handle_parts.append(tl.create_part("PommelKnob", bm_k, mats["matte"], knob_key, bevel_width=0.0, smooth=True))

    # Leather grip wrap & stitched seam strip near pilot saddle
    for gy in (0.90, 1.00, 1.10):
        bm_gr = tl.bm_torus(0.098 * radius_scale, 0.018, major_segs=14, minor_segs=6, center=(0.0, gy, 0.018), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        handle_parts.append(tl.create_part("GripWrap", bm_gr, mats["matte"], "terracotta_dark", bevel_width=0.0, smooth=True))


def _add_lush_bristles(
    bristle_parts,
    mats,
    wide_scale=(1.20, 1.0, 0.84),
    tail_len=0.92,
    main_key="yellow_mkt",
    dark_key="yellow_mkt_dark",
    light_key="yellow_mkt_light",
    belt_key="terracotta_dark",
    accent_key="mint",
    style="apprentice",
):
    """Lush, cohesive overlapping straw whisk flowing smoothly backward from the cinch belt."""
    wx, _, wz = wide_scale
    y_belt = -1.28
    y_end = y_belt - tail_len

    # Style tuning: distinct silhouette & fullness per broom tier
    if style == "apprentice":
        r_waist, r_mid, r_tail, flare_x = 0.145, 0.255, 0.215, 1.0
        n_outer, n_inner = 12, 8
        flyaway_spread = 0.025
    elif style == "reinforced":
        r_waist, r_mid, r_tail, flare_x = 0.155, 0.285, 0.255, 1.06
        n_outer, n_inner = 14, 10
        flyaway_spread = 0.020
    elif style == "caravel":
        r_waist, r_mid, r_tail, flare_x = 0.150, 0.305, 0.285, 1.24
        n_outer, n_inner = 14, 10
        flyaway_spread = 0.032
    else:  # turbo: sleek aerodynamic swept-back plume
        r_waist, r_mid, r_tail, flare_x = 0.148, 0.245, 0.140, 1.02
        n_outer, n_inner = 14, 8
        flyaway_spread = 0.018

    # 1. Cohesive sculpted whisk interior tucked strictly inside the overlapping ribbons
    core_len = tail_len * 0.84
    prof = [
        (0.001, -core_len * 0.48),
        (r_waist * 0.74, -core_len * 0.44),
        (r_mid * 0.68, -core_len * 0.12),
        (r_mid * 0.76, core_len * 0.14),
        (r_tail * 0.68, core_len * 0.36),
        (r_tail * 0.38, core_len * 0.46),
        (0.001, core_len * 0.48),
    ]
    bm_core = tl.bm_lathe(
        prof,
        segments=18,
        center=(0.0, y_belt - core_len * 0.48, 0.0),
        rot_euler=(math.pi * 0.5, 0.0, 0.0),
    )
    for v in bm_core.verts:
        v.co.x *= wx * flare_x
        v.co.z *= wz
    bristle_parts.append(tl.create_part("StrawBody", bm_core, mats["matte"], dark_key, bevel_width=0.0, smooth=True))

    # 2. Overlapping tucked-in straw collar stubs poking cleanly ahead of the belt
    for i in range(8):
        ang = 2.0 * math.pi * i / 8.0 + 0.18
        ca, sa = math.cos(ang), math.sin(ang)
        pts = [
            (ca * 0.095 * wx, y_belt - 0.02, sa * 0.095 * wz),
            (ca * 0.125 * wx, y_belt + 0.10, sa * 0.125 * wz - 0.005),
            (ca * 0.140 * wx, y_belt + 0.18, sa * 0.140 * wz - 0.012),
        ]
        bm_stub = tl.bm_tube_curve(pts, [(0.036, 0.022), (0.034, 0.020), (0.016, 0.010)], segments=6, cap_ends=True)
        bristle_parts.append(tl.create_part(f"CollarStub_{i}", bm_stub, mats["matte"], main_key if i % 2 == 0 else light_key, bevel_width=0.0, smooth=True))

    # 3. Overlapping broad shingle-like straw ribbons enveloping the whisk seamlessly edge-to-edge
    lock_idx = 0
    layers = [
        # Outer full-length hugging ribbon skirt (curves inward at tip to close end cleanly)
        (n_outer, 0.0, r_mid * 0.90, r_tail * 0.58, tail_len, 0.108, 0.044, main_key, light_key),
        # Upper layered overlap cape (adds lush sculpted broom fullness)
        (n_inner, math.pi / n_inner, r_mid * 0.96, r_mid * 0.78, tail_len * 0.66, 0.098, 0.040, dark_key, main_key),
    ]
    for count, phase, r_sw, r_tip, l_len, w_flat, t_thick, k_even, k_odd in layers:
        for i in range(count):
            ang = 2.0 * math.pi * i / count + phase
            ca, sa = math.cos(ang), math.sin(ang)
            # Gentle alternating wave & natural soft length stagger
            stagger = (0.045 if i % 2 == 0 else -0.025) if l_len >= tail_len * 0.9 else (0.03 if i % 2 == 0 else 0.0)
            y_l_end = y_belt - l_len - stagger
            droop = -0.032 - 0.022 * (1.0 - abs(ca))
            # Subtle flyaway on just 2-3 outer side strands for organic charm
            fly = flyaway_spread if (l_len >= tail_len * 0.9 and i % 4 == 1) else 0.0

            pts = [
                (ca * r_waist * 0.78 * wx * flare_x, y_belt, sa * r_waist * 0.78 * wz),
                (ca * r_sw * 0.88 * wx * flare_x, y_belt - l_len * 0.34, sa * r_sw * 0.88 * wz + droop * 0.25),
                (ca * r_sw * 1.00 * wx * flare_x + ca * fly * 0.5, y_belt - l_len * 0.70, sa * r_sw * 0.98 * wz + droop * 0.65),
                (ca * (r_tip + fly) * wx * flare_x, y_l_end, sa * (r_tip * 0.94 + fly * 0.4) * wz + droop),
            ]
            # Broad flattened overlapping ribbon cross-section oriented smoothly
            rads = [
                (w_flat * 0.55, t_thick * 0.80),
                (w_flat * 0.98, t_thick),
                (w_flat * 0.90, t_thick * 0.85),
                (w_flat * 0.36, t_thick * 0.45),
            ]
            bm_l = tl.bm_tube_curve(pts, rads, segments=6, cap_ends=True)
            key = k_even if i % 2 == 0 else k_odd
            bristle_parts.append(tl.create_part(f"StrawRibbon_{lock_idx}", bm_l, mats["matte"], key, bevel_width=0.0, smooth=True))
            lock_idx += 1

    # 4. Twin stitched leather cinch belts + brass buckle + dangling strap tail
    for by, br, bkey in [(y_belt - 0.02, r_waist * 1.06, belt_key), (y_belt - 0.20, r_mid * 0.84, accent_key)]:
        bm_belt = tl.bm_torus(
            br,
            0.028,
            major_segs=18,
            minor_segs=6,
            center=(0.0, by, 0.0),
            rot_euler=(math.pi * 0.5, 0.0, 0.0),
            scale=(wx * flare_x * 0.98, wz * 0.98, 1.0),
        )
        bristle_parts.append(tl.create_part("CinchBelt", bm_belt, mats["matte"], bkey, bevel_width=0.0, smooth=True))

    bz_top = r_mid * 0.84 * wz + 0.020
    bm_bframe = tl.bm_box((0.14, 0.072, 0.044), center=(0.0, y_belt - 0.20, bz_top))
    bristle_parts.append(tl.create_part("BeltBuckle", bm_bframe, mats["metal"], "gold", bevel_width=0.010, bevel_segments=1))
    bm_btong = tl.bm_box((0.024, 0.082, 0.024), center=(0.0, y_belt - 0.20, bz_top + 0.018))
    bristle_parts.append(tl.create_part("BuckleTongue", bm_btong, mats["metal"], "gold_light", bevel_width=0.005, bevel_segments=1))
    bm_tail = tl.bm_box((0.068, 0.13, 0.022), center=(0.0, y_belt - 0.28, bz_top - 0.012), rot_euler=(0.30, 0.0, 0.0))
    bristle_parts.append(tl.create_part("BeltTail", bm_tail, mats["matte"], belt_key, bevel_width=0.005, bevel_segments=1))


def _add_ornate_lantern(lantern_parts, mats, pos=(0.0, 1.94, -0.06), cap_key="mint", glow_key="amber_light", armored=False):
    """Hanging brass lantern with wrought-iron hook, fluted cap, brass cage, warm glowing bulb & finial."""
    px, py, pz = pos
    # Curved wrought-iron hook
    hook_pts = [
        (px, py - 0.02, pz + 0.30),
        (px, py + 0.02, pz + 0.24),
        (px, py, pz + 0.17),
    ]
    bm_hk = tl.bm_tube_curve(hook_pts, [0.018, 0.018, 0.020], segments=8, cap_ends=True)
    lantern_parts.append(tl.create_part("LanternHook", bm_hk, mats["metal"], "slate", bevel_width=0.0, smooth=True))

    # Fluted stepped chimney cap
    cap_prof = [
        (0.001, 0.0),
        (0.145, 0.01),
        (0.130, 0.05),
        (0.075, 0.11),
        (0.055, 0.15),
        (0.001, 0.16),
    ]
    bm_cap = tl.bm_lathe(cap_prof, segments=14, center=(px, py, pz + 0.05))
    lantern_parts.append(tl.create_part("LanternCap", bm_cap, mats["matte"], cap_key, bevel_width=0.0, smooth=True))

    # Brass chimney collar ring
    bm_col = tl.bm_torus(0.062, 0.014, major_segs=14, minor_segs=6, center=(px, py, pz + 0.155))
    lantern_parts.append(tl.create_part("LanternCollar", bm_col, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Warm glowing bulb
    bm_bulb = tl.bm_sphere(0.098, u_segs=14, v_segs=10, scale=(1.0, 1.0, 1.12), center=(px, py, pz - 0.02))
    lantern_parts.append(tl.create_part("LanternBulb", bm_bulb, mats["emissive"], glow_key, bevel_width=0.0, smooth=True))

    # Brass protective cage (2 crossed hoops + bottom cup + drop finial)
    for rot in ((math.pi * 0.5, 0.0, 0.0), (0.0, math.pi * 0.5, 0.0)):
        bm_c = tl.bm_torus(0.116, 0.013, major_segs=16, minor_segs=6, center=(px, py, pz - 0.02), rot_euler=rot)
        lantern_parts.append(tl.create_part("LanternCage", bm_c, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    fin_prof = [
        (0.001, -0.07),
        (0.032, -0.03),
        (0.078, 0.0),
        (0.088, 0.025),
        (0.001, 0.03),
    ]
    bm_fin = tl.bm_lathe(fin_prof, segments=12, center=(px, py, pz - 0.13))
    lantern_parts.append(tl.create_part("LanternFinial", bm_fin, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    if armored:
        bm_ring = tl.bm_torus(0.128, 0.020, major_segs=16, minor_segs=6, center=(px, py, pz - 0.02))
        lantern_parts.append(tl.create_part("ArmorRing", bm_ring, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))
        for bx in (-0.052, 0.0, 0.052):
            bm_bar = tl.bm_box((0.020, 0.026, 0.21), center=(px + bx, py + 0.105, pz - 0.02))
            lantern_parts.append(tl.create_part("ArmorBar", bm_bar, mats["metal"], "slate_dark", bevel_width=0.004, bevel_segments=1))


def _add_hardware_and_pennant(hw_parts, mats, pennant_pos=(0.35, -1.38, 0.30), flag_key="mint", emblem_key="gold", add_charm=True):
    """Fluttering S-curved pennant flag + dangling brass star charm."""
    px, py, pz = pennant_pos
    bm_pole = tl.bm_cylinder(0.024, 0.015, 0.76, segments=10, center=(px, py, pz))
    hw_parts.append(tl.create_part("MastPole", bm_pole, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))
    bm_fin = tl.bm_sphere(0.032, u_segs=10, v_segs=6, center=(px, py, pz + 0.39))
    hw_parts.append(tl.create_part("MastFinial", bm_fin, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Fluttering S-curved pennant ribbon
    pts = [
        (px, py - 0.015, pz + 0.27),
        (px + 0.030, py - 0.15, pz + 0.265),
        (px - 0.025, py - 0.30, pz + 0.255),
        (px + 0.020, py - 0.45, pz + 0.245),
        (px - 0.010, py - 0.56, pz + 0.240),
    ]
    rads = [(0.012, 0.105), (0.012, 0.092), (0.011, 0.070), (0.010, 0.042), (0.006, 0.012)]
    bm_flag = tl.bm_tube_curve(pts, rads, segments=6, cap_ends=True)
    hw_parts.append(tl.create_part("PennantCloth", bm_flag, mats["matte"], flag_key, bevel_width=0.0, smooth=True))

    bm_em = tl.bm_box((0.038, 0.085, 0.085), center=(px + 0.015, py - 0.15, pz + 0.265), rot_euler=(0.785, 0.0, 0.0))
    hw_parts.append(tl.create_part("PennantEmblem", bm_em, mats["metal"], emblem_key, bevel_width=0.006, bevel_segments=1))

    if add_charm:
        # Dangling leather cord + 8-point brass lucky star charm
        bm_cord = tl.bm_cylinder(0.011, 0.011, 0.20, segments=8, center=(0.0, 1.54, -0.02))
        hw_parts.append(tl.create_part("CharmCord", bm_cord, mats["matte"], "terracotta_dark", bevel_width=0.0, smooth=True))
        bm_ring = tl.bm_torus(0.026, 0.007, major_segs=12, minor_segs=6, center=(0.0, 1.54, -0.11), rot_euler=(0.0, math.pi * 0.5, 0.0))
        hw_parts.append(tl.create_part("CharmRing", bm_ring, mats["metal"], "gold", bevel_width=0.0, smooth=True))
        bm_st1 = tl.bm_box((0.16, 0.036, 0.16), center=(0.0, 1.54, -0.22))
        bm_st2 = tl.bm_box((0.16, 0.036, 0.16), center=(0.0, 1.54, -0.22), rot_euler=(0.0, 0.785, 0.0))
        hw_parts.append(tl.create_part("StarCharmA", bm_st1, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))
        hw_parts.append(tl.create_part("StarCharmB", bm_st2, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))


def build_apprentice():
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)

    handle_parts, bristle_parts, basket_parts, lantern_parts, hw_parts = [], [], [], [], []

    _add_gnarled_handle(handle_parts, mats, wood_key="wood", knob_key="wood_dark", radius_scale=1.0, gnarl=1.0)
    _add_lush_bristles(bristle_parts, mats, wide_scale=(1.18, 1.0, 0.84), tail_len=0.88, main_key="yellow_mkt", dark_key="yellow_mkt_dark", light_key="yellow_mkt_light", belt_key="terracotta_dark", accent_key="mint", style="apprentice")
    _add_ornate_lantern(lantern_parts, mats, pos=(0.0, 1.93, -0.08), cap_key="mint", glow_key="amber_light")
    _add_hardware_and_pennant(hw_parts, mats, pennant_pos=(0.36, -1.38, 0.30), flag_key="mint", emblem_key="gold", add_charm=True)

    # Detailed woven 2-slot wicker basket at y=-1.08, z=-0.18
    by, bz = -1.08, -0.18
    bm_tub = tl.bm_cylinder(0.32, 0.43, 0.50, segments=18, center=(0.0, by, bz))
    basket_parts.append(tl.create_part("WickerBody", bm_tub, mats["matte"], "gold_dark", bevel_width=0.015, bevel_segments=1))
    # Braided top rim & woven horizontal hoops
    bm_rim = tl.bm_torus(0.435, 0.046, major_segs=20, minor_segs=8, center=(0.0, by, bz + 0.25))
    basket_parts.append(tl.create_part("WickerRim", bm_rim, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))
    for hz, hr in [(-0.15, 0.355), (0.04, 0.395)]:
        bm_hp = tl.bm_torus(hr, 0.024, major_segs=18, minor_segs=6, center=(0.0, by, bz + hz))
        basket_parts.append(tl.create_part("WickerHoop", bm_hp, mats["matte"], "terracotta_dark", bevel_width=0.0, smooth=True))
    # 10 vertical beveled wooden slats
    for i in range(10):
        ang = 2.0 * math.pi * i / 10.0
        sx, sy = math.sin(ang) * 0.405, by + math.cos(ang) * 0.405
        bm_sl = tl.bm_box((0.068, 0.032, 0.48), center=(sx, sy, bz), rot_euler=(0.0, 0.0, -ang))
        basket_parts.append(tl.create_part(f"WickerSlat_{i}", bm_sl, mats["matte"], "wood", bevel_width=0.008, bevel_segments=1))
    # Suspension straps linking basket rim to broom shaft
    for side in (-1.0, 1.0):
        bm_st = tl.bm_box((0.05, 0.09, 0.22), center=(side * 0.26, by, -0.02), rot_euler=(0.0, side * -0.65, 0.0))
        basket_parts.append(tl.create_part(f"HangerStrap_{side}", bm_st, mats["matte"], "terracotta_dark", bevel_width=0.008, bevel_segments=1))

    objs = [
        tl.join_objects(handle_parts, "Handle", max_tris=4200),
        tl.join_objects(bristle_parts, "Bristles", max_tris=4200),
        tl.join_objects(basket_parts, "Basket", max_tris=4200),
        tl.join_objects(lantern_parts, "Lantern", max_tris=4200),
        tl.join_objects(hw_parts, "Hardware", max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "veh_broom_apprentice.glb"), objs)


def build_reinforced():
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)

    handle_parts, bristle_parts, basket_parts, lantern_parts, hw_parts = [], [], [], [], []

    _add_gnarled_handle(handle_parts, mats, wood_key="wood_dark", knob_key="slate_dark", radius_scale=1.14, gnarl=0.6)
    _add_lush_bristles(bristle_parts, mats, wide_scale=(1.28, 1.0, 0.90), tail_len=0.84, main_key="yellow_mkt", dark_key="yellow_mkt_dark", light_key="yellow_mkt_light", belt_key="slate_dark", accent_key="terracotta_dark", style="reinforced")
    _add_ornate_lantern(lantern_parts, mats, pos=(0.0, 1.96, -0.06), cap_key="slate_dark", glow_key="amber_light", armored=True)
    _add_hardware_and_pennant(hw_parts, mats, pennant_pos=(0.44, -1.42, 0.32), flag_key="promo_red", emblem_key="gold", add_charm=False)

    # 4 heavy iron reinforcement bands with brass rivets + curved front steel prow bumper
    for idx, (by, bz) in enumerate([(-0.95, -0.01), (-0.25, -0.01), (0.55, 0.01), (1.35, 0.025)]):
        bm_band = tl.bm_torus(0.114, 0.025, major_segs=16, minor_segs=6, center=(0.0, by, bz), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        hw_parts.append(tl.create_part(f"IronBand_{idx}", bm_band, mats["metal"], "slate", bevel_width=0.0, smooth=True))
        for side in (-1.0, 1.0):
            bm_riv = tl.bm_sphere(0.022, u_segs=8, v_segs=6, center=(side * 0.135, by, bz))
            hw_parts.append(tl.create_part(f"Rivet_{idx}_{side}", bm_riv, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    bumper_pts = [
        (-0.18, 1.48, 0.06),
        (-0.17, 1.88, 0.15),
        (0.0, 2.13, 0.19),
        (0.17, 1.88, 0.15),
        (0.18, 1.48, 0.06),
    ]
    bm_bump = tl.bm_tube_curve(bumper_pts, [0.028] * 5, segments=8, cap_ends=True)
    hw_parts.append(tl.create_part("ProwBumper", bm_bump, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))

    # 3-Slot Slatted Oak & Iron Crate Basket at y=-1.08, z=-0.22
    by, bz = -1.08, -0.22
    bw, bd, bh = 0.96, 0.80, 0.52
    bm_floor = tl.bm_box((bw, bd, 0.07), center=(0.0, by, bz - bh * 0.5 + 0.035))
    basket_parts.append(tl.create_part("CrateFloor", bm_floor, mats["matte"], "wood_dark", bevel_width=0.014, bevel_segments=1))

    for hz in (bz - 0.14, bz + 0.04, bz + 0.21):
        for sy in (by - bd * 0.47, by + bd * 0.47):
            bm_p = tl.bm_box((bw, 0.05, 0.11), center=(0.0, sy, hz))
            basket_parts.append(tl.create_part("CratePlankFB", bm_p, mats["matte"], "wood", bevel_width=0.010, bevel_segments=1))
        for sx in (-bw * 0.47, bw * 0.47):
            bm_p = tl.bm_box((0.05, bd, 0.11), center=(sx, by, hz))
            basket_parts.append(tl.create_part("CratePlankLR", bm_p, mats["matte"], "wood", bevel_width=0.010, bevel_segments=1))

    for sx in (-bw * 0.49, bw * 0.49):
        for sy in (by - bd * 0.49, by + bd * 0.49):
            bm_post = tl.bm_box((0.095, 0.095, bh + 0.04), center=(sx, sy, bz))
            basket_parts.append(tl.create_part("CornerL", bm_post, mats["metal"], "slate_dark", bevel_width=0.012, bevel_segments=1))
            bm_cap = tl.bm_box((0.125, 0.125, 0.065), center=(sx, sy, bz + bh * 0.5 + 0.015))
            basket_parts.append(tl.create_part("CornerCap", bm_cap, mats["metal"], "gold", bevel_width=0.010, bevel_segments=1))

    objs = [
        tl.join_objects(handle_parts, "Handle", max_tris=4200),
        tl.join_objects(bristle_parts, "Bristles", max_tris=4200),
        tl.join_objects(basket_parts, "Basket", max_tris=4200),
        tl.join_objects(lantern_parts, "Lantern", max_tris=4200),
        tl.join_objects(hw_parts, "Hardware", max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "veh_broom_reinforced.glb"), objs)


def build_caravel():
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)

    handle_parts, hull_parts, bristle_parts, basket_parts, lantern_parts, hw_parts = [], [], [], [], [], []

    _add_gnarled_handle(handle_parts, mats, wood_key="wood", knob_key="gold", radius_scale=1.05, gnarl=0.4)
    _add_lush_bristles(bristle_parts, mats, wide_scale=(1.42, 1.0, 0.80), tail_len=0.98, main_key="yellow_mkt", dark_key="yellow_mkt_dark", light_key="cream", belt_key="indigo", accent_key="gold", style="caravel")

    # Clinker-stepped curved toy caravel hull + keel + sweeping prow + terracotta gunwales
    hull_pts = [
        (0.0, -1.45, -0.14),
        (0.0, -0.75, -0.23),
        (0.0, 0.20, -0.23),
        (0.0, 1.05, -0.15),
        (0.0, 1.62, 0.06),
        (0.0, 1.98, 0.35),
        (0.0, 2.13, 0.57),
    ]
    hull_radii = [
        (0.42, 0.18),
        (0.56, 0.24),
        (0.54, 0.24),
        (0.44, 0.22),
        (0.28, 0.18),
        (0.14, 0.14),
        (0.05, 0.06),
    ]
    bm_hull = tl.bm_tube_curve(hull_pts, hull_radii, segments=14, cap_ends=True)
    hull_parts.append(tl.create_part("CaravelHull", bm_hull, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))

    # Gunwales & clinker strake trims
    for side in (-1.0, 1.0):
        for z_off, r_rail, rkey in [(-0.02, 0.048, "terracotta"), (-0.12, 0.032, "wood_light")]:
            rail_pts = [
                (side * 0.42, -1.42, z_off),
                (side * 0.56, -0.65, z_off - 0.02),
                (side * 0.54, 0.30, z_off - 0.02),
                (side * 0.41, 1.15, z_off + 0.06),
                (side * 0.21, 1.72, z_off + 0.24),
                (side * 0.05, 2.04, z_off + 0.46),
            ]
            bm_rail = tl.bm_tube_curve(rail_pts, [r_rail] * 6, segments=8, cap_ends=True)
            hull_parts.append(tl.create_part(f"Strake_{side}", bm_rail, mats["matte"], rkey, bevel_width=0.0, smooth=True))

    # Sculpted golden bow figurehead crest
    bm_crest = tl.bm_sphere(0.11, u_segs=12, v_segs=8, scale=(0.75, 1.35, 1.1), center=(0.0, 2.16, 0.59))
    hull_parts.append(tl.create_part("Figurehead", bm_crest, mats["metal"], "gold", bevel_width=0.0, smooth=True))
    bm_fwing = tl.bm_box((0.26, 0.14, 0.05), center=(0.0, 2.06, 0.48), rot_euler=(0.45, 0.0, 0.0))
    hull_parts.append(tl.create_part("FigureheadScroll", bm_fwing, mats["metal"], "gold", bevel_width=0.012, bevel_segments=1))

    # Twin Amber Bow Lanterns on port & starboard brass davits
    for side in (-1.0, 1.0):
        bm_arm = tl.bm_box((0.26, 0.055, 0.055), center=(side * 0.30, 1.56, 0.14), rot_euler=(0.0, side * -0.25, 0.0))
        lantern_parts.append(tl.create_part(f"Davit_{side}", bm_arm, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))
        _add_ornate_lantern(lantern_parts, mats, pos=(side * 0.43, 1.58, 0.08), cap_key="mint", glow_key="amber_light")

    # 5-Slot Rear Cargo Cage with turned brass balusters
    by, bz = -1.08, -0.14
    cw, cd, ch = 1.12, 0.88, 0.54
    bm_deck = tl.bm_box((cw, cd, 0.07), center=(0.0, by, bz - ch * 0.5))
    basket_parts.append(tl.create_part("CargoDeck", bm_deck, mats["matte"], "wood", bevel_width=0.014, bevel_segments=1))

    for sx in (-cw * 0.47, cw * 0.47):
        for sy in (by - cd * 0.47, by + cd * 0.47):
            bm_p = tl.bm_cylinder(0.036, 0.036, ch, segments=10, center=(sx, sy, bz))
            basket_parts.append(tl.create_part("CagePost", bm_p, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))
    for rz in (bz - 0.06, bz + ch * 0.46):
        for sy in (by - cd * 0.47, by + cd * 0.47):
            bm_r = tl.bm_box((cw, 0.045, 0.045), center=(0.0, sy, rz))
            basket_parts.append(tl.create_part("CageRailFB", bm_r, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))
        for sx in (-cw * 0.47, cw * 0.47):
            bm_r = tl.bm_box((0.045, cd, 0.045), center=(sx, by, rz))
            basket_parts.append(tl.create_part("CageRailLR", bm_r, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    _add_hardware_and_pennant(hw_parts, mats, pennant_pos=(0.48, -1.48, 0.36), flag_key="promo_red", emblem_key="gold", add_charm=False)

    objs = [
        tl.join_objects(handle_parts, "Handle", max_tris=4200),
        tl.join_objects(hull_parts, "Hull", max_tris=4200),
        tl.join_objects(bristle_parts, "Bristles", max_tris=4200),
        tl.join_objects(basket_parts, "Basket", max_tris=4200),
        tl.join_objects(lantern_parts, "Lantern", max_tris=4200),
        tl.join_objects(hw_parts, "Hardware", max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "veh_broom_caravel.glb"), objs)


def build_turbo():
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)

    handle_parts, turb_parts, bristle_parts, basket_parts, hw_parts = [], [], [], [], []

    _add_gnarled_handle(handle_parts, mats, wood_key="indigo_dark", knob_key="gold", radius_scale=1.08, gnarl=0.2)
    for side in (-1.0, 1.0):
        bm_rib = tl.bm_box((0.035, 2.25, 0.045), center=(side * 0.10, 0.05, 0.0))
        handle_parts.append(tl.create_part(f"GoldRib_{side}", bm_rib, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    _add_lush_bristles(bristle_parts, mats, wide_scale=(1.22, 1.0, 0.80), tail_len=1.06, main_key="yellow_mkt", dark_key="amber_dark", light_key="amber_light", belt_key="indigo_dark", accent_key="coral", style="turbo")

    # Twin Side Arcane Jet Turbines
    for side in (-1.0, 1.0):
        tx, ty, tz = side * 0.55, -0.32, 0.02
        bm_pyl = tl.bm_box((0.46, 0.24, 0.08), center=(side * 0.28, ty, tz), rot_euler=(0.0, side * 0.08, 0.0))
        turb_parts.append(tl.create_part(f"Pylon_{side}", bm_pyl, mats["metal"], "slate_dark", bevel_width=0.012, bevel_segments=1))

        prof = [
            (0.11, -0.45),
            (0.20, -0.32),
            (0.23, 0.05),
            (0.21, 0.34),
            (0.15, 0.44),
            (0.001, 0.40),
        ]
        bm_turb = tl.bm_lathe(prof, segments=16, center=(tx, ty, tz), rot_euler=(-math.pi * 0.5, 0.0, 0.0))
        turb_parts.append(tl.create_part(f"Pod_{side}", bm_turb, mats["metal"], "slate", bevel_width=0.0, smooth=True))

        bm_in = tl.bm_torus(0.195, 0.028, major_segs=16, minor_segs=6, center=(tx, ty + 0.38, tz), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        turb_parts.append(tl.create_part(f"Intake_{side}", bm_in, mats["metal"], "gold", bevel_width=0.0, smooth=True))

        bm_r1 = tl.bm_torus(0.232, 0.018, major_segs=16, minor_segs=6, center=(tx, ty + 0.14, tz), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        bm_r2 = tl.bm_torus(0.228, 0.018, major_segs=16, minor_segs=6, center=(tx, ty - 0.10, tz), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        turb_parts.append(tl.create_part(f"RuneIndigo_{side}", bm_r1, mats["rune_indigo"], "indigo_light", bevel_width=0.0, smooth=True))
        turb_parts.append(tl.create_part(f"RuneAmber_{side}", bm_r2, mats["emissive"], "amber_light", bevel_width=0.0, smooth=True))

        bm_ex = tl.bm_cylinder(0.13, 0.05, 0.24, segments=12, center=(tx, ty - 0.48, tz), rot_euler=(math.pi * 0.5, 0.0, 0.0))
        turb_parts.append(tl.create_part(f"Exhaust_{side}", bm_ex, mats["emissive"], "amber_light", bevel_width=0.0, smooth=True))

    # 5-Slot Reinforced Arcane Cargo Cage
    by, bz = -1.08, -0.18
    cw, cd, ch = 1.12, 0.88, 0.54
    bm_deck = tl.bm_box((cw, cd, 0.07), center=(0.0, by, bz - ch * 0.5))
    basket_parts.append(tl.create_part("TurboDeck", bm_deck, mats["matte"], "indigo_dark", bevel_width=0.014, bevel_segments=1))

    for sx in (-cw * 0.47, cw * 0.47):
        for sy in (by - cd * 0.47, by + cd * 0.47):
            bm_p = tl.bm_cylinder(0.038, 0.038, ch, segments=10, center=(sx, sy, bz))
            basket_parts.append(tl.create_part("TurboPost", bm_p, mats["metal"], "gold", bevel_width=0.0, smooth=True))
    for rz in (bz - 0.06, bz + ch * 0.46):
        for sy in (by - cd * 0.47, by + cd * 0.47):
            bm_r = tl.bm_box((cw, 0.045, 0.045), center=(0.0, sy, rz))
            basket_parts.append(tl.create_part("TurboRailFB", bm_r, mats["metal"], "slate", bevel_width=0.008, bevel_segments=1))
        for sx in (-cw * 0.47, cw * 0.47):
            bm_r = tl.bm_box((0.045, cd, 0.045), center=(sx, by, rz))
            basket_parts.append(tl.create_part("TurboRailLR", bm_r, mats["metal"], "slate", bevel_width=0.008, bevel_segments=1))

    # Stylized Magnetic Front Winch Nose + Swept Tail Fins + Pennant
    bm_hub = tl.bm_cylinder(0.11, 0.11, 0.26, segments=14, center=(0.0, 1.98, 0.08), rot_euler=(0.0, math.pi * 0.5, 0.0))
    hw_parts.append(tl.create_part("MagDrum", bm_hub, mats["metal"], "gold", bevel_width=0.010, bevel_segments=1))
    for side in (-1.0, 1.0):
        prong_pts = [
            (side * 0.14, 1.82, 0.10),
            (side * 0.18, 2.02, 0.12),
            (side * 0.13, 2.20, 0.14),
        ]
        bm_pr = tl.bm_tube_curve(prong_pts, [0.045, 0.045, 0.048], segments=8, cap_ends=True)
        hw_parts.append(tl.create_part(f"MagProng_{side}", bm_pr, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))
        bm_tip = tl.bm_box((0.09, 0.09, 0.09), center=(side * 0.13, 2.23, 0.14))
        hw_parts.append(tl.create_part(f"MagTip_{side}", bm_tip, mats["metal"], "slate_light", bevel_width=0.010, bevel_segments=1))

        bm_fin = tl.bm_box((0.30, 0.42, 0.045), center=(side * 0.28, -1.48, 0.16), rot_euler=(0.0, side * -0.45, side * 0.22))
        hw_parts.append(tl.create_part(f"TailFin_{side}", bm_fin, mats["matte"], "coral", bevel_width=0.012, bevel_segments=1))

    bm_core = tl.bm_sphere(0.085, u_segs=12, v_segs=8, center=(0.0, 2.08, 0.12))
    hw_parts.append(tl.create_part("MagCoreGlow", bm_core, mats["emissive"], "amber_light", bevel_width=0.0, smooth=True))
    _add_hardware_and_pennant(hw_parts, mats, pennant_pos=(0.48, -1.45, 0.34), flag_key="indigo_light", emblem_key="gold", add_charm=False)

    objs = [
        tl.join_objects(handle_parts, "Handle", max_tris=4200),
        tl.join_objects(turb_parts, "Turbines", max_tris=4200),
        tl.join_objects(bristle_parts, "Bristles", max_tris=4200),
        tl.join_objects(basket_parts, "Basket", max_tris=4200),
        tl.join_objects(hw_parts, "Hardware", max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "veh_broom_turbo.glb"), objs)


def main():
    t1 = build_apprentice()
    t2 = build_reinforced()
    t3 = build_caravel()
    t4 = build_turbo()
    print(f"[BROOMS OVERHAUL DONE] tris: apprentice={t1}, reinforced={t2}, caravel={t3}, turbo={t4}")


if __name__ == "__main__":
    main()
