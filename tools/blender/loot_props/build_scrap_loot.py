"""Builders for the Common Supermarket Scrap Items (GDD §3.5) and three props of the market."""

import math
from common import (
    MAT_EMISSIVE,
    MAT_GLASS,
    MAT_MATTE,
    MAT_METAL,
    ToyBuilder,
)
from wear import LootModel, add_crack, add_spill, add_spring, add_tape, at

QUARTER = math.pi / 2


def build_scrap_expired_can(mats):
    """Lata vencida: a fat tin whose lid swells over the years, in a promo red label."""
    item = LootModel("loot_scrap_expired_can")
    b = item.body
    b.add_cylinder(0.190, 0.05, "cold_tile_light", pos=(0, 0, 0.025), segs=20, bevel=0.014, mat_idx=MAT_METAL)

    def tin(part, label, band, rings):
        """The side of the tin: a (radius, z) profile for the label, one for its band, and the ribs."""
        part.add_lathe(label, "promo_red_base", segs=20, cap_bottom=False, cap_top=False)
        part.add_lathe(band, "cream_light", segs=20, cap_bottom=False, cap_top=False)
        for z, radius in rings:
            part.add_torus(radius, 0.013, "cold_tile_light", pos=(0, 0, z), major_segs=20, minor_segs=6, mat_idx=MAT_METAL)

    def skull(part, x, y, z, rot):
        """The warning of the label: a round face with two dark eyes, over the band."""
        place = part._xform((x, y, z), rot)
        turn = (rot[0] + QUARTER, rot[1], rot[2])
        part.add_cylinder(0.060, 0.016, "yellow_base", pos=(x, y, z), rot=turn, segs=14, bevel=0.0)
        for ex in (-0.022, 0.022):
            part.add_cylinder(0.013, 0.008, "indigo_dark", pos=place @ at(ex, 0.010, 0.012), rot=turn, segs=8, bevel=0.0)
        part.add_box((0.050, 0.008, 0.010), "indigo_dark", pos=place @ at(0, 0.010, -0.020), rot=rot, bevel=0.0)

    def lid(part, pos, rot, swell):
        part.add_lathe([(0.188, 0.0), (0.192, 0.012), (0.176, 0.020), (0.150, 0.014), (0.110, 0.014 + swell * 0.6), (0.050, 0.014 + swell), (0.0005, 0.016 + swell)],
                       "cold_tile_light", pos=pos, rot=rot, segs=20, mat_idx=MAT_METAL, cap_top=False)
        place = part._xform(pos, rot)
        part.add_torus(0.034, 0.008, "gold_light", pos=place @ at(0.05, 0.06, 0.026 + swell), rot=(rot[0] + 0.35, rot[1], rot[2]), major_segs=12, minor_segs=5, mat_idx=MAT_METAL)

    straight = [(0.188, 0.04), (0.188, 0.42)]
    whole = item.whole
    tin(whole, straight, [(0.192, 0.16), (0.192, 0.31)], ((0.06, 0.188), (0.40, 0.188)))
    skull(whole, 0, 0.192, 0.235, (0, 0, 0))
    lid(whole, (0, 0, 0.415), (0, 0, 0), 0.05)

    worn = item.worn
    tin(worn, [(0.188, 0.04), (0.186, 0.14), (0.150, 0.23), (0.184, 0.33), (0.188, 0.42)], [(0.186, 0.17), (0.156, 0.23), (0.184, 0.31)], ((0.06, 0.188), (0.40, 0.188)))
    skull(worn, 0, 0.160, 0.235, (0, 0.5, 0))
    lid(worn, (0.0, -0.02, 0.43), (-0.20, 0.0, 0), 0.06)
    worn.add_cylinder(0.172, 0.02, "acid_green_base", pos=(0, 0, 0.412), segs=16, bevel=0.0)
    add_spill(worn, (0.05, 0.185, 0.40), (0.045, 0.022, 0.05), "acid_green_light")
    add_spill(worn, (0.06, 0.192, 0.33), (0.018, 0.014, 0.045), "acid_green_light")
    add_tape(worn, 0.19, (-0.09, 0.158, 0.30), (0, 0.9, 0.45))

    scrap = item.scrap
    tin(scrap, [(0.188, 0.04), (0.200, 0.09), (0.140, 0.15), (0.190, 0.22), (0.160, 0.27)], [(0.196, 0.105), (0.146, 0.15), (0.186, 0.205)], ((0.06, 0.188), (0.27, 0.168)))
    skull(scrap, 0.02, 0.172, 0.16, (0.3, -0.9, 0))
    scrap.add_cylinder(0.152, 0.02, "acid_green_base", pos=(0, 0, 0.262), segs=16, bevel=0.0)
    lid(scrap, (0.0, -0.185, 0.36), (1.25, 0.0, 0.15), 0.02)
    add_spill(scrap, (0.06, 0.160, 0.24), (0.055, 0.030, 0.06), "acid_green_light")
    add_spill(scrap, (0.07, 0.200, 0.12), (0.024, 0.016, 0.085), "acid_green_light")
    add_spill(scrap, (0.08, 0.230, 0.012), (0.120, 0.080, 0.012), "acid_green_light")
    return item.export(mats)


def build_scrap_broken_part(mats):
    """Peça quebrada: a fat cog of some machine of the market, flat on the floor."""
    item = LootModel("loot_scrap_broken_part")
    teeth = 8

    def cog(part, first, last, pos=(0, 0, 0), rot=(0, 0, 0), missing=()):
        """The teeth from first to last, and as much of the rim, the spokes and the hub."""
        place = part._xform(pos, rot)
        arc = 2.0 * math.pi * (last - first) / teeth
        start = 2.0 * math.pi * first / teeth
        turn = (rot[0], rot[1], rot[2] + start - math.pi / teeth)
        part.add_torus(0.190, 0.046, "gold_base", pos=place @ at(0, 0, 0.060), rot=turn, major_segs=(last - first) * 3, minor_segs=8, arc=arc, mat_idx=MAT_METAL)
        for idx in range(first, last):
            angle = 2.0 * math.pi * idx / teeth
            if idx not in missing:
                part.add_box((0.085, 0.095, 0.100), "gold_base", pos=place @ at(0.252 * math.cos(angle), 0.252 * math.sin(angle), 0.060), rot=(rot[0], rot[1], rot[2] + angle), bevel=0.012, segments=1, mat_idx=MAT_METAL)
            if idx % 2 == 0:
                part.add_box((0.140, 0.050, 0.055), "gold_dark", pos=place @ at(0.115 * math.cos(angle), 0.115 * math.sin(angle), 0.060), rot=(rot[0], rot[1], rot[2] + angle), bevel=0.0)

    def hub(part, pos=(0, 0, 0), rot=(0, 0, 0)):
        place = part._xform(pos, rot)
        part.add_cylinder(0.078, 0.122, "cold_tile_base", pos=place @ at(0, 0, 0.069), rot=rot, segs=14, bevel=0.010, bevel_segs=1, mat_idx=MAT_METAL)
        part.add_cylinder(0.036, 0.006, "indigo_dark", pos=place @ at(0, 0, 0.132), rot=rot, segs=6, bevel=0.0)

    b = item.body
    b.add_cylinder(0.050, 0.02, "cold_tile_dark", pos=(0, 0, 0.010), segs=12, bevel=0.0)

    cog(item.whole, 0, teeth)
    hub(item.whole)
    add_crack(item.whole, [(-0.14, 0.13, 0.106), (-0.12, 0.155, 0.106), (-0.155, 0.16, 0.102), (-0.15, 0.19, 0.085)], 0.010)

    cog(item.worn, 0, teeth, missing=(1, 2, 6))
    hub(item.worn, (0, 0, 0.012), (0.10, 0.06, 0))
    add_tape(item.worn, 0.14, (-0.135, 0.135, 0.108), (QUARTER, 0, 2.3), 0.06)
    add_crack(item.worn, [(0.07, 0.15, 0.106), (0.10, 0.175, 0.108), (0.08, 0.20, 0.102), (0.11, 0.215, 0.090)], 0.012)
    item.worn.add_box((0.085, 0.095, 0.100), "gold_dark", pos=(0.24, 0.26, 0.060), rot=(0.0, 0.2, 0.5), bevel=0.012, segments=1, mat_idx=MAT_METAL)

    cog(item.scrap, 0, 4, (0.05, 0.05, 0.014), (0.16, 0, 0.10), missing=(1,))
    cog(item.scrap, 4, 7, (-0.06, -0.05, 0.0), (0, 0, 0.25), missing=(5,))
    hub(item.scrap, (0.02, -0.06, 0.080), (1.35, 0.3, 0.4))
    add_spring(item.scrap, (-0.02, 0.02, 0.05), (-0.13, 0.08, 0.17), 0.028)
    add_spill(item.scrap, (-0.02, 0.05, 0.007), (0.17, 0.13, 0.007), "indigo_dark")
    return item.export(mats)


def build_scrap_bottle_crate(mats):
    """Engradado de garrafas: a red plastic crate of six returnable bottles, for two hands."""
    item = LootModel("loot_scrap_bottle_crate")
    b = item.body
    b.add_box((0.82, 0.56, 0.05), "promo_red_dark", pos=(0, 0, 0.025), bevel=0.012, segments=1)
    for cx in (-0.385, 0.385):
        for cy in (-0.255, 0.255):
            b.add_box((0.07, 0.07, 0.36), "promo_red_base", pos=(cx, cy, 0.20), bevel=0.014, segments=1)
    b.add_box((0.80, 0.035, 0.22), "promo_red_base", pos=(0, -0.262, 0.14), bevel=0.010, segments=1)
    b.add_box((0.80, 0.035, 0.13), "promo_red_base", pos=(0, 0.262, 0.095), bevel=0.010, segments=1)
    b.add_box((0.80, 0.040, 0.05), "promo_red_light", pos=(0, -0.262, 0.335), bevel=0.010, segments=1)
    for sx in (-0.392, 0.392):
        b.add_box((0.035, 0.52, 0.18), "promo_red_base", pos=(sx, 0, 0.12), bevel=0.010, segments=1)
        b.add_box((0.056, 0.26, 0.061), "coral_base", pos=(sx, 0, 0.335), bevel=0.010, segments=1)
        b.add_box((0.040, 0.52, 0.045), "promo_red_light", pos=(sx, 0, 0.335), bevel=0.0)
    b.add_box((0.72, 0.018, 0.14), "promo_red_dark", pos=(0, 0, 0.12), bevel=0.0)
    for sx in (-0.125, 0.125):
        b.add_box((0.018, 0.48, 0.14), "promo_red_dark", pos=(sx, 0, 0.12), bevel=0.0)

    def bottle(part, col, row, color, rot=(0, 0, 0), lift=0.0):
        pos = (-0.25 + col * 0.25, -0.125 + row * 0.25, 0.05 + lift)
        place = part._xform(pos, rot)
        part.add_lathe([(0.082, 0.0), (0.088, 0.02), (0.088, 0.25), (0.070, 0.31), (0.032, 0.39), (0.030, 0.49)], color, pos=pos, rot=rot, segs=12, mat_idx=MAT_METAL)
        part.add_cylinder(0.091, 0.10, "cream_light", pos=place @ at(0, 0, 0.18), rot=rot, segs=12, bevel=0.0, cap_ends=False)
        part.add_cylinder(0.042, 0.032, "yellow_base", pos=place @ at(0, 0, 0.495), rot=rot, segs=10, bevel=0.0)

    def broken(part, col, row, color):
        """The bottom of a bottle, with a jagged edge."""
        x, y = -0.25 + col * 0.25, -0.125 + row * 0.25
        part.add_lathe([(0.082, 0.05), (0.088, 0.07), (0.088, 0.24)], color, pos=(x, y, 0), segs=12, mat_idx=MAT_METAL, cap_top=False)
        for idx, high in enumerate((0.16, 0.07, 0.11, 0.05, 0.13)):
            angle = idx * 1.257
            part.add_cylinder(0.046, high, color, pos=(x + 0.072 * math.cos(angle), y + 0.072 * math.sin(angle), 0.24 + high / 2), rot=(0, 0, angle), segs=3, radius2=0.002, bevel=0.0, mat_idx=MAT_METAL)

    def rail(part, pos, rot, length=0.80):
        part.add_box((length, 0.040, 0.05), "promo_red_light", pos=pos, rot=rot, bevel=0.010, segments=1)

    tones = {(0, 0): "mint_dark", (1, 0): "amber_dark", (2, 0): "mint_dark", (0, 1): "amber_dark", (1, 1): "mint_dark", (2, 1): "amber_dark"}
    whole = item.whole
    rail(whole, (0, 0.262, 0.335), (0, 0, 0))
    for (col, row), color in tones.items():
        bottle(whole, col, row, color)

    worn = item.worn
    rail(worn, (0, 0.262, 0.325), (0, 0.06, 0))
    add_tape(worn, 0.10, (0.20, 0.284, 0.315), (0, QUARTER, 0), 0.07)
    for place in ((0, 0), (2, 0), (1, 1)):
        bottle(worn, *place, tones[place], (0.0, 0.0, 0.0))
    bottle(worn, 1, 0, tones[(1, 0)], (0.10, 0.16, 0), 0.02)
    broken(worn, 2, 1, tones[(2, 1)])

    scrap = item.scrap
    rail(scrap, (-0.20, 0.285, 0.265), (0.15, 0.45, 0), 0.46)
    rail(scrap, (0.28, 0.262, 0.33), (0, -0.05, 0), 0.24)
    for place in ((0, 0), (2, 0), (1, 1)):
        broken(scrap, *place, tones[place])
    scrap.add_cylinder(0.088, 0.10, "cream_light", pos=(0.25, 0.10, 0.27), rot=(1.2, 0, 0.7), segs=12, bevel=0.0)
    add_spill(scrap, (0.05, 0.27, 0.012), (0.30, 0.055, 0.012), "amber_light")
    return item.export(mats)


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
    item = LootModel("loot_scrap_battery_pack")
    b = item.body

    # Main heavy industrial casing with corner rubber shock bumpers
    b.add_box((0.40, 0.28, 0.24), "cold_tile_dark", pos=(0, 0, 0.12), bevel=0.020)
    for bx in (-0.195, 0.195):
        for by in (-0.135, 0.135):
            b.add_box((0.045, 0.045, 0.24), "cold_tile_base", pos=(bx, by, 0.12), bevel=0.008, segments=1)

    # Front (+Y) charge gauge and side cooling ribs
    b.add_box((0.24, 0.025, 0.085), "cold_tile_base", pos=(0, 0.142, 0.16), bevel=0.006, segments=1)
    for rz in (0.08, 0.13, 0.18):
        for sx in (-0.205, 0.205):
            b.add_box((0.018, 0.18, 0.022), "yellow_dark", pos=(sx, 0, rz), bevel=0.0)

    def gauge(part, tones):
        for idx, tone in enumerate(tones):
            part.add_box((0.036, 0.018, 0.054), tone, pos=(-0.075 + idx * 0.05, 0.152, 0.16), bevel=0.004, segments=1,
                         mat_idx=MAT_EMISSIVE if tone.endswith("light") else MAT_MATTE)

    def post(part, x, color, tip, y=0.06, rot=(0, 0, 0)):
        place = part._xform((x, y, 0.30), rot)
        part.add_cylinder(0.034, 0.055, color, pos=(x, y, 0.30), rot=rot, segs=12, bevel=0.006, bevel_segs=1)
        part.add_cylinder(0.020, 0.035, tip, pos=place @ at(0, 0, 0.040), rot=rot, segs=10, bevel=0.0, mat_idx=MAT_METAL)

    def cover(part, pos, rot):
        """The yellow lid and its handle."""
        place = part._xform(pos, rot)
        part.add_box((0.42, 0.30, 0.055), "yellow_base", pos=pos, rot=rot, bevel=0.014)
        part.add_tube_path([place @ at(*p) for p in ((-0.11, -0.03, 0.02), (-0.11, -0.03, 0.10), (0.11, -0.03, 0.10), (0.11, -0.03, 0.02))],
                           0.016, "cold_tile_light", segs=8, mat_idx=MAT_METAL)

    whole = item.whole
    cover(whole, (0, 0, 0.255), (0, 0, 0))
    post(whole, -0.13, "promo_red_base", "gold_light")
    post(whole, 0.13, "p_blue_base", "cold_tile_light")
    gauge(whole, ("acid_green_light",) * 3 + ("amber_light",))

    worn = item.worn
    cover(worn, (0, 0, 0.258), (0, 0.05, 0))
    post(worn, -0.13, "promo_red_base", "gold_light", rot=(0, -0.5, 0))
    post(worn, 0.13, "p_blue_base", "cold_tile_light")
    gauge(worn, ("amber_light",) + ("indigo_dark",) * 3)
    for pos, size in (((0.10, 0.09, 0.285), (0.045, 0.040, 0.022)), ((0.16, 0.085, 0.290), (0.035, 0.035, 0.026)), ((0.14, 0.152, 0.25), (0.030, 0.016, 0.045))):
        add_spill(worn, pos, size, "acid_green_light")
    add_tape(worn, 0.16, (-0.14, 0.159, 0.235), (0, 0.9, 0), 0.055)

    scrap = item.scrap
    cover(scrap, (-0.02, -0.07, 0.345), (0.55, -0.20, 0.05))
    scrap.add_box((0.36, 0.24, 0.02), "indigo_dark", pos=(0, 0, 0.245), bevel=0.0)
    for cx in (-0.10, 0.0, 0.10):
        scrap.add_box((0.07, 0.16, 0.05), "cold_tile_light", pos=(cx, 0.02, 0.26), bevel=0.0)
    add_spring(scrap, (0.12, 0.06, 0.25), (0.17, 0.12, 0.39), 0.026)
    gauge(scrap, ("indigo_dark",) * 4)
    add_spill(scrap, (0.13, 0.130, 0.22), (0.050, 0.030, 0.050), "acid_green_light")
    add_spill(scrap, (0.14, 0.155, 0.11), (0.024, 0.014, 0.110), "acid_green_light")
    add_spill(scrap, (0.12, 0.190, 0.010), (0.130, 0.080, 0.010), "acid_green_light")
    add_crack(scrap, [(-0.17, 0.142, 0.23), (-0.13, 0.142, 0.20), (-0.16, 0.142, 0.15), (-0.11, 0.142, 0.10), (-0.13, 0.142, 0.04)], 0.016)
    return item.export(mats)
