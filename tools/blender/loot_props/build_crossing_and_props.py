"""Builders for the 3 Aerial Crossing Props (GDD §4.3) and 2 Diegetic Lore Props."""

import math
from common import (
    MAT_EMISSIVE,
    MAT_GLASS,
    MAT_MATTE,
    MAT_METAL,
    ToyBuilder,
    export_objects_glb,
)


def build_crossing_wind_ring(mats):
    """Anel de corrente ascendente (~6m diameter, centered on ring axis +Y) with dual-side chevrons & vane scoops."""
    b = ToyBuilder("crossing_wind_ring")

    # Main chunky torus hoop in X-Z plane (rotated 90 deg around X -> axis along +Y)
    b.add_torus(2.85, 0.21, "amber_base", pos=(0, 0, 0), rot=(math.pi / 2, 0, 0), major_segs=32, minor_segs=10)

    # Inner glowing wind-stream trim ring + outer brass guide ring
    b.add_torus(2.63, 0.062, "amber_light", pos=(0, 0, 0), rot=(math.pi / 2, 0, 0), major_segs=32, minor_segs=8, mat_idx=MAT_EMISSIVE)
    b.add_torus(3.06, 0.036, "gold_light", pos=(0, 0, 0), rot=(math.pi / 2, 0, 0), major_segs=32, minor_segs=6, mat_idx=MAT_METAL)

    # 4 stylized arcane wind-vane pods at N/S/E/W around the ring
    for angle in (0.0, math.pi / 2, math.pi, 3.0 * math.pi / 2):
        rx = math.cos(angle) * 2.85
        rz = math.sin(angle) * 2.85
        # Clamp housing collar around torus
        b.add_cylinder(0.29, 0.48, "indigo_base", pos=(rx, 0, rz), rot=(0, -angle, math.pi / 2), segs=12, bevel=0.02, bevel_segs=1)
        # Twin brass mounting bands
        for by in (-0.16, 0.16):
            bx = math.cos(angle) * 2.85 + math.sin(angle) * by
            bz = math.sin(angle) * 2.85 - math.cos(angle) * by
            b.add_torus(0.27, 0.035, "gold_light", pos=(bx, 0, bz), rot=(0, -angle, math.pi / 2), major_segs=12, minor_segs=6, mat_idx=MAT_METAL)
        # Aerodynamic outer wind-scoop fin + side winglets
        fx = math.cos(angle) * 3.18
        fz = math.sin(angle) * 3.18
        b.add_box((0.36, 0.56, 0.14), "mint_base", pos=(fx, 0, fz), rot=(0, -angle, 0), bevel=0.022, segments=1, taper_top=(0.68, 0.65))
        # Inner turbine scoop vane
        vx = math.cos(angle) * 2.52
        vz = math.sin(angle) * 2.52
        b.add_box((0.18, 0.34, 0.08), "mint_light", pos=(vx, 0, vz), rot=(0.25, -angle, 0), bevel=0.015, segments=1)
        # Glowing directional chevron crystals on BOTH +Y and -Y sides (readable both outbound & homeward!)
        cx = math.cos(angle) * 2.76
        cz = math.sin(angle) * 2.76
        for sy in (-0.23, 0.23):
            b.add_box((0.18, 0.14, 0.18), "gold_light", pos=(cx, sy, cz), rot=(0.45 * (1 if sy > 0 else -1), -angle, 0), bevel=0.012, segments=1, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("crossing_wind_ring.glb", mats, center_z=True)


def build_crossing_balloon_chest(mats):
    """Baú com argola de gancho + balão listrado gordinho (pivot base Z=0, facing +Y).

    Two objects, because the balloon stays behind when the winch takes the chest.
    """
    b = ToyBuilder("Chest")

    # Wooden supply chest at base (Z=0..0.58)
    b.add_box((0.72, 0.50, 0.36), "wood_base", pos=(0, 0, 0.18), bevel=0.022)
    # Slightly overhanging domed lid
    b.add_box((0.76, 0.54, 0.16), "wood_light", pos=(0, 0, 0.44), bevel=0.045, segments=3, taper_top=(0.88, 0.86))

    # Brass reinforcement straps around chest
    for sx in (-0.25, 0.25):
        b.add_box((0.06, 0.53, 0.38), "gold_base", pos=(sx, 0, 0.19), bevel=0.008, mat_idx=MAT_METAL)
        b.add_box((0.065, 0.56, 0.18), "gold_base", pos=(sx, 0, 0.44), bevel=0.012, mat_idx=MAT_METAL, taper_top=(0.88, 0.86))

    # Front (+Y) brass lock plate + keyhole accent
    b.add_box((0.14, 0.04, 0.16), "gold_light", pos=(0, 0.265, 0.34), bevel=0.008, mat_idx=MAT_METAL)
    b.add_cylinder(0.024, 0.02, "cold_tile_dark", pos=(0, 0.285, 0.34), rot=(math.pi / 2, 0, 0), segs=10, bevel=0.003)

    # Prominent brass winch-hook ring (argola de gancho) on top & front-top bracket
    b.add_box((0.14, 0.14, 0.055), "gold_base", pos=(0, 0, 0.535), bevel=0.008, mat_idx=MAT_METAL)
    b.add_torus(0.115, 0.028, "gold_light", pos=(0, 0.0, 0.63), rot=(0, 0, 0), major_segs=16, minor_segs=8, mat_idx=MAT_METAL)
    b.add_torus(0.088, 0.024, "gold_light", pos=(0, 0.305, 0.44), rot=(0, math.pi / 2, 0), major_segs=16, minor_segs=8, mat_idx=MAT_METAL)

    balloon = ToyBuilder("Balloon")
    # 4 taut suspension ropes rising from chest corners to harness collar
    for cx in (-0.30, 0.30):
        for cy in (-0.21, 0.21):
            rope_pts = [
                (cx, cy, 0.48),
                (cx * 0.55, cy * 0.55, 0.88),
                (cx * 0.25, cy * 0.25, 1.22),
            ]
            balloon.add_tube_path(rope_pts, 0.015, "cream_dark", segs=6)

    # Harness gathering ring below balloon neck
    balloon.add_torus(0.11, 0.022, "wood_dark", pos=(0, 0, 1.24), major_segs=14, minor_segs=6)

    # Big plump striped hot-air balloon (Z=1.22..2.54)
    balloon_profile = [
        (0.09, 1.22),
        (0.14, 1.28),
        (0.11, 1.34),
        (0.24, 1.46),
        (0.44, 1.66),
        (0.56, 1.88),
        (0.58, 2.08),
        (0.50, 2.28),
        (0.32, 2.44),
        (0.12, 2.52),
        (0.01, 2.54),
    ]
    balloon.add_striped_lathe(
        balloon_profile,
        ["promo_red_base", "cream_light"],
        segs=16,
        mat_idx=MAT_MATTE,
    )
    balloon.add_torus(0.58, 0.032, "yellow_base", pos=(0, 0, 2.00), major_segs=20, minor_segs=8)
    balloon.add_cylinder(0.11, 0.05, "gold_light", pos=(0, 0, 2.54), segs=12, bevel=0.012, mat_idx=MAT_METAL)

    return export_objects_glb(
        "crossing_balloon_chest.glb", [b.to_object(mats), balloon.to_object(mats)])


def build_crossing_floating_debris(mats):
    """Destroço flutuante giratório: rocha multi-camada + raízes/ferragens + letreiro de mercado quebrado."""
    b = ToyBuilder("crossing_floating_debris")

    # Multi-tiered sculpted floating rock island chunk (tapered underside + strata shelves)
    b.add_box((1.42, 1.22, 0.72), "cold_tile_dark", pos=(0.0, 0.0, 0.56), rot=(0.06, -0.08, 0.22), bevel=0.14, segments=2, taper_top=(0.86, 0.88))
    b.add_box((1.05, 0.90, 0.42), "cold_tile_dark", pos=(0.04, -0.04, 0.21), rot=(0.12, 0.08, -0.15), bevel=0.10, segments=2, taper_top=(1.22, 1.22))
    b.add_box((0.92, 0.80, 0.54), "cold_tile_base", pos=(-0.40, 0.18, 0.76), rot=(-0.18, 0.14, -0.35), bevel=0.10, segments=2, taper_top=(0.74, 0.78))
    b.add_box((0.72, 0.64, 0.46), "cold_tile_base", pos=(0.45, -0.22, 0.52), rot=(0.16, 0.22, 0.55), bevel=0.09, segments=2, taper_top=(0.78, 0.78))
    # Cracked concrete asphalt slab wedged on top of rock
    b.add_box((1.12, 0.94, 0.14), "cold_tile_light", pos=(0.06, 0.05, 0.95), rot=(0.08, -0.12, 0.18), bevel=0.03, segments=1)
    # Stylized moss/turf patches & tuft pebbles
    b.add_box((0.54, 0.46, 0.10), "mint_dark", pos=(-0.36, 0.22, 1.04), rot=(-0.14, 0.12, -0.25), bevel=0.035, segments=1)
    b.add_box((0.36, 0.30, 0.09), "mint_base", pos=(0.38, -0.16, 0.82), rot=(0.12, 0.20, 0.4), bevel=0.03, segments=1)

    # Dangling bent rebar / pipe stubs jutting from underside/sides
    for rx, ry, rz, rrot in (
        (-0.22, -0.32, 0.14, (0.4, 0.2, 0)),
        (0.28, 0.24, 0.16, (-0.3, -0.4, 0)),
        (-0.56, -0.10, 0.55, (0.2, -1.1, 0)),
    ):
        b.add_cylinder(0.024, 0.42, "terracotta_dark", pos=(rx, ry, rz), rot=rrot, segs=8, bevel=0.005, mat_idx=MAT_METAL)

    # Crushed wooden shipping crate corner half-buried in rock
    b.add_box((0.44, 0.42, 0.36), "wood_base", pos=(-0.38, -0.26, 0.92), rot=(0.32, -0.28, 0.45), bevel=0.02, segments=1)
    b.add_box((0.46, 0.44, 0.06), "wood_dark", pos=(-0.34, -0.22, 1.06), rot=(0.32, -0.28, 0.45), bevel=0.012, segments=1)

    # Snapped crooked steel sign truss posts
    b.add_cylinder(0.060, 1.32, "cold_tile_light", pos=(0.16, 0.06, 1.25), rot=(-0.22, 0.28, 0.1), segs=10, bevel=0.01, mat_idx=MAT_METAL)
    b.add_cylinder(0.040, 0.88, "cold_tile_light", pos=(-0.06, 0.14, 1.12), rot=(0.18, -0.34, 0.0), segs=8, bevel=0.008, mat_idx=MAT_METAL)
    # Gusset collar plate where sign mounts
    b.add_box((0.28, 0.16, 0.12), "cold_tile_dark", pos=(0.24, 0.12, 1.36), rot=(-0.18, 0.30, -0.14), bevel=0.015, mat_idx=MAT_METAL)

    # Snapped retro supermarket promo marquee billboard (faceted border + recessed face + neon tubes)
    sign_pos = (0.32, 0.18, 1.62)
    sign_rot = (-0.18, 0.30, -0.14)
    b.add_box((1.12, 0.13, 0.62), "yellow_base", pos=sign_pos, rot=sign_rot, bevel=0.028)
    b.add_box((0.98, 0.15, 0.48), "promo_red_base", pos=sign_pos, rot=sign_rot, bevel=0.018)
    # Retro arched top header crest on sign
    b.add_box((0.68, 0.14, 0.18), "mint_base", pos=(0.26, 0.21, 1.94), rot=sign_rot, bevel=0.022)
    # Broken jagged shard hanging off right corner
    b.add_box((0.34, 0.13, 0.26), "yellow_dark", pos=(0.80, 0.06, 1.40), rot=(-0.38, 0.56, -0.28), bevel=0.018)

    # Glowing cracked neon arrow & promo star on sign face (+Y)
    b.add_box((0.50, 0.04, 0.12), "amber_light", pos=(0.28, 0.26, 1.62), rot=sign_rot, bevel=0.010, mat_idx=MAT_EMISSIVE)
    b.add_box((0.16, 0.04, 0.24), "coral_light", pos=(0.56, 0.25, 1.58), rot=(-0.18, 0.30, 0.64), bevel=0.010, mat_idx=MAT_EMISSIVE)
    # Small glowing bulbs along sign top rim
    for bx in (-0.28, 0.0, 0.28):
        b.add_sphere(0.038, "amber_light", pos=(0.30 + bx * 0.9, 0.25, 1.88 - bx * 0.18), u_segs=8, v_segs=6, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("crossing_floating_debris.glb", mats)


def build_radio_fenda(mats):
    """Alto-falante Rádio Fenda FM — retro tabletop speaker + glowing FM dial + rift crystal."""
    b = ToyBuilder("prop_radio_fenda")

    # 4 brass feet at Z=0
    for fx in (-0.17, 0.17):
        for fy in (-0.11, 0.11):
            b.add_cylinder(0.024, 0.03, "gold_light", pos=(fx, fy, 0.015), segs=10, bevel=0.006, mat_idx=MAT_METAL)

    # Main rounded retro-mint cabinet
    b.add_box((0.42, 0.28, 0.36), "mint_base", pos=(0, 0, 0.205), bevel=0.036, segments=3)
    for sx in (-0.215, 0.215):
        b.add_box((0.032, 0.25, 0.31), "wood_base", pos=(sx, 0, 0.205), bevel=0.012)

    # Top carry handle arch
    handle_pts = [
        (-0.14, 0.0, 0.38),
        (-0.14, 0.0, 0.445),
        (0.14, 0.0, 0.445),
        (0.14, 0.0, 0.38),
    ]
    b.add_tube_path(handle_pts, 0.016, "gold_base", segs=8, mat_idx=MAT_METAL)

    # Big circular speaker grille facing +Y
    b.add_cylinder(0.115, 0.03, "gold_light", pos=(-0.055, 0.138, 0.185), rot=(math.pi / 2, 0, 0), segs=20, bevel=0.008, mat_idx=MAT_METAL)
    b.add_cylinder(0.098, 0.034, "cold_tile_dark", pos=(-0.055, 0.142, 0.185), rot=(math.pi / 2, 0, 0), segs=20, bevel=0.005)
    b.add_cylinder(0.058, 0.038, "cold_tile_base", pos=(-0.055, 0.145, 0.185), rot=(math.pi / 2, 0, 0), segs=16, bevel=0.006)
    b.add_sphere(0.030, "gold_base", pos=(-0.055, 0.155, 0.185), scale=(1, 0.6, 1), u_segs=12, v_segs=8, mat_idx=MAT_METAL)

    # Illuminated FM tuner dial window at top (+Y)
    b.add_box((0.26, 0.025, 0.068), "cold_tile_dark", pos=(0.0, 0.138, 0.325), bevel=0.006)
    b.add_box((0.23, 0.016, 0.044), "amber_light", pos=(0.0, 0.148, 0.325), bevel=0.004, mat_idx=MAT_EMISSIVE)
    b.add_box((0.012, 0.018, 0.048), "promo_red_base", pos=(0.035, 0.154, 0.325), bevel=0.002)

    # Two chunky rotary knobs on right side (+Y)
    for kz, col in ((0.225, "cream_light"), (0.140, "coral_base")):
        b.add_cylinder(0.028, 0.035, col, pos=(0.13, 0.150, kz), rot=(math.pi / 2, 0, 0), segs=14, bevel=0.006)

    # Telescoping chrome antenna angled up from -X rear
    b.add_cylinder(0.010, 0.28, "cold_tile_light", pos=(-0.15, -0.09, 0.49), rot=(0.15, -0.22, 0), segs=8, bevel=0.003, mat_idx=MAT_METAL)
    b.add_sphere(0.018, "promo_red_base", pos=(-0.18, -0.11, 0.625), u_segs=10, v_segs=8)

    # Arcane Rift ("Fenda") crystal cluster sprouting from top-right corner
    b.add_cylinder(0.026, 0.14, "indigo_light", pos=(0.16, -0.03, 0.41), rot=(0.2, 0.3, 0), segs=6, radius2=0.004, bevel=0.0, mat_idx=MAT_EMISSIVE)
    b.add_cylinder(0.018, 0.09, "indigo_light", pos=(0.19, 0.01, 0.39), rot=(-0.25, 0.45, 0), segs=6, radius2=0.003, bevel=0.0, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("prop_radio_fenda.glb", mats)


def build_shopping_cart(mats):
    """Carrinho de supermercado Stylized Toy — swivel caster forks, wire basket, child seat, bumper & lock box."""
    b = ToyBuilder("prop_shopping_cart")

    # 4 chunky swivel caster wheels resting at Z=0 with angled metal caster forks & hubcaps
    wheel_r = 0.065
    for wx in (-0.31, 0.31):
        for wy in (-0.44, 0.44):
            b.add_cylinder(wheel_r, 0.042, "cold_tile_dark", pos=(wx, wy, wheel_r), rot=(0, math.pi / 2, 0), segs=14, bevel=0.008, bevel_segs=1)
            b.add_cylinder(0.030, 0.048, "cold_tile_light", pos=(wx, wy, wheel_r), rot=(0, math.pi / 2, 0), segs=10, bevel=0.004, bevel_segs=1, mat_idx=MAT_METAL)
            # Angled U-fork arms & swivel plate
            b.add_box((0.062, 0.048, 0.08), "cold_tile_light", pos=(wx, wy - 0.01, 0.115), rot=(0.22, 0, 0), bevel=0.006, segments=1, mat_idx=MAT_METAL)
            b.add_cylinder(0.038, 0.022, "cold_tile_base", pos=(wx, wy, 0.16), segs=10, bevel=0.004, bevel_segs=1, mat_idx=MAT_METAL)

    # Lower tubular U-frame chassis (Z=0.18) + bottom tray bars
    chassis_pts = [
        (-0.32, -0.46, 0.18),
        (-0.32, 0.48, 0.18),
        (0.32, 0.48, 0.18),
        (0.32, -0.46, 0.18),
    ]
    b.add_tube_path(chassis_pts, 0.022, "cold_tile_light", segs=8, mat_idx=MAT_METAL)
    for cy in (-0.32, -0.10, 0.12, 0.34):
        b.add_tube_path([(-0.32, cy, 0.18), (0.32, cy, 0.18)], 0.015, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    # Front lower bumper cap
    b.add_box((0.68, 0.06, 0.05), "promo_red_base", pos=(0, 0.49, 0.18), bevel=0.012, segments=1)

    # Rear angled uprights rising from chassis to basket & push handle
    for sx in (-0.32, 0.32):
        upright_pts = [
            (sx, -0.44, 0.18),
            (sx * 1.05, -0.50, 0.52),
            (sx * 1.15, -0.60, 1.00),
        ]
        b.add_tube_path(upright_pts, 0.022, "cold_tile_light", segs=8, mat_idx=MAT_METAL)
    for sx in (-0.28, 0.28):
        b.add_tube_path([(sx, 0.28, 0.18), (sx, 0.36, 0.52)], 0.020, "cold_tile_light", segs=8, mat_idx=MAT_METAL)

    # Tapered chunky basket horizontal hoops (3 tiers, nose at +Y)
    tiers = [
        (0.33, 0.46, 0.52),
        (0.36, 0.51, 0.72),
        (0.40, 0.57, 0.92),
    ]
    for hw, hl, hz in tiers:
        y_back = -0.48 - (hz - 0.52) * 0.18
        y_front = y_back + hl * 2.0
        hoop = [
            (-hw, y_back, hz),
            (-hw * 0.92, y_front, hz),
            (hw * 0.92, y_front, hz),
            (hw, y_back, hz),
            (-hw, y_back, hz),
        ]
        b.add_tube_path(hoop, 0.018 if hz < 0.9 else 0.024, "cold_tile_light", segs=8, mat_idx=MAT_METAL)

    # Vertical side & front ribs on basket
    for frac in (-0.75, -0.25, 0.25, 0.75):
        y0 = 0.0 + frac * 0.44
        y1 = -0.02 + frac * 0.52
        for side in (-1, 1):
            b.add_tube_path(
                [(side * 0.33, y0, 0.52), (side * 0.40, y1, 0.92)],
                0.012,
                "cold_tile_light",
                segs=6,
                mat_idx=MAT_METAL,
            )
    for gx in (-0.24, -0.12, 0.0, 0.12, 0.24):
        b.add_tube_path([(gx, -0.46, 0.52), (gx * 0.9, 0.42, 0.52)], 0.011, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    for gy in (-0.30, -0.06, 0.18):
        b.add_tube_path([(-0.32, gy, 0.52), (0.32, gy, 0.52)], 0.011, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    for fx in (-0.22, 0.0, 0.22):
        b.add_tube_path([(fx, 0.44, 0.52), (fx, 0.58, 0.92)], 0.012, "cold_tile_light", segs=6, mat_idx=MAT_METAL)

    # Front (+Y) nose bumper guards & yellow A.R.C.A. cart badge plate
    for bx in (-0.37, 0.37):
        b.add_box((0.065, 0.075, 0.075), "promo_red_base", pos=(bx, 0.57, 0.92), bevel=0.015, segments=1)
    b.add_box((0.28, 0.03, 0.11), "yellow_base", pos=(0, 0.56, 0.80), rot=(-0.18, 0, 0), bevel=0.008, segments=1)

    # Fold-down child seat flap + back rest + coin-lock box on handle
    b.add_box((0.62, 0.22, 0.035), "mint_base", pos=(0, -0.34, 0.72), rot=(0.12, 0, 0), bevel=0.010, segments=1)
    b.add_box((0.64, 0.04, 0.22), "yellow_base", pos=(0, -0.24, 0.81), rot=(-0.18, 0, 0), bevel=0.010, segments=1)
    # Handle end-caps, red push grip & coin-chain lock box
    b.add_cylinder(0.032, 0.74, "promo_red_base", pos=(0, -0.60, 1.00), rot=(0, math.pi / 2, 0), segs=12, bevel=0.012, bevel_segs=1)
    for hx in (-0.38, 0.38):
        b.add_cylinder(0.038, 0.045, "cold_tile_dark", pos=(hx, -0.60, 1.00), rot=(0, math.pi / 2, 0), segs=12, bevel=0.008, bevel_segs=1)
    b.add_box((0.085, 0.075, 0.065), "yellow_base", pos=(0.24, -0.58, 1.02), bevel=0.010, segments=1)

    return b.build_and_export("prop_shopping_cart.glb", mats)
