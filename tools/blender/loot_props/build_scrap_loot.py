"""Builders for the 4 Common Supermarket Scrap Items (GDD §3.5)."""

import math
from common import (
    MAT_EMISSIVE,
    MAT_GLASS,
    MAT_MATTE,
    MAT_METAL,
    ToyBuilder,
)


def build_scrap_toilet_paper(mats):
    """Fardo de papel higiênico ('Pergaminho Macio Imperial') — 2x2x2 plump rolls in promo wrap."""
    b = ToyBuilder("loot_scrap_toilet_paper")

    # 8 plump rolls (2 columns X, 2 rows Y, 2 layers Z)
    roll_r = 0.088
    roll_h = 0.145
    for layer in range(2):
        rz = 0.075 + layer * 0.150
        for ix, rx in enumerate((-0.095, 0.095)):
            for iy, ry in enumerate((-0.092, 0.092)):
                # Outer plump cream roll
                b.add_cylinder(roll_r, roll_h, "cream_light", pos=(rx, ry, rz), segs=16, bevel=0.016)
                # Cardboard core tube slightly proud on top layer
                b.add_cylinder(0.028, roll_h + 0.008, "wood_base", pos=(rx, ry, rz), segs=12, bevel=0.004)
                # Dark hollow inside core
                b.add_cylinder(0.020, roll_h + 0.012, "wood_dark", pos=(rx, ry, rz), segs=10, bevel=0.0)

    # Stylized shrink-wrap promo belly band around middle
    b.add_box((0.40, 0.39, 0.13), "mint_light", pos=(0, 0, 0.15), bevel=0.025, mat_idx=MAT_GLASS)
    # Promo red imperial seal badge on +Y front
    b.add_cylinder(0.068, 0.022, "promo_red_base", pos=(0, 0.195, 0.155), rot=(math.pi / 2, 0, 0), segs=16, bevel=0.006)
    b.add_cylinder(0.042, 0.026, "gold_light", pos=(0, 0.198, 0.155), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.004, mat_idx=MAT_METAL)

    # Chunky plastic top carry strap loop
    strap_pts = [
        (-0.14, 0.0, 0.295),
        (-0.11, 0.0, 0.375),
        (0.0, 0.0, 0.405),
        (0.11, 0.0, 0.375),
        (0.14, 0.0, 0.295),
    ]
    b.add_tube_path(strap_pts, 0.015, "promo_red_base", segs=8)

    return b.build_and_export("loot_scrap_toilet_paper.glb", mats)


def build_scrap_barcode_scanner(mats):
    """Leitor de código de barras ('Varinha de Contabilidade Rubra') — chunky scanner in cradle."""
    b = ToyBuilder("loot_scrap_barcode_scanner")

    # Weighted desk cradle base at Z=0
    b.add_box((0.22, 0.28, 0.04), "cold_tile_dark", pos=(0, 0.0, 0.02), bevel=0.012)
    b.add_box((0.14, 0.16, 0.07), "cold_tile_base", pos=(0, -0.04, 0.065), bevel=0.014, taper_top=(0.82, 0.82))

    # Ergonomic chunky pistol grip leaning forward (+Y)
    b.add_box((0.068, 0.085, 0.22), "cold_tile_dark", pos=(0, -0.01, 0.18), rot=(-0.28, 0, 0), bevel=0.018)
    # Yellow rubberized grip bumper
    b.add_box((0.074, 0.055, 0.13), "yellow_base", pos=(0, -0.032, 0.17), rot=(-0.28, 0, 0), bevel=0.012)
    # Prominent promo-red trigger on +Y side of grip
    b.add_box((0.038, 0.055, 0.065), "promo_red_base", pos=(0, 0.048, 0.235), rot=(-0.15, 0, 0), bevel=0.010)

    # Chunky beveled hammerhead scanner cowl aiming +Y
    b.add_box((0.13, 0.24, 0.115), "mint_base", pos=(0, 0.075, 0.305), rot=(0.12, 0, 0), bevel=0.026, segments=3)
    # Protective rubber snout bumper at +Y tip
    b.add_box((0.145, 0.055, 0.125), "promo_red_base", pos=(0, 0.185, 0.292), rot=(0.12, 0, 0), bevel=0.018)
    # Glowing coral/red laser aperture window facing +Y
    b.add_box((0.105, 0.022, 0.068), "coral_light", pos=(0, 0.212, 0.288), rot=(0.12, 0, 0), bevel=0.006, mat_idx=MAT_EMISSIVE)

    # Small glowing status dot on top of scanner head
    b.add_cylinder(0.016, 0.016, "acid_green_light", pos=(0, 0.04, 0.365), rot=(0.12, 0, 0), segs=10, bevel=0.004, mat_idx=MAT_EMISSIVE)

    # Coiled cord tail emerging from cradle rear (-Y)
    cord_pts = [
        (0.0, -0.10, 0.05),
        (-0.04, -0.17, 0.04),
        (0.03, -0.21, 0.025),
        (0.08, -0.17, 0.02),
    ]
    b.add_tube_path(cord_pts, 0.014, "cold_tile_dark", segs=8)

    return b.build_and_export("loot_scrap_barcode_scanner.glb", mats)


def build_scrap_cans_crate(mats):
    """Engradado de latas vencidas — slatted wooden crate with colorful cans & expired acid ooze."""
    b = ToyBuilder("loot_scrap_cans_crate")

    # Crate floor plank
    b.add_box((0.48, 0.34, 0.03), "wood_dark", pos=(0, 0, 0.015), bevel=0.008, segments=1)
    # 4 sturdy corner posts
    for cx in (-0.22, 0.22):
        for cy in (-0.15, 0.15):
            b.add_box((0.045, 0.045, 0.23), "wood_dark", pos=(cx, cy, 0.125), bevel=0.008, segments=1)

    # Slatted side rails (2 tiers)
    for sz in (0.075, 0.185):
        for sy in (-0.165, 0.165):
            b.add_box((0.48, 0.022, 0.068), "wood_base", pos=(0, sy, sz), bevel=0.006, segments=1)
        for sx in (-0.235, 0.235):
            b.add_box((0.022, 0.34, 0.068), "wood_base", pos=(sx, 0, sz), bevel=0.006, segments=1)

    # 6 chunky tin cans packed inside (3x2 grid)
    can_specs = [
        (-0.135, -0.072, 0.125, (0.0, 0.0, 0.0), "promo_red_base"),
        (0.0,    -0.072, 0.125, (0.0, 0.0, 0.0), "yellow_base"),
        (0.135,  -0.072, 0.125, (0.06, -0.08, 0.0), "mint_base"),
        (-0.135,  0.072, 0.125, (0.0, 0.0, 0.0), "yellow_base"),
        (0.0,     0.072, 0.150, (0.28, 0.15, 0.0), "coral_base"),  # tilted bulging can
        (0.135,   0.072, 0.125, (0.0, 0.0, 0.0), "promo_red_base"),
    ]
    for cx, cy, cz, crot, col in can_specs:
        # Can body
        b.add_cylinder(0.056, 0.17, col, pos=(cx, cy, cz), rot=crot, segs=12, bevel=0.006, bevel_segs=1)
        # Cream paper band stripe
        b.add_cylinder(0.058, 0.075, "cream_light", pos=(cx, cy, cz), rot=crot, segs=12, bevel=0.003, bevel_segs=1)
        # Metallic top lid
        b.add_cylinder(0.055, 0.016, "cold_tile_light", pos=(cx, cy, cz + 0.082), rot=crot, segs=12, bevel=0.003, bevel_segs=1, mat_idx=MAT_METAL)

    # Acid green expired ooze spilling over the tilted middle-front can!
    b.add_sphere(0.042, "acid_green_light", pos=(0.0, 0.072, 0.24), scale=(1.1, 1.0, 0.55), u_segs=12, v_segs=8, mat_idx=MAT_EMISSIVE)
    b.add_sphere(0.024, "acid_green_light", pos=(0.03, 0.12, 0.21), scale=(0.8, 0.8, 1.1), u_segs=10, v_segs=6, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("loot_scrap_cans_crate.glb", mats)


def build_scrap_battery_pack(mats):
    """Bateria industrial — heavy chamfered cell casing, terminals, clamps & glowing charge bar."""
    b = ToyBuilder("loot_scrap_battery_pack")

    # Main heavy industrial casing
    b.add_box((0.40, 0.28, 0.24), "cold_tile_dark", pos=(0, 0, 0.12), bevel=0.020)
    # Caution yellow top lid cap
    b.add_box((0.42, 0.30, 0.055), "yellow_base", pos=(0, 0, 0.255), bevel=0.014)
    # Corner rubber shock bumpers
    for bx in (-0.195, 0.195):
        for by in (-0.135, 0.135):
            b.add_box((0.045, 0.045, 0.24), "cold_tile_base", pos=(bx, by, 0.12), bevel=0.008)

    # Molded metal top carry handle bar
    handle_pts = [
        (-0.11, 0.0, 0.28),
        (-0.11, 0.0, 0.355),
        (0.11, 0.0, 0.355),
        (0.11, 0.0, 0.28),
    ]
    b.add_tube_path(handle_pts, 0.016, "cold_tile_light", segs=8, mat_idx=MAT_METAL)

    # Positive (+, promo red) and Negative (-, player blue) terminal posts
    b.add_cylinder(0.030, 0.055, "promo_red_base", pos=(-0.13, 0.08, 0.30), segs=12, bevel=0.006)
    b.add_cylinder(0.018, 0.035, "gold_light", pos=(-0.13, 0.08, 0.335), segs=10, bevel=0.004, mat_idx=MAT_METAL)

    b.add_cylinder(0.030, 0.055, "p_blue_base", pos=(0.13, 0.08, 0.30), segs=12, bevel=0.006)
    b.add_cylinder(0.018, 0.035, "cold_tile_light", pos=(0.13, 0.08, 0.335), segs=10, bevel=0.004, mat_idx=MAT_METAL)

    # Front (+Y) stylized charge level gauge (3 glowing acid-green cells + 1 amber)
    b.add_box((0.24, 0.025, 0.085), "cold_tile_base", pos=(0, 0.142, 0.14), bevel=0.006)
    for idx, cx in enumerate((-0.075, -0.025, 0.025, 0.075)):
        cell_col = "amber_light" if idx == 3 else "acid_green_light"
        b.add_box((0.034, 0.018, 0.052), cell_col, pos=(cx, 0.152, 0.14), bevel=0.004, mat_idx=MAT_EMISSIVE)

    # Side cooling ribs
    for rz in (0.08, 0.13, 0.18):
        for sx in (-0.205, 0.205):
            b.add_box((0.018, 0.18, 0.022), "yellow_dark", pos=(sx, 0, rz), bevel=0.004)

    return b.build_and_export("loot_scrap_battery_pack.glb", mats)
