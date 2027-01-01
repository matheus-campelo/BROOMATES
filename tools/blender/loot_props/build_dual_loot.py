"""Builders for the 6 Dual-Use Loot Items (GDD §3.5).

The face of each one (+Y) looks at whoever carries it, but for the horn, which blows away
from them. The parts that move keep the pivots of scenes/objects/loot/*.tscn.
"""

import math

from common import MAT_EMISSIVE, MAT_GLASS, MAT_METAL
from wear import LootModel, add_crack, add_shard, add_spill, add_spring, add_tape, at

QUARTER = math.pi / 2


def build_crt_monitor(mats):
    """Monitor CRT Dourado: heavy golden CRT with rabbit ears, a glass screen & two handles."""
    item = LootModel("loot_crt_monitor")
    b = item.body

    # Swivel stand base + neck
    b.add_box((0.40, 0.36, 0.045), "gold_dark", pos=(0, 0.0, 0.0225), bevel=0.014, segments=1)
    b.add_cylinder(0.11, 0.06, "cold_tile_dark", pos=(0, -0.02, 0.065), segs=14, radius2=0.09, bevel=0.0)

    # Main chunky CRT front casing (facing +Y) and the bezel lip around the screen
    b.add_box((0.54, 0.30, 0.44), "gold_base", pos=(0, 0.04, 0.30), bevel=0.032, segments=3)
    b.add_box((0.50, 0.06, 0.40), "gold_light", pos=(0, 0.19, 0.30), bevel=0.018)

    # Rear tapered CRT tube housing (-Y)
    b.add_box((0.38, 0.22, 0.32), "gold_dark", pos=(0, -0.15, 0.30), bevel=0.028, taper_top=(0.75, 0.85))
    b.add_cylinder(0.11, 0.10, "cold_tile_dark", pos=(0, -0.27, 0.29), rot=(QUARTER, 0, 0), segs=14, radius2=0.08, bevel=0.012, bevel_segs=1)

    # Side vents, over the coral handles that say it takes two
    for vz in (0.34, 0.39, 0.44):
        for sx in (-0.275, 0.275):
            b.add_box((0.02, 0.16, 0.02), "gold_dark", pos=(sx, 0.02, vz), bevel=0.0)
    for side in (-1, 1):
        b.add_tube_path([(side * 0.26, -0.07, 0.22), (side * 0.325, -0.07, 0.22),
                         (side * 0.325, 0.11, 0.22), (side * 0.26, 0.11, 0.22)],
                        0.018, "coral_base", segs=8)

    # The dark inside that a broken screen shows
    b.add_box((0.40, 0.04, 0.29), "indigo_dark", pos=(0, 0.206, 0.325), bevel=0.012, segments=1)

    # Lower front controls: buttons + brass rotary dial
    for idx, bx in enumerate((-0.14, -0.09, -0.04)):
        b.add_box((0.032, 0.025, 0.024), "coral_base" if idx == 0 else "cream_base", pos=(bx, 0.222, 0.14), bevel=0.005, segments=1)
    b.add_cylinder(0.022, 0.03, "gold_light", pos=(0.08, 0.222, 0.14), rot=(QUARTER, 0, 0), segs=12, bevel=0.0, mat_idx=MAT_METAL)

    # Curled power cord tail out of the back, and the foot of the antenna
    b.add_tube_path([(0.06, -0.31, 0.24), (0.11, -0.34, 0.16), (0.04, -0.345, 0.08), (-0.06, -0.33, 0.03)], 0.016, "cold_tile_dark", segs=6)
    b.add_box((0.045, 0.05, 0.035), "gold_light", pos=(-0.085, -0.33, 0.025), bevel=0.007, segments=1, mat_idx=MAT_METAL)
    b.add_cylinder(0.06, 0.035, "cold_tile_dark", pos=(0, 0.0, 0.53), segs=12, radius2=0.04, bevel=0.0)

    def screen(part):
        part.add_box((0.38, 0.03, 0.27), "mint_light", pos=(0, 0.218, 0.325), bevel=0.010, segments=1, mat_idx=MAT_GLASS)

    def light(part, color):
        part.add_cylinder(0.014, 0.025, color, pos=(0.17, 0.222, 0.14), rot=(QUARTER, 0, 0), segs=8, bevel=0.0, mat_idx=MAT_EMISSIVE)

    def antenna(part, points):
        part.add_tube_path(points, 0.009, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
        part.add_sphere(0.022, "promo_red_base", pos=points[-1], u_segs=8, v_segs=5)

    whole = item.whole
    screen(whole)
    light(whole, "acid_green_light")
    whole.add_box((0.035, 0.012, 0.18), "cream_light", pos=(-0.09, 0.230, 0.33), rot=(0, 0.45, 0), bevel=0.0, mat_idx=MAT_EMISSIVE)
    whole.add_box((0.018, 0.012, 0.12), "cream_light", pos=(-0.03, 0.230, 0.31), rot=(0, 0.45, 0), bevel=0.0, mat_idx=MAT_EMISSIVE)
    antenna(whole, [(-0.02, 0, 0.54), (-0.20, 0, 0.72)])
    antenna(whole, [(0.02, 0, 0.54), (0.20, 0, 0.72)])

    worn = item.worn
    screen(worn)
    light(worn, "amber_light")
    add_crack(worn, [(-0.18, 0.234, 0.44), (-0.11, 0.234, 0.40), (-0.12, 0.234, 0.36), (-0.03, 0.234, 0.33), (-0.05, 0.234, 0.27), (0.02, 0.234, 0.21)], 0.009)
    add_crack(worn, [(-0.12, 0.234, 0.36), (-0.17, 0.234, 0.31), (-0.15, 0.234, 0.26)])
    add_crack(worn, [(-0.03, 0.234, 0.33), (0.05, 0.234, 0.36), (0.08, 0.234, 0.33), (0.16, 0.234, 0.37)])
    antenna(worn, [(-0.02, 0, 0.54), (-0.20, 0, 0.72)])
    antenna(worn, [(0.02, 0, 0.54), (0.10, 0, 0.63), (0.20, 0.03, 0.62), (0.28, 0.06, 0.55)])
    add_tape(worn, 0.24, (0.16, 0.226, 0.465), (0, 0.25, 0))
    add_tape(worn, 0.20, (0.12, 0.06, 0.527), (QUARTER, 0, 0.5))

    scrap = item.scrap
    for tip, foot_a, foot_b in (
            ((-0.07, 0.38), (-0.19, 0.46), (-0.19, 0.36)), ((-0.06, 0.41), (-0.17, 0.46), (-0.03, 0.46)),
            ((0.06, 0.40), (0.01, 0.46), (0.17, 0.46)), ((0.09, 0.33), (0.19, 0.44), (0.19, 0.30)),
            ((0.05, 0.25), (0.17, 0.19), (0.02, 0.19)), ((-0.08, 0.26), (-0.04, 0.19), (-0.18, 0.19)),
            ((-0.12, 0.30), (-0.19, 0.33), (-0.19, 0.21))):
        add_shard(scrap, (tip, foot_a, foot_b), 0.236, "mint_light")
    add_spring(scrap, (0.02, 0.20, 0.33), (-0.06, 0.34, 0.30), 0.03)
    add_crack(scrap, [(0.02, 0.222, 0.47), (0.05, 0.222, 0.49), (0.04, 0.215, 0.515), (0.09, 0.12, 0.522), (0.07, 0.03, 0.522)], 0.014)
    scrap.add_tube_path([(-0.02, 0, 0.54), (-0.07, 0, 0.60)], 0.009, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    antenna(scrap, [(0.02, 0, 0.54), (0.11, 0.05, 0.58), (0.19, 0.16, 0.54), (0.22, 0.27, 0.42)])
    return item.export(mats)


def build_cash_register(mats):
    """Caixa Registradora Dourada: colorful keys, crank, glowing display and a drawer that slides."""
    item = LootModel("loot_cash_register")
    b = item.body

    # Heavy lower base housing, open in front for the drawer
    b.add_box((0.50, 0.44, 0.03), "gold_dark", pos=(0, -0.02, 0.015), bevel=0.008, segments=1)
    b.add_box((0.50, 0.44, 0.03), "gold_dark", pos=(0, -0.02, 0.125), bevel=0.008, segments=1)
    b.add_box((0.48, 0.06, 0.09), "gold_dark", pos=(0, -0.21, 0.07), bevel=0.0)
    for sx in (-0.235, 0.235):
        b.add_box((0.03, 0.43, 0.10), "gold_dark", pos=(sx, -0.02, 0.07), bevel=0.0)
    b.add_box((0.44, 0.02, 0.09), "indigo_dark", pos=(0, -0.17, 0.07), bevel=0.0)

    # Sloped upper register body with decorative side cheeks
    b.add_box((0.46, 0.34, 0.18), "gold_base", pos=(0, -0.04, 0.23), bevel=0.022, taper_top=(0.94, 0.72))
    for sx in (-0.235, 0.235):
        b.add_box((0.03, 0.34, 0.16), "gold_light", pos=(sx, -0.04, 0.22), bevel=0.010, segments=1, mat_idx=MAT_METAL)

    # Keypad bed that leans towards +Y
    bed = b._xform((0, 0.105, 0.225), (-0.62, 0, 0))
    b.add_box((0.40, 0.21, 0.13), "cold_tile_dark", pos=(0, 0.105, 0.225), rot=(-0.62, 0, 0), bevel=0.010, segments=1)
    b.add_cylinder(0.022, 0.05, "gold_light", pos=(0.265, -0.04, 0.22), rot=(0, QUARTER, 0), segs=10, bevel=0.0, mat_idx=MAT_METAL)

    def key(part, row, col, lift=0.0, tilt=0.0):
        colors = ("cream_light", "yellow_base", "mint_base", "cream_light",
                  "promo_red_base", "cream_light", "yellow_base", "mint_light",
                  "cream_light", "mint_base", "cream_light", "coral_base")
        part.add_box((0.064, 0.046, 0.036), colors[row * 4 + col],
                     pos=bed @ at(-0.126 + col * 0.084, 0.060 - row * 0.060, 0.076 + lift),
                     rot=(-0.62, tilt, tilt), bevel=0.007, segments=1)

    loose = ((0, 1), (1, 3), (2, 0))
    for row in range(3):
        for col in range(4):
            if (row, col) not in loose:
                key(b, row, col)

    # The drawer, with its coins and notes: it slides along Y
    drawer = item.part("Drawer")
    drawer.add_box((0.43, 0.34, 0.075), "gold_base", pos=(0, 0.02, 0.07), bevel=0.0)
    drawer.add_box((0.47, 0.035, 0.092), "gold_light", pos=(0, 0.20, 0.07), bevel=0.010)
    drawer.add_cylinder(0.020, 0.035, "promo_red_base", pos=(0, 0.232, 0.07), rot=(QUARTER, 0, 0), segs=12, bevel=0.005, bevel_segs=1)
    for nx, color in ((-0.13, "acid_green_light"), (0.0, "cream_light"), (0.13, "coral_light")):
        drawer.add_box((0.10, 0.15, 0.008), color, pos=(nx, 0.10, 0.108), bevel=0.0)

    def display(part, pos, rot, digits):
        """The turret with the price: its digits glow in the tones given."""
        place = part._xform(pos, rot)
        turn = tuple(rot)
        part.add_box((0.32, 0.13, 0.15), "gold_dark", pos=pos, rot=turn, bevel=0.016)
        part.add_box((0.27, 0.02, 0.085), "indigo_dark", pos=(place @ at(0, 0.062, 0.01)), rot=turn, bevel=0.0)
        for idx, color in enumerate(digits):
            part.add_box((0.05, 0.016, 0.056), color, pos=(place @ at(-0.075 + idx * 0.075, 0.073, 0.01)), rot=turn, bevel=0.0,
                         mat_idx=MAT_EMISSIVE if color.endswith("light") else 0)
        return place

    def crank(part, angle):
        part.add_box((0.022, 0.032, 0.15), "gold_light", pos=(0.29, -0.04 - 0.06 * math.sin(angle), 0.22 + 0.06 * math.cos(angle)), rot=(angle, 0, 0), bevel=0.0, mat_idx=MAT_METAL)
        part.add_cylinder(0.022, 0.065, "terracotta_base", pos=(0.325, -0.04 - 0.125 * math.sin(angle), 0.22 + 0.125 * math.cos(angle)), rot=(0, QUARTER, 0), segs=12, bevel=0.007, bevel_segs=1)

    whole = item.whole
    place = display(whole, (0, -0.12, 0.38), (0, 0, 0), ["amber_light"] * 3)
    whole.add_cylinder(0.050, 0.045, "gold_light", pos=(place @ at(0.09, 0, 0.09)), segs=14, radius2=0.022, bevel=0.008, bevel_segs=1, mat_idx=MAT_METAL)
    crank(whole, 0.45)
    for row, col in loose:
        key(whole, row, col)

    worn = item.worn
    display(worn, (0.01, -0.12, 0.375), (0, -0.20, 0), ["amber_light", "cold_tile_dark", "amber_light"])
    add_tape(worn, 0.16, (0.17, -0.046, 0.345), (0, 1.35, 0))
    crank(worn, 2.3)
    key(worn, 1, 3)
    for row, col in (loose[0], loose[2]):
        key(worn, row, col, 0.020, 0.35)
    add_crack(worn, [(-0.205, 0.06, 0.318), (-0.17, 0.03, 0.322), (-0.19, 0.0, 0.322), (-0.17, -0.03, 0.322), (-0.20, -0.07, 0.322)], 0.012)

    scrap = item.scrap
    display(scrap, (0.04, -0.20, 0.345), (0.95, -0.25, 0.30), ["cold_tile_dark"] * 3)
    add_spring(scrap, (0.06, -0.10, 0.31), (0.03, -0.12, 0.40), 0.035)
    for row, col in loose:
        foot = bed @ at(-0.126 + col * 0.084, 0.060 - row * 0.060, 0.064)
        add_spring(scrap, foot, foot + at(0.01, 0.03, 0.08), 0.016, 2)
    add_crack(scrap, [(0.205, 0.06, 0.318), (0.16, 0.03, 0.322), (0.19, -0.01, 0.322), (0.15, -0.05, 0.322), (0.17, -0.10, 0.322)], 0.016)
    return item.export(mats)


def build_portable_generator(mats):
    """Gerador Portátil — yellow tubular roll-cage, dual carry handles, coral fuel tank."""
    item = LootModel("loot_portable_generator")
    b = item.body

    # 4 rubber feet at Z=0 and the chassis tray, with the black and yellow of what is heavy
    for fx in (-0.23, 0.23):
        for fy in (-0.17, 0.17):
            b.add_cylinder(0.032, 0.035, "cold_tile_dark", pos=(fx, fy, 0.0175), segs=10, bevel=0.0)
    b.add_box((0.52, 0.38, 0.05), "indigo_dark", pos=(0, 0, 0.055), bevel=0.010, segments=1)
    for sy in (-0.19, 0.19):
        for idx in range(4):
            b.add_box((0.045, 0.008, 0.034), "yellow_base", pos=(-0.18 + idx * 0.12, sy, 0.055), rot=(0, 0.35, 0), bevel=0.0)

    # Tubular roll-cage frame (Amarelo mercadinho), short of the crossbar that hits bend
    r = 0.022
    w, d, z0, z1 = 0.26, 0.19, 0.08, 0.46
    for sx in (-w, w):
        b.add_tube_path([(sx, -d, z0), (sx, d, z0), (sx, d, z1), (sx, -d, z1), (sx, -d, z0)], r, "yellow_base", segs=8)
    for sy, sz in ((-d, z0), (d, z0), (-d, z1)):
        b.add_tube_path([(-w, sy, sz), (w, sy, sz)], r, "yellow_base", segs=8)

    # Dual protruding carry handles on -X and +X (2-wizard carry cue)
    for side in (-1, 1):
        hx = side * (w + 0.085)
        b.add_tube_path([(side * w, -0.11, 0.32), (hx, -0.11, 0.32), (hx, 0.11, 0.32), (side * w, 0.11, 0.32)], 0.018, "coral_base", segs=8)

    # Front (+Y) control panel: a socket, and the bezel of the lamp that the scene lights
    b.add_box((0.22, 0.04, 0.15), "cream_base", pos=(-0.08, 0.165, 0.185), bevel=0.010, segments=1)
    b.add_cylinder(0.036, 0.02, "cold_tile_dark", pos=(-0.13, 0.188, 0.19), rot=(QUARTER, 0, 0), segs=12, bevel=0.0)
    b.add_cylinder(0.040, 0.02, "indigo_base", pos=(-0.03, 0.188, 0.19), rot=(QUARTER, 0, 0), segs=12, bevel=0.0)
    for hx in (-0.042, -0.018):
        b.add_box((0.008, 0.01, 0.026), "cream_light", pos=(hx, 0.196, 0.19), bevel=0.0)

    # What shakes while it runs: the engine block, its fins, the muffler and the starter
    engine = item.part("Engine")
    engine.add_box((0.30, 0.24, 0.20), "cold_tile_base", pos=(-0.04, 0.0, 0.19), bevel=0.016)
    for fz in (0.13, 0.17, 0.21, 0.25):
        engine.add_box((0.14, 0.18, 0.016), "cold_tile_light", pos=(0.15, -0.02, fz), bevel=0.0, mat_idx=MAT_METAL)
    engine.add_cylinder(0.055, 0.19, "cold_tile_dark", pos=(0.15, -0.02, 0.19), segs=12, bevel=0.0)
    engine.add_cylinder(0.050, 0.05, "promo_red_base", pos=(0.14, 0.13, 0.17), rot=(QUARTER, 0, 0), segs=12, bevel=0.008, bevel_segs=1)
    engine.add_cylinder(0.014, 0.09, "coral_light", pos=(0.14, 0.17, 0.17), rot=(0, QUARTER, 0), segs=8, bevel=0.0)

    def tank(part, pos, rot, size=(0.36, 0.25, 0.12)):
        part.add_box(size, "coral_base", pos=pos, rot=rot, bevel=0.035, segments=3)

    def muffler(part, points):
        part.add_tube_path(points, 0.028, "cold_tile_dark", segs=8, mat_idx=MAT_METAL)

    whole = item.whole
    whole.add_tube_path([(-w, d, z1), (w, d, z1)], r, "yellow_base", segs=8)
    tank(whole, (-0.02, -0.01, 0.37), (0, 0, 0))
    whole.add_cylinder(0.040, 0.035, "gold_light", pos=(-0.10, 0.02, 0.44), segs=12, bevel=0.006, bevel_segs=1, mat_idx=MAT_METAL)
    muffler(whole, [(0.16, -0.13, 0.27), (0.20, -0.14, 0.42), (0.20, -0.14, 0.53)])

    worn = item.worn
    worn.add_tube_path([(-w, d, z1), (-0.10, d, z1 - 0.01), (0.03, d + 0.02, z1 - 0.09), (0.12, d, z1 - 0.02), (w, d, z1)], r, "yellow_base", segs=8)
    tank(worn, (-0.02, -0.01, 0.365), (0.08, 0.12, 0), (0.36, 0.25, 0.105))
    add_tape(worn, 0.24, (-0.03, 0.02, 0.428), (QUARTER + 0.08, 0.12, 0.5))
    add_tape(worn, 0.24, (-0.03, 0.02, 0.430), (QUARTER + 0.08, 0.12, -0.6))
    muffler(worn, [(0.16, -0.13, 0.27), (0.20, -0.14, 0.38), (0.28, -0.15, 0.46)])
    add_crack(worn, [(-0.18, 0.188, 0.25), (-0.15, 0.188, 0.235), (-0.16, 0.188, 0.21), (-0.10, 0.188, 0.14), (-0.08, 0.188, 0.115)], 0.010)

    scrap = item.scrap
    scrap.add_tube_path([(-w, d, z1), (-0.12, d, z1), (-0.07, d + 0.03, z1 - 0.06)], r, "yellow_base", segs=8)
    scrap.add_tube_path([(w, d, z1), (0.16, d, z1), (0.12, d + 0.02, z1 + 0.07)], r, "yellow_base", segs=8)
    tank(scrap, (-0.13, -0.02, 0.35), (0.15, -0.55, 0.1), (0.20, 0.24, 0.12))
    tank(scrap, (0.10, -0.01, 0.35), (-0.1, 0.50, -0.1), (0.18, 0.24, 0.12))
    scrap.add_box((0.10, 0.18, 0.05), "indigo_dark", pos=(-0.02, -0.01, 0.33), bevel=0.0)
    add_spring(scrap, (-0.02, 0.03, 0.34), (0.0, 0.05, 0.54), 0.03)
    add_spill(scrap, (-0.10, 0.20, 0.012), (0.15, 0.09, 0.012), "indigo_dark")
    add_crack(scrap, [(-0.18, 0.188, 0.25), (-0.13, 0.188, 0.23), (-0.15, 0.188, 0.19), (-0.06, 0.188, 0.15), (-0.08, 0.188, 0.115)], 0.014)
    return item.export(mats)


def build_arcane_extinguisher(mats):
    """Extintor Arcano — promo red body, glowing indigo rune, brass pressure gauge & horn."""
    item = LootModel("loot_arcane_extinguisher")
    b = item.body

    # Plump lathed extinguisher body on its dark skirt
    b.add_lathe([(0.115, 0.005), (0.125, 0.03), (0.125, 0.36), (0.115, 0.41), (0.085, 0.45), (0.042, 0.475), (0.042, 0.50)], "promo_red_base", segs=18)
    b.add_cylinder(0.130, 0.045, "cold_tile_dark", pos=(0, 0, 0.0225), segs=18, bevel=0.008, bevel_segs=1)

    def rune(part, band, glow):
        part.add_cylinder(0.129, 0.045, band, pos=(0, 0, 0.24), segs=18, bevel=0.0, mat_idx=glow)
        part.add_box((0.08, 0.03, 0.08), band, pos=(0, 0.12, 0.24), rot=(0, math.pi / 4, 0), bevel=0.006, segments=1, mat_idx=glow)

    def head(part, pos, rot, needle):
        """Brass neck, twin squeeze levers and the gauge, which faces +Y."""
        place = part._xform(pos, rot)

        def put(x, y, z):
            return place @ at(x, y, z)

        tilt = rot[0]
        part.add_cylinder(0.045, 0.075, "gold_light", pos=put(0, 0, 0.035), rot=rot, segs=12, bevel=0.006, bevel_segs=1, mat_idx=MAT_METAL)
        part.add_box((0.035, 0.15, 0.022), "gold_base", pos=put(0, -0.055, 0.085), rot=(tilt - 0.22, rot[1], rot[2]), bevel=0.006, segments=1, mat_idx=MAT_METAL)
        part.add_box((0.035, 0.14, 0.020), "cold_tile_dark", pos=put(0, -0.055, 0.04), rot=(tilt + 0.1, rot[1], rot[2]), bevel=0.005, segments=1, mat_idx=MAT_METAL)
        part.add_cylinder(0.046, 0.032, "gold_light", pos=put(0, 0.055, 0.035), rot=(tilt + QUARTER, rot[1], rot[2]), segs=14, bevel=0.006, bevel_segs=1, mat_idx=MAT_METAL)
        part.add_cylinder(0.036, 0.012, "cream_light", pos=put(0, 0.070, 0.035), rot=(tilt + QUARTER, rot[1], rot[2]), segs=14, bevel=0.0)
        part.add_box((0.009, 0.008, 0.032), "promo_red_base", pos=put(0.01 * math.sin(needle), 0.077, 0.035 + 0.01 * math.cos(needle)), rot=(tilt, needle, 0), bevel=0.0)

    def nozzle(part, points):
        """The hose, and the horn at the end that the foam comes out of."""
        part.add_tube_path(points, 0.018, "cold_tile_dark", segs=8)

    def horn(part, pos, rot):
        part.add_cylinder(0.026, 0.13, "indigo_base", pos=pos, rot=rot, segs=14, radius2=0.060, bevel=0.0, mat_idx=MAT_METAL)
        place = part._xform(pos, rot)
        part.add_torus(0.058, 0.008, "indigo_light", pos=place @ at(0, 0, 0.065), rot=rot, major_segs=14, minor_segs=5)

    # Out of the mouth goes the foam of extinguisher_jet.gd: (-0.243, 0.209, 0.191) along (-0.387, 0.869, -0.309)
    aim = (-1.885, 0.0, 0.419)
    hose = [(-0.035, 0.0, 0.53), (-0.150, 0.0, 0.47), (-0.195, -0.01, 0.35), (-0.190, 0.02, 0.26), (-0.197, 0.105, 0.228)]

    whole = item.whole
    rune(whole, "indigo_light", MAT_EMISSIVE)
    head(whole, (0, 0, 0.50), (0, 0, 0), 0.6)
    whole.add_torus(0.028, 0.007, "yellow_base", pos=(0.050, 0.01, 0.56), rot=(0, QUARTER, 0), major_segs=12, minor_segs=5, mat_idx=MAT_METAL)
    nozzle(whole, hose)
    horn(whole, (-0.218, 0.153, 0.211), aim)

    worn = item.worn
    rune(worn, "indigo_light", MAT_EMISSIVE)
    head(worn, (0.012, 0, 0.495), (0, 0.22, 0), -1.3)
    nozzle(worn, hose)
    horn(worn, (-0.218, 0.153, 0.211), aim)
    add_tape(worn, 0.09, (-0.195, -0.005, 0.345), (0, 0.1, QUARTER), 0.06)
    worn.add_cylinder(0.024, 0.07, "cold_tile_light", pos=(-0.195, 0.0, 0.33), segs=8, bevel=0.0)
    add_tape(worn, 0.19, (0.0, 0.127, 0.34), (0, 0.5, 0), 0.055)
    add_tape(worn, 0.19, (0.0, 0.128, 0.34), (0, -0.5, 0), 0.055)
    add_crack(worn, [(-0.07, 0.108, 0.20), (-0.04, 0.121, 0.17), (-0.06, 0.114, 0.13), (-0.03, 0.125, 0.09)], 0.010)

    scrap = item.scrap
    rune(scrap, "indigo_dark", 0)
    scrap.add_cylinder(0.030, 0.03, "indigo_dark", pos=(0, 0, 0.50), segs=10, bevel=0.0)
    head(scrap, (0.115, 0.02, 0.475), (0.25, 1.75, 0.2), -1.6)
    add_spring(scrap, (0, 0, 0.50), (0.09, 0.01, 0.55), 0.022)
    nozzle(scrap, [(0.10, 0.02, 0.46), (-0.05, 0.10, 0.45), (-0.15, 0.08, 0.34), (-0.17, 0.05, 0.16), (-0.18, 0.10, 0.06)])
    horn(scrap, (-0.185, 0.17, 0.070), (-1.60, 0.0, 0.1))
    add_crack(scrap, [(-0.02, 0.127, 0.37), (0.02, 0.127, 0.33), (-0.03, 0.126, 0.28), (-0.06, 0.114, 0.19), (-0.02, 0.128, 0.13), (-0.05, 0.119, 0.06)], 0.016)
    return item.export(mats)


def build_cursed_toaster(mats):
    """Torradeira Amaldiçoada — retro mint chubby body with glowing cursed toast slices."""
    item = LootModel("loot_cursed_toaster")
    b = item.body

    # 4 chunky feet at Z=0 and the chrome lower trim skirt
    for fx in (-0.15, 0.15):
        for fy in (-0.10, 0.10):
            b.add_cylinder(0.028, 0.03, "cold_tile_dark", pos=(fx, fy, 0.015), segs=10, bevel=0.0)
    b.add_box((0.40, 0.28, 0.05), "cold_tile_light", pos=(0, 0, 0.052), bevel=0.014, segments=1, mat_idx=MAT_METAL)

    # Chubby retro-mint toaster shell with dark slot recesses on top
    b.add_box((0.39, 0.27, 0.21), "mint_base", pos=(0, 0, 0.175), bevel=0.045, segments=3, taper_top=(0.90, 0.88))
    for sy in (-0.052, 0.052):
        b.add_box((0.26, 0.052, 0.025), "indigo_dark", pos=(0, sy, 0.272), bevel=0.0)

    # Front (+Y) lever slot and the mouth with its crooked teeth
    b.add_box((0.022, 0.025, 0.12), "cold_tile_dark", pos=(0.145, 0.128, 0.17), bevel=0.0)
    b.add_box((0.17, 0.025, 0.045), "indigo_dark", pos=(-0.02, 0.129, 0.115), bevel=0.008, segments=1)
    for tx, high in ((-0.07, 0.026), (-0.02, 0.034), (0.03, 0.024)):
        b.add_box((0.028, 0.02, high), "cream_light", pos=(tx, 0.137, 0.138 - high / 2), bevel=0.0)

    # The slices, which pop up
    toast = item.part("Toast")
    for idx, (tx, ty, tilt) in enumerate(((-0.018, -0.054, -0.05), (0.022, 0.054, 0.05))):
        lean = (tilt, 0.06 * (1 if idx == 0 else -1), 0)
        toast.add_box((0.20, 0.034, 0.15), "wood_dark", pos=(tx, ty, 0.262 + idx * 0.03), rot=lean, bevel=0.012, segments=1)
        toast.add_box((0.165, 0.040, 0.115), "amber_light", pos=(tx, ty, 0.262 + idx * 0.03), rot=lean, bevel=0.0, mat_idx=MAT_EMISSIVE)

    def eye(part, x, brow):
        part.add_cylinder(0.032, 0.022, "cold_tile_dark", pos=(x, 0.128, 0.195), rot=(QUARTER, 0, 0), segs=12, bevel=0.0)
        part.add_cylinder(0.022, 0.016, "amber_light", pos=(x, 0.136, 0.195), rot=(QUARTER, 0, 0), segs=12, bevel=0.0, mat_idx=MAT_EMISSIVE)
        part.add_box((0.075, 0.018, 0.016), "indigo_dark", pos=(x, 0.135, 0.234), rot=(0, brow, 0), bevel=0.0)

    def dead_eye(part, x):
        part.add_cylinder(0.032, 0.022, "cold_tile_dark", pos=(x, 0.128, 0.195), rot=(QUARTER, 0, 0), segs=12, bevel=0.0)
        for turn in (-0.785, 0.785):
            part.add_box((0.058, 0.012, 0.013), "cream_light", pos=(x, 0.140, 0.195), rot=(0, turn, 0), bevel=0.0)

    def knob(part, z):
        part.add_cylinder(0.026, 0.045, "coral_base", pos=(0.145, 0.150, z), rot=(QUARTER, 0, 0), segs=12, bevel=0.008, bevel_segs=1)

    def handle(part, side, rot=0.0, drop=0.0):
        part.add_box((0.045, 0.13, 0.032), "cold_tile_dark", pos=(side * 0.212, 0, 0.18 - drop), rot=(rot, 0, 0), bevel=0.010, segments=1)

    whole = item.whole
    eye(whole, -0.075, 0.35)
    eye(whole, 0.035, -0.35)
    knob(whole, 0.20)
    handle(whole, -1)
    handle(whole, 1)

    worn = item.worn
    eye(worn, -0.075, 0.35)
    dead_eye(worn, 0.035)
    knob(worn, 0.12)
    handle(worn, -1)
    handle(worn, 1, 0.9, 0.05)
    add_tape(worn, 0.15, (-0.135, 0.124, 0.235), (-0.12, 0.7, 0))
    add_tape(worn, 0.15, (-0.135, 0.125, 0.235), (-0.12, -0.7, 0))
    add_crack(worn, [(0.10, 0.122, 0.275), (0.075, 0.126, 0.25), (0.10, 0.129, 0.225), (0.085, 0.131, 0.19), (0.11, 0.135, 0.15)], 0.010)

    scrap = item.scrap
    dead_eye(scrap, -0.075)
    dead_eye(scrap, 0.035)
    handle(scrap, -1, -1.2, 0.07)
    add_spring(scrap, (0.06, 0.05, 0.27), (0.12, 0.09, 0.44), 0.032)
    add_spring(scrap, (-0.11, -0.04, 0.27), (-0.17, -0.06, 0.38), 0.028)
    add_crack(scrap, [(0.13, 0.112, 0.28), (0.09, 0.124, 0.26), (0.13, 0.126, 0.225), (0.09, 0.131, 0.18), (0.12, 0.135, 0.14), (0.10, 0.138, 0.09)], 0.018)
    add_crack(scrap, [(-0.17, 0.104, 0.27), (-0.14, 0.124, 0.25), (-0.16, 0.126, 0.22), (-0.12, 0.131, 0.17)], 0.014)
    scrap.add_box((0.13, 0.02, 0.05), "cold_tile_light", pos=(0.13, 0.165, 0.045), rot=(0.9, 0.3, 0.3), bevel=0.0, mat_idx=MAT_METAL)
    return item.export(mats)


def build_truck_horn(mats):
    """Buzina de Caminhão — twin flared brass trumpets facing +Y with plump coral squeeze bulb."""
    item = LootModel("loot_truck_horn")
    b = item.body

    # Heavy mounting base bracket at Z=0, its bolts and the stanchions of the two trumpets
    b.add_box((0.26, 0.20, 0.04), "cold_tile_dark", pos=(0, -0.02, 0.02), bevel=0.010, segments=1)
    for bx in (-0.10, 0.10):
        for by in (-0.09, 0.05):
            b.add_cylinder(0.014, 0.02, "gold_light", pos=(bx, by, 0.045), segs=8, bevel=0.0, mat_idx=MAT_METAL)
    b.add_box((0.05, 0.05, 0.11), "cold_tile_dark", pos=(-0.085, 0.04, 0.09), bevel=0.008, segments=1)
    b.add_box((0.05, 0.05, 0.11), "cold_tile_dark", pos=(0.085, 0.00, 0.09), bevel=0.008, segments=1)

    # Rear Y-manifold block and the collar of the bulb
    b.add_box((0.24, 0.09, 0.09), "gold_base", pos=(0, -0.14, 0.17), bevel=0.018, mat_idx=MAT_METAL)
    b.add_cylinder(0.034, 0.05, "gold_base", pos=(0, -0.20, 0.17), rot=(QUARTER, 0, 0), segs=14, bevel=0.0, mat_idx=MAT_METAL)

    def trumpet(part, x, length, bell, rot=(-QUARTER, 0, 0), lift=0.0):
        """A brass pipe that opens into a bell with a red throat, from the manifold towards +Y."""
        pos = (x, -0.11, 0.18 + lift)
        part.add_lathe([(0.026, 0.0), (0.026, length * 0.45), (0.040, length * 0.68), (bell * 0.62, length * 0.86), (bell, length), (bell * 0.80, length), (bell * 0.52, length * 0.86)],
                       "gold_light", pos=pos, rot=rot, segs=14, mat_idx=MAT_METAL, cap_top=False)
        place = part._xform(pos, rot)
        part.add_torus(bell * 0.94, 0.012, "gold_light", pos=place @ at(0, 0, length), rot=rot, major_segs=14, minor_segs=5, mat_idx=MAT_METAL)
        part.add_cylinder(bell * 0.70, 0.008, "promo_red_dark", pos=place @ at(0, 0, length * 0.90), rot=rot, segs=14, bevel=0.0)

    def bulb(part, pos, scale, rot=(0, 0, 0), rings=3):
        place = part._xform(pos, rot)
        part.add_sphere(0.088, "coral_base", pos=pos, rot=rot, scale=scale, u_segs=12, v_segs=8)
        for idx in range(rings):
            ry = (idx - 1) * 0.04
            part.add_torus(0.083 * scale[0] * (1.0 if idx == 1 else 0.93), 0.009, "coral_light", pos=place @ at(0, ry, 0), rot=(rot[0] + QUARTER, rot[1], rot[2]), major_segs=12, minor_segs=4)

    bell = item.part("BellWhole")
    trumpet(bell, -0.10, 0.47, 0.100)
    trumpet(bell, 0.10, 0.37, 0.088)
    bulb(item.whole, (0, -0.30, 0.17), (1.0, 1.15, 1.0))

    bell = item.part("BellWorn")
    trumpet(bell, -0.10, 0.47, 0.100)
    trumpet(bell, 0.10, 0.36, 0.084, (-QUARTER + 0.28, 0.0, -0.30), 0.0)
    bulb(item.worn, (0, -0.30, 0.17), (1.0, 1.15, 0.82))
    add_tape(item.worn, 0.15, (0.0, -0.30, 0.243), (QUARTER, 0, 0.6))
    add_tape(item.worn, 0.15, (0.0, -0.30, 0.245), (QUARTER, 0, -0.6))
    item.worn.add_cylinder(0.034, 0.07, "cold_tile_light", pos=(-0.10, 0.02, 0.18), rot=(QUARTER, 0, 0), segs=10, bevel=0.0)

    bell = item.part("BellScrap")
    trumpet(bell, -0.10, 0.36, 0.100, (-QUARTER - 0.12, 0.0, 0.50))
    bell.add_cylinder(0.026, 0.10, "gold_light", pos=(0.10, -0.07, 0.18), rot=(QUARTER, 0, 0), segs=12, bevel=0.0, mat_idx=MAT_METAL)
    bell.add_cylinder(0.021, 0.104, "indigo_dark", pos=(0.10, -0.07, 0.18), rot=(QUARTER, 0, 0), segs=12, bevel=0.0)
    bulb(item.scrap, (0.01, -0.28, 0.13), (1.05, 1.0, 0.45), (0.35, 0, 0), 1)
    add_spring(item.scrap, (0.10, 0.0, 0.18), (0.13, 0.13, 0.22), 0.022)
    add_crack(item.scrap, [(-0.10, -0.092, 0.20), (-0.06, -0.092, 0.175), (-0.07, -0.092, 0.155), (0.0, -0.092, 0.135)], 0.012)
    return item.export(mats)
