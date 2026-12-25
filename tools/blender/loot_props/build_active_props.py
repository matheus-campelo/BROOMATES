"""Builders for the 8 Active-Scene Props (zero greybox replacement)."""

import math
from common import (
    MAT_EMISSIVE,
    MAT_GLASS,
    MAT_MATTE,
    MAT_METAL,
    ToyBuilder,
    export_objects_glb,
)


def build_shared_crate(mats):
    """1.05m reinforced wooden cargo crate with diagonal slats, iron bands, brass plate & winch ring."""
    b = ToyBuilder("prop_shared_crate")

    # Inner plank core (1.01m cube, Z=0.02..1.03)
    b.add_box((0.99, 0.99, 0.99), "wood_base", pos=(0, 0, 0.525), bevel=0.014, segments=1)

    # 12 chunky outer frame beams (1.05m span)
    for sx in (-0.485, 0.485):
        for sy in (-0.485, 0.485):
            b.add_box((0.08, 0.08, 1.05), "wood_dark", pos=(sx, sy, 0.525), bevel=0.010, segments=1)
    for sz in (0.04, 1.01):
        for sy in (-0.485, 0.485):
            b.add_box((1.05, 0.08, 0.08), "wood_dark", pos=(0, sy, sz), bevel=0.010, segments=1)
        for sx in (-0.485, 0.485):
            b.add_box((0.08, 1.05, 0.08), "wood_dark", pos=(sx, 0, sz), bevel=0.010, segments=1)

    # Diagonal brace slats on all 4 vertical faces
    for side in (-1, 1):
        b.add_box((1.16, 0.04, 0.09), "wood_dark", pos=(0, side * 0.495, 0.525), rot=(0, math.pi / 4, 0), bevel=0.008, segments=1)
        b.add_box((0.04, 1.16, 0.09), "wood_dark", pos=(side * 0.495, 0, 0.525), rot=(math.pi / 4, 0, 0), bevel=0.008, segments=1)

    # 8 corner iron bumper caps (Mat_Toy_Metal)
    for cx in (-0.495, 0.495):
        for cy in (-0.495, 0.495):
            for cz in (0.045, 1.005):
                b.add_box((0.11, 0.11, 0.11), "cold_tile_dark", pos=(cx, cy, cz), bevel=0.012, segments=1, mat_idx=MAT_METAL)

    # Iron horizontal strapping band around middle
    for sy in (-0.505, 0.505):
        b.add_box((1.06, 0.025, 0.065), "cold_tile_base", pos=(0, sy, 0.525), bevel=0.005, segments=1, mat_idx=MAT_METAL)
    for sx in (-0.505, 0.505):
        b.add_box((0.025, 1.06, 0.065), "cold_tile_base", pos=(sx, 0, 0.525), bevel=0.005, segments=1, mat_idx=MAT_METAL)

    # Top reinforced yellow/brass plate + chunky winch tie-ring (Z=1.05..1.32)
    b.add_cylinder(0.22, 0.05, "yellow_base", pos=(0, 0, 1.07), segs=16, radius2=0.18, bevel=0.008, bevel_segs=1)
    b.add_cylinder(0.11, 0.04, "gold_base", pos=(0, 0, 1.10), segs=12, bevel=0.006, bevel_segs=1, mat_idx=MAT_METAL)
    b.add_torus(0.115, 0.030, "gold_light", pos=(0, 0, 1.20), rot=(math.pi / 2, 0, 0), major_segs=18, minor_segs=8, mat_idx=MAT_METAL)

    return b.build_and_export("prop_shared_crate.glb", mats)


def build_mooring_post(mats):
    """Harbor mooring bollard ~2.05m tall with terracotta plinth, indigo post, yellow collar & brass ring."""
    b = ToyBuilder("prop_mooring_post")

    # Stone/terracotta octagonal plinth (Z=0..0.24)
    b.add_cylinder(0.50, 0.22, "terracotta_base", pos=(0, 0, 0.11), segs=16, radius2=0.40, bevel=0.02, bevel_segs=2)
    # Bolted iron flange base collar (Z=0.22..0.29)
    b.add_cylinder(0.32, 0.07, "cold_tile_dark", pos=(0, 0, 0.255), segs=16, bevel=0.01, bevel_segs=1, mat_idx=MAT_METAL)
    for idx in range(6):
        ang = (idx / 6.0) * 2.0 * math.pi
        b.add_cylinder(0.024, 0.03, "gold_light", pos=(math.cos(ang) * 0.27, math.sin(ang) * 0.27, 0.295), segs=8, bevel=0.004, bevel_segs=1, mat_idx=MAT_METAL)

    # Tapered indigo iron bollard post (Z=0.26..1.58)
    b.add_cylinder(0.24, 1.32, "indigo_base", pos=(0, 0, 0.92), segs=18, radius2=0.19, bevel=0.016, bevel_segs=1)
    # 4 vertical reinforcement ribs
    for idx in range(4):
        ang = (idx / 4.0) * 2.0 * math.pi + math.pi / 4.0
        b.add_box((0.04, 0.06, 0.86), "indigo_dark", pos=(math.cos(ang) * 0.21, math.sin(ang) * 0.21, 0.72), rot=(0, 0, ang), bevel=0.008, segments=1)

    # Cross mooring horn pin near top
    b.add_cylinder(0.048, 0.62, "cold_tile_light", pos=(0, 0, 1.38), rot=(0, math.pi / 2, 0), segs=12, bevel=0.01, bevel_segs=1, mat_idx=MAT_METAL)
    for sx in (-0.31, 0.31):
        b.add_sphere(0.062, "gold_base", pos=(sx, 0, 1.38), u_segs=10, v_segs=8, mat_idx=MAT_METAL)

    # Yellow caution collar band
    b.add_cylinder(0.228, 0.15, "yellow_base", pos=(0, 0, 1.18), segs=18, bevel=0.012, bevel_segs=1)

    # Brass dome cap & chunky top tie-ring
    b.add_sphere(0.23, "gold_base", pos=(0, 0, 1.58), scale=(1.0, 1.0, 0.72), u_segs=16, v_segs=10, mat_idx=MAT_METAL)
    b.add_cylinder(0.075, 0.08, "gold_light", pos=(0, 0, 1.74), segs=12, bevel=0.008, bevel_segs=1, mat_idx=MAT_METAL)
    b.add_torus(0.145, 0.036, "gold_light", pos=(0, 0, 1.90), rot=(math.pi / 2, 0, 0), major_segs=20, minor_segs=8, mat_idx=MAT_METAL)

    return b.build_and_export("prop_mooring_post.glb", mats)


def build_street_phone(mats):
    """Retro Brazilian orelhao street phone with separate Body, Hood, and Handset meshes."""
    # 1. Body (origin 0,0,0; pole at Y=-0.18, phone box facing +Y)
    body = ToyBuilder("Body")
    # Stone foot pad
    body.add_cylinder(0.32, 0.11, "cold_tile_dark", pos=(0, -0.18, 0.055), segs=16, radius2=0.26, bevel=0.015, bevel_segs=1)
    # Brushed steel pole + flange collars
    body.add_cylinder(0.075, 2.38, "cold_tile_light", pos=(0, -0.18, 1.24), segs=14, bevel=0.008, bevel_segs=1, mat_idx=MAT_METAL)
    for cz in (0.14, 1.02, 2.26):
        body.add_cylinder(0.105, 0.05, "cold_tile_base", pos=(0, -0.18, cz), segs=14, bevel=0.008, bevel_segs=1, mat_idx=MAT_METAL)

    # Teal retro payphone chassis (facing +Y)
    body.add_box((0.38, 0.22, 0.54), "mint_base", pos=(0, -0.04, 1.32), bevel=0.025, segments=2)
    # Chrome faceplate bezel (+Y)
    body.add_box((0.31, 0.03, 0.44), "cold_tile_light", pos=(0, 0.07, 1.32), bevel=0.008, segments=1, mat_idx=MAT_METAL)
    # 3x4 tactile keypad buttons
    for r in range(4):
        for c in range(3):
            kx = 0.01 + (c - 1) * 0.052
            kz = 1.31 - r * 0.048
            body.add_box((0.034, 0.024, 0.032), "cream_light", pos=(kx, 0.088, kz), bevel=0.005, segments=1)
    # Gold coin slot & coral coin return flap
    body.add_box((0.14, 0.028, 0.055), "gold_base", pos=(0.04, 0.086, 1.46), bevel=0.006, segments=1, mat_idx=MAT_METAL)
    body.add_box((0.09, 0.026, 0.06), "coral_base", pos=(0.05, 0.085, 1.13), bevel=0.006, segments=1)
    # Handset cradle hook on -X side + hanging cord loop
    body.add_box((0.06, 0.07, 0.08), "cold_tile_dark", pos=(-0.15, 0.07, 1.40), bevel=0.008, segments=1, mat_idx=MAT_METAL)
    body.add_tube_path([(-0.13, 0.08, 1.21), (-0.15, 0.09, 1.02), (-0.09, 0.06, 0.96), (-0.06, 0.04, 1.06)], 0.012, "cold_tile_dark", segs=8)

    # Top yellow A.R.C.A. header plate frame (keeps front +Y face flat/clear for Label3D)
    body.add_box((1.28, 0.07, 0.38), "gold_base", pos=(0, -0.18, 2.50), bevel=0.016, segments=1)
    body.add_box((1.18, 0.08, 0.30), "yellow_base", pos=(0, -0.18, 2.50), bevel=0.010, segments=1)

    body_obj = body.to_object(mats, obj_name="Body", origin=(0, 0, 0))

    # 2. Hood (origin (0, -0.20, 1.62) Blender -> (0, 1.62, +0.20) Godot, matches phone.tscn!)
    hood = ToyBuilder("Hood")
    # Classic Brazilian orelhao dome: +X rotation tilts crown toward -Y (back) and opens mouth toward +Y/down!
    hood_rot = (0.72, 0.0, 0.0)
    hood_pos = (0.0, 0.04, 0.10)
    # Outer terracotta-coral dome profile (open bottom, rounded crown)
    shell_outer = [
        (0.60, 0.00),
        (0.62, 0.14),
        (0.57, 0.36),
        (0.44, 0.58),
        (0.24, 0.72),
        (0.02, 0.78),
    ]
    hood.add_lathe(shell_outer, "terracotta_base", pos=hood_pos, rot=hood_rot, segs=22, cap_bottom=False, cap_top=True)
    # Rim torus lip around orelhao opening
    hood.add_torus(0.595, 0.036, "terracotta_light", pos=hood_pos, rot=hood_rot, major_segs=22, minor_segs=8)
    # Inner warm cream acoustic lining dome
    shell_inner = [
        (0.54, 0.02),
        (0.55, 0.14),
        (0.50, 0.34),
        (0.38, 0.54),
        (0.19, 0.66),
        (0.02, 0.71),
    ]
    hood.add_lathe(shell_inner, "cream_light", pos=hood_pos, rot=hood_rot, segs=20, cap_bottom=False, cap_top=True)
    # Warm glowing dome lamp tucked inside hood roof
    hood.add_sphere(0.070, "amber_light", pos=(0, 0.08, 0.48), u_segs=12, v_segs=8, mat_idx=MAT_EMISSIVE)

    hood_obj = hood.to_object(mats, obj_name="Hood", origin=(0.0, -0.20, 1.62))

    # 3. Handset (origin (-0.13, 0.10, 1.36) Blender -> (-0.13, 1.36, -0.10) Godot!)
    handset = ToyBuilder("Handset")
    # Curved retro phone receiver grip + ear/mouth cups
    grip_pts = [
        (0.0, 0.02, -0.15),
        (0.0, 0.05, -0.06),
        (0.0, 0.05, 0.06),
        (0.0, 0.02, 0.15),
    ]
    handset.add_tube_path(grip_pts, 0.026, "cold_tile_dark", segs=10)
    handset.add_cylinder(0.052, 0.055, "cold_tile_dark", pos=(0, -0.005, 0.155), rot=(math.pi / 2, 0, 0), segs=14, radius2=0.036, bevel=0.008, bevel_segs=1)
    handset.add_cylinder(0.052, 0.055, "cold_tile_dark", pos=(0, -0.005, -0.155), rot=(math.pi / 2, 0, 0), segs=14, radius2=0.036, bevel=0.008, bevel_segs=1)

    handset_obj = handset.to_object(mats, obj_name="Handset", origin=(-0.13, 0.10, 1.36))

    return export_objects_glb("prop_street_phone.glb", [body_obj, hood_obj, handset_obj], expect_z0=True)


def build_lantern(mats):
    """Warm street lantern ~4.1m tall on curved bracket/post with glowing amber glass."""
    b = ToyBuilder("prop_lantern")

    # Stepped stone & iron pedestal base (Z=0..0.44)
    b.add_cylinder(0.30, 0.20, "cold_tile_dark", pos=(0, 0, 0.10), segs=12, radius2=0.22, bevel=0.02, bevel_segs=1)
    b.add_cylinder(0.18, 0.24, "cold_tile_base", pos=(0, 0, 0.30), segs=12, radius2=0.14, bevel=0.015, bevel_segs=1, mat_idx=MAT_METAL)

    # Tapered wooden pole (Z=0.40..3.98)
    b.add_cylinder(0.115, 3.58, "wood_dark", pos=(0, 0, 2.19), segs=14, radius2=0.080, bevel=0.012, bevel_segs=1)
    for bz in (1.4, 2.8, 3.88):
        b.add_torus(0.102 if bz < 3.0 else 0.088, 0.022, "gold_base", pos=(0, 0, bz), major_segs=14, minor_segs=6, mat_idx=MAT_METAL)

    # Curved S-scroll bracket arm extending toward +Y (+0.68m)
    arm_pts = [
        (0.0, 0.06, 3.88),
        (0.0, 0.28, 4.02),
        (0.0, 0.52, 4.06),
        (0.0, 0.68, 3.96),
        (0.0, 0.68, 3.88),
    ]
    b.add_tube_path(arm_pts, 0.036, "cold_tile_dark", segs=10, mat_idx=MAT_METAL)
    # Decorative under-brace scroll
    brace_pts = [
        (0.0, 0.08, 3.45),
        (0.0, 0.22, 3.68),
        (0.0, 0.44, 3.92),
    ]
    b.add_tube_path(brace_pts, 0.022, "gold_base", segs=8, mat_idx=MAT_METAL)

    # Hanging teal lantern hood & finial
    lx, ly = 0.0, 0.68
    b.add_cylinder(0.28, 0.18, "mint_base", pos=(lx, ly, 3.78), segs=14, radius2=0.06, bevel=0.016, bevel_segs=1, mat_idx=MAT_METAL)
    b.add_sphere(0.055, "gold_light", pos=(lx, ly, 3.90), u_segs=10, v_segs=8, mat_idx=MAT_METAL)
    # Glowing amber glass lantern globe
    b.add_sphere(0.185, "amber_light", pos=(lx, ly, 3.55), scale=(1.0, 1.0, 1.18), u_segs=14, v_segs=10, mat_idx=MAT_EMISSIVE)
    # Brass protective cage ribs & bottom finial
    b.add_torus(0.195, 0.016, "gold_base", pos=(lx, ly, 3.55), major_segs=14, minor_segs=6, mat_idx=MAT_METAL)
    b.add_cylinder(0.08, 0.06, "mint_dark", pos=(lx, ly, 3.33), segs=12, radius2=0.02, bevel=0.008, bevel_segs=1, mat_idx=MAT_METAL)

    return b.build_and_export("prop_lantern.glb", mats)


def build_landing_pad(mats):
    """Radius 3.0m circular arcane landing pad with segmented ring, amber rune core & corner beacons."""
    # Split cleanly into 2 meshes so both stay well under 4,500 tris
    base = ToyBuilder("PadBase")
    # Outer foundation ring (radius 3.0m, Z=0..0.11, beveled walk-on lip)
    base.add_cylinder(3.00, 0.11, "cold_tile_dark", pos=(0, 0, 0.055), segs=32, radius2=2.92, bevel=0.025, bevel_segs=1)
    # Inner raised teal platform disk (radius 2.60m, Z=0.08..0.14)
    base.add_cylinder(2.60, 0.06, "mint_base", pos=(0, 0, 0.11), segs=32, radius2=2.54, bevel=0.016, bevel_segs=1)
    # Recessed dark arcane inlay well (radius 1.45m, Z=0.12..0.15)
    base.add_cylinder(1.45, 0.03, "indigo_base", pos=(0, 0, 0.135), segs=24, bevel=0.008, bevel_segs=1)
    # 8 brass radial seam ribs dividing outer teal ring
    for idx in range(8):
        ang = (idx / 8.0) * 2.0 * math.pi + math.pi / 8.0
        rx = math.cos(ang) * 2.05
        ry = math.sin(ang) * 2.05
        base.add_box((1.05, 0.11, 0.03), "gold_base", pos=(rx, ry, 0.145), rot=(0, 0, ang), bevel=0.008, segments=1, mat_idx=MAT_METAL)

    base_obj = base.to_object(mats, obj_name="PadBase", origin=(0, 0, 0))

    runes = ToyBuilder("PadRunes")
    # Glowing amber arcane centerpiece ring & 4-point compass star
    runes.add_torus(1.22, 0.045, "amber_light", pos=(0, 0, 0.145), major_segs=28, minor_segs=6, mat_idx=MAT_EMISSIVE)
    runes.add_cylinder(0.42, 0.03, "amber_light", pos=(0, 0, 0.150), segs=16, bevel=0.006, bevel_segs=1, mat_idx=MAT_EMISSIVE)
    for ang in (0.0, math.pi / 2.0):
        runes.add_box((1.95, 0.16, 0.028), "amber_light", pos=(0, 0, 0.152), rot=(0, 0, ang), bevel=0.006, segments=1, mat_idx=MAT_EMISSIVE)

    # 4 low-profile perimeter hazard corner beacon pods at N/S/E/W
    for idx in range(4):
        ang = (idx / 4.0) * 2.0 * math.pi
        bx = math.cos(ang) * 2.74
        by = math.sin(ang) * 2.74
        runes.add_box((0.46, 0.34, 0.12), "yellow_base", pos=(bx, by, 0.14), rot=(0, 0, ang + math.pi / 2.0), bevel=0.020, segments=1)
        runes.add_cylinder(0.11, 0.05, "amber_light", pos=(bx, by, 0.20), segs=12, bevel=0.008, bevel_segs=1, mat_idx=MAT_EMISSIVE)

    runes_obj = runes.to_object(mats, obj_name="PadRunes", origin=(0, 0, 0))
    return export_objects_glb("prop_landing_pad.glb", [base_obj, runes_obj], expect_z0=True)


def build_tumble_pad(mats):
    """Chunky comic springy hazard bumper pad (~2.5m diameter) for arena TumblePad."""
    b = ToyBuilder("prop_tumble_pad")

    # Outer heavy hazard base ring (radius 1.25m, Z=0..0.10)
    b.add_cylinder(1.25, 0.10, "cold_tile_dark", pos=(0, 0, 0.05), segs=24, radius2=1.18, bevel=0.018, bevel_segs=1)
    # 8 yellow caution rim bumper tabs
    for idx in range(8):
        ang = (idx / 8.0) * 2.0 * math.pi
        tx = math.cos(ang) * 1.12
        ty = math.sin(ang) * 1.12
        b.add_box((0.28, 0.20, 0.08), "yellow_base", pos=(tx, ty, 0.10), rot=(0, 0, ang + math.pi / 2.0), bevel=0.014, segments=1)

    # Exposed metallic coil spring ring peeking under cushion
    b.add_torus(0.76, 0.048, "cold_tile_light", pos=(0, 0, 0.12), major_segs=20, minor_segs=8, mat_idx=MAT_METAL)

    # Plump coral-red bouncy bumper cushion torus + dome top
    b.add_torus(0.84, 0.13, "promo_red_base", pos=(0, 0, 0.17), major_segs=24, minor_segs=10)
    b.add_cylinder(0.82, 0.10, "coral_base", pos=(0, 0, 0.18), segs=22, radius2=0.76, bevel=0.025, bevel_segs=2)

    # Glowing amber comic bullseye spring cap
    b.add_cylinder(0.46, 0.05, "amber_light", pos=(0, 0, 0.235), segs=18, bevel=0.012, bevel_segs=1, mat_idx=MAT_EMISSIVE)
    b.add_sphere(0.18, "yellow_light", pos=(0, 0, 0.25), scale=(1, 1, 0.45), u_segs=12, v_segs=8)

    return b.build_and_export("prop_tumble_pad.glb", mats)


def build_wood_signpost(mats):
    """Ornate wooden guild signpost frame & posts matching SignTakeoff/SignRings (~3.35m wide)."""
    b = ToyBuilder("prop_wood_signpost")

    # Twin sturdy chamfered honey-wood posts at X=±1.44 (Z=0..2.38) with stone/iron feet
    for sx in (-1.44, 1.44):
        b.add_cylinder(0.17, 0.18, "cold_tile_dark", pos=(sx, 0, 0.09), segs=10, radius2=0.14, bevel=0.015, bevel_segs=1)
        b.add_box((0.18, 0.18, 2.28), "wood_dark", pos=(sx, 0, 1.24), bevel=0.020, segments=1)
        # Brass post collar straps
        for cz in (0.98, 2.24):
            b.add_box((0.20, 0.20, 0.06), "gold_base", pos=(sx, 0, cz), bevel=0.008, segments=1, mat_idx=MAT_METAL)

    # Wooden backing frame (3.24m x 1.22m centered at Z=1.68; front face at Y=+0.055 so Label3D sits clear!)
    b.add_box((3.26, 0.09, 1.24), "wood_base", pos=(0, 0, 1.68), bevel=0.018, segments=1)
    b.add_box((3.04, 0.11, 1.06), "mint_dark", pos=(0, 0.005, 1.68), bevel=0.010, segments=1)

    # Pitched timber gable roof cap over sign (Z=2.34..2.62, proper / \ peak!)
    b.add_box((1.84, 0.36, 0.09), "terracotta_base", pos=(-0.84, 0, 2.46), rot=(0, -0.18, 0), bevel=0.015, segments=1)
    b.add_box((1.84, 0.36, 0.09), "terracotta_base", pos=(0.84, 0, 2.46), rot=(0, 0.18, 0), bevel=0.015, segments=1)
    # Horizontal top timber beam & ridge crest
    b.add_box((3.34, 0.16, 0.10), "wood_dark", pos=(0, 0, 2.34), bevel=0.014, segments=1)
    b.add_box((0.28, 0.40, 0.13), "gold_base", pos=(0, 0, 2.61), bevel=0.015, segments=1, mat_idx=MAT_METAL)
    # Diagonal wooden corner knee braces between posts and backing frame
    for sx, ang in ((-1.18, -0.78), (1.18, 0.78)):
        b.add_box((0.08, 0.10, 0.44), "wood_dark", pos=(sx, 0, 0.94), rot=(0, ang, 0), bevel=0.010, segments=1)

    # Side lantern hook bracket on +X post with cute mini amber charm
    b.add_box((0.28, 0.05, 0.05), "cold_tile_dark", pos=(1.64, 0, 2.18), bevel=0.008, segments=1, mat_idx=MAT_METAL)
    b.add_sphere(0.08, "amber_light", pos=(1.74, 0, 2.04), u_segs=10, v_segs=8, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("prop_wood_signpost.glb", mats)


def build_cardboard_box(mats):
    """0.65m chunky taped supermarket cardboard box for TestLightBox."""
    b = ToyBuilder("prop_cardboard_box")

    # Main 0.65m chamfered cardboard body (Z=0..0.61)
    b.add_box((0.63, 0.63, 0.60), "wood_light", pos=(0, 0, 0.30), bevel=0.022, segments=2)
    # Subtle corrugated cardboard reinforcement band along bottom edge
    b.add_box((0.642, 0.642, 0.08), "wood_base", pos=(0, 0, 0.045), bevel=0.010, segments=1)

    # Recessed side hand-hold grip cutouts (-X and +X)
    for sx in (-0.315, 0.315):
        b.add_box((0.02, 0.18, 0.055), "wood_dark", pos=(sx, 0, 0.40), bevel=0.008, segments=1)

    # Folded top cardboard flaps (slightly puffed & askew for toy charm)
    b.add_box((0.635, 0.295, 0.036), "cream_dark", pos=(0, -0.162, 0.618), rot=(-0.05, 0, 0), bevel=0.009, segments=1)
    b.add_box((0.635, 0.295, 0.036), "cream_dark", pos=(0, 0.162, 0.622), rot=(0.06, 0, 0), bevel=0.009, segments=1)

    # Yellow packing tape strip across top seam & folding down +Y and -Y sides
    b.add_box((0.12, 0.65, 0.020), "yellow_light", pos=(0, 0, 0.638), bevel=0.004, segments=1)
    for sy in (-0.318, 0.318):
        b.add_box((0.12, 0.018, 0.18), "yellow_light", pos=(0, sy, 0.54), bevel=0.004, segments=1)
    # Cross tape strip on top
    b.add_box((0.56, 0.08, 0.014), "yellow_base", pos=(0, 0.02, 0.640), bevel=0.003, segments=1)

    # Promo-red FRAGILE "THIS SIDE UP" twin arrow sticker on +Y front face
    b.add_box((0.22, 0.016, 0.16), "cream_light", pos=(-0.13, 0.316, 0.34), bevel=0.004, segments=1)
    b.add_box((0.18, 0.020, 0.12), "promo_red_base", pos=(-0.13, 0.318, 0.34), bevel=0.003, segments=1)
    for ax in (-0.17, -0.09):
        b.add_box((0.028, 0.024, 0.065), "cream_light", pos=(ax, 0.320, 0.34), bevel=0.002, segments=1)

    # Packing slip pouch & barcode shipping label patch on +X and +Y
    b.add_box((0.16, 0.014, 0.11), "mint_light", pos=(0.15, 0.316, 0.24), rot=(0, 0.05, 0), bevel=0.003, segments=1)
    b.add_box((0.016, 0.24, 0.16), "cream_light", pos=(0.316, 0.08, 0.24), rot=(0.06, 0, 0), bevel=0.003, segments=1)
    for bz in (0.19, 0.23, 0.27):
        b.add_box((0.020, 0.17, 0.016), "cold_tile_dark", pos=(0.318, 0.08, bz), rot=(0.06, 0, 0), bevel=0.002, segments=1)

    return b.build_and_export("prop_cardboard_box.glb", mats)
