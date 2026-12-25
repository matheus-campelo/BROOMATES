"""Builders for the 6 Dual-Use Loot Items (GDD §3.5)."""

import math
from common import (
    MAT_EMISSIVE,
    MAT_GLASS,
    MAT_MATTE,
    MAT_METAL,
    ToyBuilder,
)


def build_crt_monitor(mats):
    """Monitor CRT Dourado — heavy golden CRT with stylized glass screen & swivel base."""
    b = ToyBuilder("loot_crt_monitor")

    # Swivel stand base + neck
    b.add_box((0.40, 0.36, 0.045), "gold_dark", pos=(0, 0.0, 0.0225), bevel=0.014)
    b.add_cylinder(0.11, 0.06, "cold_tile_dark", pos=(0, -0.02, 0.065), segs=14, radius2=0.09, bevel=0.01)

    # Main chunky CRT front casing (facing +Y)
    b.add_box((0.54, 0.30, 0.44), "gold_base", pos=(0, 0.04, 0.30), bevel=0.032, segments=3)
    # Front protruding bezel lip around screen
    b.add_box((0.50, 0.06, 0.40), "gold_light", pos=(0, 0.19, 0.30), bevel=0.018)

    # Rear tapered CRT tube housing (-Y)
    b.add_box((0.38, 0.22, 0.32), "gold_dark", pos=(0, -0.15, 0.30), bevel=0.028, taper_top=(0.75, 0.85))
    b.add_cylinder(0.11, 0.14, "cold_tile_dark", pos=(0, -0.27, 0.29), rot=(math.pi / 2, 0, 0), segs=14, radius2=0.08, bevel=0.012)

    # Top carry-handle bar / vents
    for sx in (-0.16, 0.16):
        b.add_box((0.08, 0.18, 0.025), "gold_dark", pos=(sx, 0.03, 0.515), bevel=0.006)
    for vz in (0.24, 0.30, 0.36):
        for sx in (-0.275, 0.275):
            b.add_box((0.02, 0.16, 0.02), "gold_dark", pos=(sx, 0.02, vz), bevel=0.005)

    # Stylized glass CRT screen (+Y face, offset slightly forward from bezel backing)
    b.add_box((0.40, 0.04, 0.29), "cold_tile_dark", pos=(0, 0.195, 0.325), bevel=0.012)
    b.add_box((0.38, 0.03, 0.27), "mint_light", pos=(0, 0.218, 0.325), bevel=0.010, mat_idx=MAT_GLASS)
    # Two stylized diagonal reflection bars slightly proud on screen
    b.add_box((0.035, 0.012, 0.18), "cream_light", pos=(-0.09, 0.232, 0.33), rot=(0, 0.45, 0), bevel=0.004, mat_idx=MAT_EMISSIVE)
    b.add_box((0.018, 0.012, 0.12), "cream_light", pos=(-0.03, 0.232, 0.31), rot=(0, 0.45, 0), bevel=0.003, mat_idx=MAT_EMISSIVE)

    # Lower front controls: power LED + buttons + brass rotary dial
    b.add_cylinder(0.014, 0.025, "acid_green_light", pos=(0.17, 0.222, 0.14), rot=(math.pi / 2, 0, 0), segs=10, bevel=0.004, mat_idx=MAT_EMISSIVE)
    for idx, bx in enumerate((-0.14, -0.09, -0.04)):
        col = "coral_base" if idx == 0 else "cream_base"
        b.add_box((0.032, 0.025, 0.024), col, pos=(bx, 0.222, 0.14), bevel=0.005)
    b.add_cylinder(0.022, 0.03, "gold_light", pos=(0.08, 0.222, 0.14), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.005, mat_idx=MAT_METAL)

    # A.R.C.A. inspection brass badge on +X cheek
    b.add_box((0.02, 0.09, 0.055), "gold_light", pos=(0.272, 0.08, 0.20), bevel=0.005, mat_idx=MAT_METAL)

    # Curled power cord tail out of the back
    cord_pts = [
        (0.06, -0.31, 0.24),
        (0.11, -0.36, 0.18),
        (0.06, -0.38, 0.10),
        (-0.02, -0.35, 0.04),
        (-0.09, -0.39, 0.025),
    ]
    b.add_tube_path(cord_pts, 0.016, "cold_tile_dark", segs=8)
    b.add_box((0.045, 0.05, 0.035), "gold_base", pos=(-0.11, -0.41, 0.025), bevel=0.007, mat_idx=MAT_METAL)

    return b.build_and_export("loot_crt_monitor.glb", mats)


def build_cash_register(mats):
    """Caixa Registradora Dourada — popped cash drawer, colorful keys, crank, glowing display."""
    b = ToyBuilder("loot_cash_register")

    # Heavy lower base housing
    b.add_box((0.50, 0.44, 0.13), "gold_dark", pos=(0, -0.02, 0.065), bevel=0.016)
    # Slightly popped-open front cash drawer (+Y)
    b.add_box((0.43, 0.16, 0.095), "gold_base", pos=(0, 0.19, 0.065), bevel=0.012)
    b.add_cylinder(0.018, 0.035, "gold_light", pos=(0, 0.275, 0.065), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.005, mat_idx=MAT_METAL)
    # Receipt/banknote peeking out of drawer
    b.add_box((0.12, 0.09, 0.012), "acid_green_light", pos=(-0.09, 0.24, 0.112), rot=(0.08, 0, -0.15), bevel=0.003)

    # Sloped upper register body
    b.add_box((0.46, 0.34, 0.18), "gold_base", pos=(0, -0.04, 0.21), bevel=0.022, taper_top=(0.94, 0.72))
    # Decorative curved side cheeks
    for sx in (-0.235, 0.235):
        b.add_box((0.03, 0.34, 0.16), "gold_light", pos=(sx, -0.04, 0.20), bevel=0.010, mat_idx=MAT_METAL)

    # Angled keypad bed (+Y slope) with colorful beveled keys
    b.add_box((0.38, 0.20, 0.04), "cold_tile_dark", pos=(0, 0.08, 0.20), rot=(0.48, 0, 0), bevel=0.008)
    key_colors = [
        "cream_light", "yellow_base", "mint_base", "cream_light",
        "promo_red_base", "cream_light", "yellow_base", "mint_light",
        "cream_light", "mint_base", "cream_light", "coral_base",
    ]
    for row in range(3):
        for col in range(4):
            kx = -0.12 + col * 0.08
            ky = 0.02 + row * 0.052
            kz = 0.255 - row * 0.026
            col_key = key_colors[row * 4 + col]
            b.add_box((0.055, 0.040, 0.032), col_key, pos=(kx, ky, kz), rot=(0.48, 0, 0), bevel=0.007)

    # Top display turret & glowing price readout (+Y)
    b.add_box((0.32, 0.13, 0.14), "gold_dark", pos=(0, -0.12, 0.35), bevel=0.016)
    b.add_box((0.26, 0.03, 0.08), "cold_tile_dark", pos=(0, -0.055, 0.36), bevel=0.006)
    # 3 glowing digit blocks
    for dx in (-0.075, 0.0, 0.075):
        b.add_box((0.048, 0.018, 0.052), "amber_light", pos=(dx, -0.042, 0.36), bevel=0.004, mat_idx=MAT_EMISSIVE)

    # Brass bell dome on top of turret
    b.add_cylinder(0.045, 0.035, "gold_light", pos=(0.10, -0.12, 0.435), segs=14, radius2=0.025, bevel=0.010, mat_idx=MAT_METAL)

    # Side crank handle (+X)
    b.add_cylinder(0.022, 0.05, "gold_light", pos=(0.265, -0.04, 0.20), rot=(0, math.pi / 2, 0), segs=10, bevel=0.005, mat_idx=MAT_METAL)
    b.add_box((0.022, 0.032, 0.13), "gold_light", pos=(0.29, -0.07, 0.245), rot=(0.45, 0, 0), bevel=0.005, mat_idx=MAT_METAL)
    b.add_cylinder(0.022, 0.075, "terracotta_base", pos=(0.335, -0.10, 0.29), rot=(0, math.pi / 2, 0), segs=12, bevel=0.007)

    return b.build_and_export("loot_cash_register.glb", mats)


def build_portable_generator(mats):
    """Gerador Portátil — yellow tubular roll-cage, dual carry handles, coral fuel tank."""
    b = ToyBuilder("loot_portable_generator")

    # 4 rubber feet at Z=0
    for fx in (-0.23, 0.23):
        for fy in (-0.17, 0.17):
            b.add_cylinder(0.032, 0.035, "cold_tile_dark", pos=(fx, fy, 0.0175), segs=10, bevel=0.006)

    # Bottom chassis skid tray
    b.add_box((0.52, 0.38, 0.045), "cold_tile_dark", pos=(0, 0, 0.055), bevel=0.012)

    # Tubular roll-cage frame (Amarelo mercadinho)
    r = 0.022
    w, d, z0, z1 = 0.26, 0.19, 0.06, 0.44
    # Left & right loop frames
    for sx in (-w, w):
        loop = [
            (sx, -d, z0), (sx, d, z0), (sx, d, z1), (sx, -d, z1), (sx, -d, z0)
        ]
        b.add_tube_path(loop, r, "yellow_base", segs=8)
    # Crossbars top & bottom
    for sy, sz in ((-d, z0), (d, z0), (-d, z1), (d, z1)):
        b.add_tube_path([(-w, sy, sz), (w, sy, sz)], r, "yellow_base", segs=8)

    # Dual protruding carry handles on -X and +X (2-wizard carry cue)
    for side in (-1, 1):
        hx = side * (w + 0.085)
        handle_pts = [
            (side * w, -0.11, 0.32),
            (hx, -0.11, 0.32),
            (hx, 0.11, 0.32),
            (side * w, 0.11, 0.32),
        ]
        b.add_tube_path(handle_pts, 0.018, "coral_base", segs=8)

    # Engine block inside cage
    b.add_box((0.28, 0.24, 0.20), "cold_tile_base", pos=(-0.03, 0.0, 0.18), bevel=0.016)
    # Cylinder head cooling fins
    for fz in (0.21, 0.24, 0.27):
        b.add_box((0.14, 0.14, 0.016), "cold_tile_light", pos=(0.14, -0.02, fz), bevel=0.004, mat_idx=MAT_METAL)
    # Exhaust muffler pipe out back (-Y)
    b.add_cylinder(0.038, 0.12, "cold_tile_dark", pos=(0.12, -0.14, 0.33), rot=(0.3, 0, 0), segs=12, bevel=0.008, mat_idx=MAT_METAL)

    # Coral fuel tank on top
    b.add_box((0.36, 0.25, 0.12), "coral_base", pos=(-0.02, -0.01, 0.36), bevel=0.035, segments=3)
    # Brass fuel cap on top
    b.add_cylinder(0.035, 0.03, "gold_light", pos=(-0.10, 0.02, 0.43), segs=12, bevel=0.006, mat_idx=MAT_METAL)

    # Front (+Y) control panel + starter cord handle + glowing indicator
    b.add_box((0.24, 0.04, 0.16), "cold_tile_dark", pos=(-0.04, 0.13, 0.18), bevel=0.008)
    b.add_box((0.05, 0.02, 0.05), "acid_green_light", pos=(-0.10, 0.15, 0.21), bevel=0.005, mat_idx=MAT_EMISSIVE)
    b.add_cylinder(0.028, 0.02, "cream_light", pos=(0.02, 0.15, 0.21), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.004)
    # Starter pull-cord T-handle on +Y side
    b.add_cylinder(0.045, 0.04, "promo_red_base", pos=(0.14, 0.13, 0.17), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.008)
    b.add_cylinder(0.014, 0.09, "coral_light", pos=(0.14, 0.175, 0.17), rot=(0, math.pi / 2, 0), segs=8, bevel=0.005)

    return b.build_and_export("loot_portable_generator.glb", mats)


def build_arcane_extinguisher(mats):
    """Extintor Arcano — promo red body, glowing indigo rune, brass pressure gauge & horn."""
    b = ToyBuilder("loot_arcane_extinguisher")

    # Plump lathed extinguisher body
    profile = [
        (0.115, 0.00),
        (0.125, 0.03),
        (0.125, 0.36),
        (0.115, 0.41),
        (0.085, 0.45),
        (0.042, 0.475),
        (0.042, 0.51),
    ]
    b.add_lathe(profile, "promo_red_base", segs=18)

    # Dark base skirt rim at Z=0
    b.add_cylinder(0.130, 0.045, "cold_tile_dark", pos=(0, 0, 0.0225), segs=18, bevel=0.008)

    # Glowing indigo arcane band & diamond rune emblem facing +Y
    b.add_cylinder(0.129, 0.045, "indigo_light", pos=(0, 0, 0.24), segs=18, bevel=0.006, mat_idx=MAT_EMISSIVE)
    b.add_box((0.08, 0.03, 0.08), "indigo_light", pos=(0, 0.12, 0.24), rot=(0, math.pi / 4, 0), bevel=0.006, mat_idx=MAT_EMISSIVE)

    # Brass valve neck & twin squeeze levers
    b.add_cylinder(0.045, 0.075, "gold_light", pos=(0, 0, 0.545), segs=12, bevel=0.006, mat_idx=MAT_METAL)
    b.add_box((0.035, 0.15, 0.022), "gold_base", pos=(0, -0.055, 0.585), rot=(-0.22, 0, 0), bevel=0.006, mat_idx=MAT_METAL)
    b.add_box((0.035, 0.14, 0.020), "cold_tile_dark", pos=(0, -0.055, 0.54), rot=(0.1, 0, 0), bevel=0.005, mat_idx=MAT_METAL)
    # Safety pin ring
    b.add_torus(0.028, 0.007, "yellow_base", pos=(0.045, 0.01, 0.56), rot=(0, math.pi / 2, 0), major_segs=14, minor_segs=6, mat_idx=MAT_METAL)

    # Pressure gauge (manômetro) facing +Y
    b.add_cylinder(0.042, 0.032, "gold_light", pos=(0, 0.055, 0.535), rot=(math.pi / 2, 0, 0), segs=14, bevel=0.006, mat_idx=MAT_METAL)
    b.add_cylinder(0.033, 0.012, "cream_light", pos=(0, 0.070, 0.535), rot=(math.pi / 2, 0, 0), segs=14, bevel=0.003)
    b.add_box((0.008, 0.008, 0.026), "promo_red_base", pos=(0.008, 0.076, 0.542), rot=(0, -0.5, 0), bevel=0.002)

    # Curved hose looping from +X side of valve to flared horn nozzle on +X/+Y side (keeps front rune clear)
    hose_pts = [
        (0.035, 0.0, 0.53),
        (0.155, 0.01, 0.45),
        (0.185, 0.04, 0.28),
        (0.175, 0.09, 0.17),
        (0.155, 0.14, 0.23),
        (0.145, 0.18, 0.31),
    ]
    b.add_tube_path(hose_pts, 0.018, "cold_tile_dark", segs=8)
    # Flared arcane nozzle cone at +X/+Y
    b.add_cylinder(0.026, 0.12, "indigo_base", pos=(0.145, 0.21, 0.36), rot=(-0.95, 0, -0.18), segs=14, radius2=0.058, bevel=0.008, mat_idx=MAT_METAL)

    return b.build_and_export("loot_arcane_extinguisher.glb", mats)


def build_cursed_toaster(mats):
    """Torradeira Amaldiçoada — retro mint chubby body with glowing cursed toast slices."""
    b = ToyBuilder("loot_cursed_toaster")

    # 4 chunky feet at Z=0
    for fx in (-0.15, 0.15):
        for fy in (-0.10, 0.10):
            b.add_cylinder(0.028, 0.03, "cold_tile_dark", pos=(fx, fy, 0.015), segs=10, bevel=0.006)

    # Chrome lower trim skirt
    b.add_box((0.40, 0.28, 0.05), "cold_tile_light", pos=(0, 0, 0.052), bevel=0.014, mat_idx=MAT_METAL)

    # Chubby retro-mint toaster shell
    b.add_box((0.39, 0.27, 0.21), "mint_base", pos=(0, 0, 0.175), bevel=0.045, segments=3, taper_top=(0.90, 0.88))
    # Dark slot recesses on top
    for sy in (-0.052, 0.052):
        b.add_box((0.26, 0.048, 0.025), "cold_tile_dark", pos=(0, sy, 0.275), bevel=0.006)

    # Front (+Y) lever slot, coral knob & mischievous cursed dial eyes
    b.add_box((0.025, 0.025, 0.11), "cold_tile_dark", pos=(0.11, 0.132, 0.17), bevel=0.005)
    b.add_cylinder(0.026, 0.045, "coral_base", pos=(0.11, 0.155, 0.13), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.008)

    # Glowing amber cursed eyes/dials on front
    for ex in (-0.08, -0.01):
        b.add_cylinder(0.025, 0.022, "cold_tile_dark", pos=(ex, 0.132, 0.195), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.004, mat_idx=MAT_METAL)
        b.add_cylinder(0.017, 0.016, "amber_light", pos=(ex, 0.140, 0.195), rot=(math.pi / 2, 0, 0), segs=12, bevel=0.003, mat_idx=MAT_EMISSIVE)

    # Side carry handles
    for sx in (-0.215, 0.215):
        b.add_box((0.04, 0.12, 0.028), "cold_tile_dark", pos=(sx, 0, 0.17), bevel=0.008)

    # Two thick puffy slices of glowing cursed toast popping out the top (staggered so both read clearly)!
    for idx, (tx, ty, tz, tilt) in enumerate(((-0.018, -0.054, 0.305, -0.08), (0.022, 0.054, 0.345, 0.10))):
        # Crust rim
        b.add_box((0.19, 0.036, 0.135), "wood_dark", pos=(tx, ty, tz), rot=(tilt, 0.06 * (1 if idx == 0 else -1), 0), bevel=0.012)
        # Inner glowing cursed toast crumb
        b.add_box((0.165, 0.040, 0.110), "amber_light", pos=(tx, ty, tz), rot=(tilt, 0.06 * (1 if idx == 0 else -1), 0), bevel=0.009, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("loot_cursed_toaster.glb", mats)


def build_truck_horn(mats):
    """Buzina de Caminhão — twin flared brass trumpets facing +Y with plump coral squeeze bulb."""
    b = ToyBuilder("loot_truck_horn")

    # Heavy mounting base bracket at Z=0
    b.add_box((0.26, 0.20, 0.04), "cold_tile_dark", pos=(0, -0.02, 0.02), bevel=0.010)
    # 4 corner bolts
    for bx in (-0.10, 0.10):
        for by in (-0.09, 0.05):
            b.add_cylinder(0.014, 0.02, "gold_light", pos=(bx, by, 0.045), segs=8, bevel=0.003, mat_idx=MAT_METAL)

    # Support stanchions rising to the two trumpets
    b.add_box((0.05, 0.05, 0.13), "cold_tile_dark", pos=(-0.075, 0.04, 0.10), bevel=0.008)
    b.add_box((0.05, 0.05, 0.17), "cold_tile_dark", pos=(0.075, 0.00, 0.12), bevel=0.008)

    # Rear Y-manifold block
    b.add_box((0.19, 0.09, 0.09), "gold_base", pos=(0, -0.14, 0.17), bevel=0.018, mat_idx=MAT_METAL)

    # Twin flared brass trumpets aiming toward +Y (revolved around Z then rotated -90 deg X so Z -> +Y)
    horn_long = [
        (0.024, 0.00),
        (0.024, 0.18),
        (0.036, 0.28),
        (0.068, 0.37),
        (0.095, 0.42),
        (0.082, 0.42),
        (0.055, 0.36),
    ]
    b.add_lathe(horn_long, "gold_light", pos=(-0.075, -0.11, 0.16), rot=(-math.pi / 2, 0, 0), segs=18, mat_idx=MAT_METAL, cap_top=False)
    # Rolled lip torus on long bell
    b.add_torus(0.090, 0.012, "gold_light", pos=(-0.075, 0.31, 0.16), rot=(math.pi / 2, 0, 0), major_segs=18, minor_segs=8, mat_idx=MAT_METAL)

    horn_short = [
        (0.022, 0.00),
        (0.022, 0.13),
        (0.034, 0.21),
        (0.062, 0.28),
        (0.082, 0.32),
        (0.070, 0.32),
        (0.048, 0.27),
    ]
    b.add_lathe(horn_short, "gold_light", pos=(0.075, -0.11, 0.20), rot=(-math.pi / 2, 0, 0), segs=18, mat_idx=MAT_METAL, cap_top=False)
    b.add_torus(0.077, 0.011, "gold_light", pos=(0.075, 0.21, 0.20), rot=(math.pi / 2, 0, 0), major_segs=18, minor_segs=8, mat_idx=MAT_METAL)

    # Brass collar + plump ribbed coral squeeze bulb at -Y
    b.add_cylinder(0.034, 0.04, "gold_base", pos=(0, -0.195, 0.17), rot=(math.pi / 2, 0, 0), segs=14, bevel=0.006, mat_idx=MAT_METAL)
    b.add_sphere(0.088, "coral_base", pos=(0, -0.29, 0.17), scale=(0.95, 1.25, 0.95), u_segs=16, v_segs=10)
    # Ribbed grip rings on squeeze bulb
    for ry in (-0.25, -0.29, -0.33):
        b.add_torus(0.082, 0.009, "coral_light", pos=(0, ry, 0.17), rot=(math.pi / 2, 0, 0), major_segs=16, minor_segs=6)

    return b.build_and_export("loot_truck_horn.glb", mats)
