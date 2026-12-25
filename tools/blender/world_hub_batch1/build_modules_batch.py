"""Build and export overhauled Supermarket Modules 1-5 (5 GLBs).

Strict contracts:
- Footprint: 16m x 16m centered at (0,0,0), outer edges +/-8.0m, walkable top Z=0.0.
- Doorways: 4.0m wide x 3.5m high clear opening in >= 0.46m thick opaque walls.
- Connector Empties: Connector_North/South/East/West at +/-8.0, Z=0.0.
- Every single mesh object <= 4,200 tris (<= 4,500 cap for tests/perf_check.gd), total <= 40,000 tris.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from mesh_kit import (
    add_connector_empty,
    clear_scene,
    export_glb,
    make_3d_text,
    make_box,
    make_cyl,
    make_prism,
    make_rock_underside,
    make_tube,
    pack_into_submeshes,
)

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")

HALF = 8.0
WALL_T = 0.46
WALL_C = 7.65  # inner=7.42, outer=7.88 -> pilasters/cornice flush at 8.00
WALL_H = 5.00
DOOR_W = 4.00
DOOR_H = 3.50


def _build_architectural_wall(side: str, has_door: bool, parts: list,
                              wall_tone: str = "mint", trim_tone: str = "yellow_market",
                              base_tone: str = "tile_cold_dark", accent_tone: str = "terracotta"):
    """Build a detailed >=0.46m thick wall with pilasters, cornice, pipes & optional 4.0x3.5m doorway."""
    is_ns = side in ("North", "South")
    sign = 1.0 if side in ("North", "East") else -1.0
    c_pos = sign * WALL_C
    ext_pos = sign * 7.91  # exterior relief inside +/-8.00

    def box_oriented(name, along, thick, height, u, w_off, z, tone, mat_key="matte", bevel=0.018):
        if is_ns:
            parts.append(make_box(name, (along, thick, height), (u, w_off, z), tone, mat_key=mat_key, bevel=bevel))
        else:
            parts.append(make_box(name, (thick, along, height), (w_off, u, z), tone, mat_key=mat_key, bevel=bevel))

    if has_door:
        for tag, u_c in (("A", -5.0), ("B", 5.0)):
            box_oriented(f"wall_{side}_{tag}", 6.0, WALL_T, WALL_H, u_c, c_pos, WALL_H * 0.5, wall_tone)
            box_oriented(f"wain_{side}_{tag}", 6.0, WALL_T + 0.06, 1.12, u_c, c_pos, 0.56, trim_tone, bevel=0.015)
            box_oriented(f"base_{side}_{tag}", 6.0, WALL_T + 0.10, 0.26, u_c, c_pos, 0.13, base_tone, bevel=0.012)
            # Cornice overhang & terracotta coping
            box_oriented(f"cornice_{side}_{tag}", 6.0, 0.22, 0.34, u_c, ext_pos, WALL_H - 0.12, "cream", bevel=0.02)
            box_oriented(f"coping_{side}_{tag}", 6.0, 0.24, 0.14, u_c, ext_pos, WALL_H + 0.10, accent_tone, bevel=0.015)
        # Lintel above 3.5m doorway
        box_oriented(f"lintel_{side}", DOOR_W, WALL_T, WALL_H - DOOR_H, 0.0, c_pos, DOOR_H + (WALL_H - DOOR_H) * 0.5, wall_tone)
        box_oriented(f"cornice_mid_{side}", DOOR_W, 0.22, 0.34, 0.0, ext_pos, WALL_H - 0.12, "cream", bevel=0.02)
        box_oriented(f"coping_mid_{side}", DOOR_W, 0.24, 0.14, 0.0, ext_pos, WALL_H + 0.10, accent_tone, bevel=0.015)
        # Doorway portico pilasters & header hood (outside 4.0x3.5m opening)
        for fu in (-2.18, 2.18):
            box_oriented(f"dport_{side}_{fu}", 0.34, WALL_T + 0.22, DOOR_H + 0.45, fu, c_pos + sign * 0.04, (DOOR_H + 0.45) * 0.5, base_tone)
        box_oriented(f"dport_top_{side}", DOOR_W + 0.72, WALL_T + 0.24, 0.30, 0.0, c_pos + sign * 0.04, DOOR_H + 0.18, base_tone)
        # Corner & mid-bay pilasters
        for pu in (-7.72, -4.6, 4.6, 7.72):
            box_oriented(f"pil_{side}_{pu}", 0.44, 0.20, WALL_H + 0.12, pu, ext_pos, (WALL_H + 0.12) * 0.5, "cream_dark", bevel=0.02)
    else:
        box_oriented(f"wall_{side}", 16.0, WALL_T, WALL_H, 0.0, c_pos, WALL_H * 0.5, wall_tone)
        box_oriented(f"wain_{side}", 16.0, WALL_T + 0.06, 1.12, 0.0, c_pos, 0.56, trim_tone, bevel=0.015)
        box_oriented(f"base_{side}", 16.0, WALL_T + 0.10, 0.26, 0.0, c_pos, 0.13, base_tone, bevel=0.012)
        box_oriented(f"cornice_{side}", 16.0, 0.22, 0.34, 0.0, ext_pos, WALL_H - 0.12, "cream", bevel=0.02)
        box_oriented(f"coping_{side}", 16.0, 0.24, 0.14, 0.0, ext_pos, WALL_H + 0.10, accent_tone, bevel=0.015)
        # 5 Exterior architectural pilasters + utility vents/pipes
        for pu in (-7.72, -3.85, 0.0, 3.85, 7.72):
            box_oriented(f"pil_{side}_{pu}", 0.46, 0.20, WALL_H + 0.14, pu, ext_pos, (WALL_H + 0.14) * 0.5, "cream_dark", bevel=0.02)
        # Exterior industrial wall vents & electrical conduit box
        for vu in (-1.9, 1.9):
            box_oriented(f"ext_vent_{side}_{vu}", 1.35, 0.14, 0.85, vu, ext_pos, 3.45, "tile_cold", mat_key="metal", bevel=0.015)
            box_oriented(f"ext_louver_{side}_{vu}", 1.15, 0.16, 0.12, vu, ext_pos, 3.58, "tile_cold_dark", bevel=0.008)
            box_oriented(f"ext_louver2_{side}_{vu}", 1.15, 0.16, 0.12, vu, ext_pos, 3.32, "tile_cold_dark", bevel=0.008)
        box_oriented(f"ext_box_{side}", 0.55, 0.16, 0.72, -5.8, ext_pos, 2.0, "amber", mat_key="metal", bevel=0.015)
        # Horizontal utility pipe along exterior
        if is_ns:
            parts.append(make_tube(f"ext_pipe_{side}", [(-7.4, ext_pos + sign * 0.02, 2.55), (7.4, ext_pos + sign * 0.02, 2.55)], 0.06, "tile_cold", mat_key="metal", bevel_res=1, res_u=4))
        else:
            parts.append(make_tube(f"ext_pipe_{side}", [(ext_pos + sign * 0.02, -7.4, 2.55), (ext_pos + sign * 0.02, 7.4, 2.55)], 0.06, "tile_cold", mat_key="metal", bevel_res=1, res_u=4))


def _build_floor_slab(floor_parts: list, rock_parts: list, tone: str = "tile_cold_light",
                      trim: str = "tile_cold_dark", underside_seed: int = 10):
    """Build standard 16x16m floor with top flush at Z=0.0 and sculpted multi-cluster cliff underside."""
    floor_parts.append(make_box("floor_slab", (16.0, 16.0, 0.50), (0.0, 0.0, -0.25), tone, bevel=0.02))
    floor_parts.append(make_box("floor_rim", (15.4, 15.4, 0.42), (0.0, 0.0, -0.64), trim, bevel=0.03))
    rock_parts.extend(make_rock_underside("mod_under", 6.3, 6.3, 4.4, (0.0, 0.0), seed=underside_seed,
                                          tone_main="terracotta", tone_dark="terracotta_dark", ring_count=6, include_pipes=True))


def _build_torn_skylight_trusses(roof_parts: list, x0: float, x1: float, y0: float, y1: float,
                                 z_roof: float = 5.16, prefix: str = "sky"):
    """Add jagged torn roof flaps, exposed steel lattice trusses & dangling wires around a skylight bay."""
    # Jagged torn sheet metal flaps overhanging unevenly into opening
    roof_parts.append(make_prism(f"{prefix}_flap_w", [(x0 - 0.3, y0 + 0.4), (x0 + 0.85, y0 + 0.9), (x0 + 0.55, y1 - 0.6), (x0 - 0.3, y1 - 0.3)], z_roof - 0.04, z_roof + 0.06, "mint_dark", bevel=0.012, rot=(0.0, math.radians(-26), 0.05)))
    roof_parts.append(make_prism(f"{prefix}_flap_e", [(x1 + 0.3, y0 + 0.5), (x1 - 0.95, y0 + 1.1), (x1 - 0.45, y1 - 0.8), (x1 + 0.3, y1 - 0.4)], z_roof - 0.04, z_roof + 0.06, "mint_dark", bevel=0.012, rot=(0.0, math.radians(30), -0.06)))
    roof_parts.append(make_prism(f"{prefix}_flap_n", [(x0 + 0.6, y1 + 0.3), (x1 - 0.8, y1 + 0.3), (x1 - 1.2, y1 - 0.75), (x0 + 1.1, y1 - 0.55)], z_roof - 0.04, z_roof + 0.06, "tile_cold", bevel=0.012, rot=(math.radians(22), 0.0, 0.0)))
    # Exposed cross-braced steel lattice girder spanning the skylight
    ym = (y0 + y1) * 0.5
    roof_parts.append(make_tube(f"{prefix}_truss_top", [(x0 - 0.2, ym, z_roof + 0.20), (x1 + 0.2, ym, z_roof + 0.20)], 0.055, "tile_cold", mat_key="metal", bevel_res=1, res_u=4))
    roof_parts.append(make_tube(f"{prefix}_truss_bot", [(x0 - 0.2, ym, z_roof - 0.28), (x1 + 0.2, ym, z_roof - 0.28)], 0.055, "tile_cold", mat_key="metal", bevel_res=1, res_u=4))
    n_zig = 6
    zig_pts = []
    for i in range(n_zig + 1):
        zx = x0 + (x1 - x0) * (i / n_zig)
        zz = z_roof + (0.20 if i % 2 == 0 else -0.28)
        zig_pts.append((zx, ym, zz))
    roof_parts.append(make_tube(f"{prefix}_truss_zig", zig_pts, 0.032, "tile_cold_dark", mat_key="metal", bevel_res=1, res_u=4))
    # Dangling severed conduit wires & twisted rebar
    roof_parts.append(make_tube(f"{prefix}_wire1", [(x0 + 0.5, y0 + 0.7, z_roof), (x0 + 0.7, y0 + 0.9, z_roof - 0.85), (x0 + 0.6, y0 + 1.0, z_roof - 1.35)], 0.025, "coral", bevel_res=1, res_u=4))
    roof_parts.append(make_tube(f"{prefix}_wire2", [(x1 - 0.6, y1 - 0.8, z_roof), (x1 - 0.8, y1 - 0.6, z_roof - 0.95)], 0.025, "amber", bevel_res=1, res_u=4))


def _build_rooftop_hvac(parts: list, loc, rot_z: float = 0.0, prefix: str = "hvac"):
    """Build a chunky Stylized Toy rooftop AC unit with fan grille & elbow duct."""
    x, y, z = loc
    parts.append(make_box(f"{prefix}_pad", (1.65, 1.35, 0.16), (x, y, z + 0.08), "tile_cold_dark", bevel=0.02, rot=(0, 0, rot_z)))
    parts.append(make_box(f"{prefix}_body", (1.48, 1.16, 0.84), (x, y, z + 0.56), "cream_dark", bevel=0.03, rot=(0, 0, rot_z)))
    parts.append(make_cyl(f"{prefix}_shroud", 0.42, 0.16, (x - 0.25, y, z + 1.04), "tile_cold", mat_key="metal", vertices=14, bevel=0.015))
    parts.append(make_cyl(f"{prefix}_hub", 0.16, 0.20, (x - 0.25, y, z + 1.05), "coral", vertices=10, bevel=0.01))
    parts.append(make_tube(f"{prefix}_duct", [(x + 0.65, y, z + 0.62), (x + 1.15, y, z + 0.62), (x + 1.25, y, z + 0.02)], 0.18, "tile_cold", mat_key="metal", bevel_res=1, res_u=4))


def _build_connectors(directions):
    specs = {
        "North": ((0.0, HALF, 0.0), 0.0),
        "South": ((0.0, -HALF, 0.0), math.pi),
        "East": ((HALF, 0.0, 0.0), -math.pi * 0.5),
        "West": ((-HALF, 0.0, 0.0), math.pi * 0.5),
    }
    return [add_connector_empty(f"Connector_{d}", specs[d][0], specs[d][1]) for d in directions]


def _build_gondola(prefix: str, cx: float, cy: float, length: float, rot_z: float,
                   parts: list, has_goods: bool = True, tilt_x: float = 0.0, z_off: float = 0.0):
    """Build a chunky chamfered supermarket gondola shelf unit."""
    ca, sa = math.cos(rot_z), math.sin(rot_z)

    def xform(lx, ly, lz):
        ty = ly * math.cos(tilt_x) - lz * math.sin(tilt_x)
        tz = ly * math.sin(tilt_x) + lz * math.cos(tilt_x)
        return (cx + lx * ca - ty * sa, cy + lx * sa + ty * ca, tz + z_off)

    parts.append(make_box(f"{prefix}_base", (1.25, length, 0.22), xform(0, 0, 0.11), "tile_cold_dark", bevel=0.02, rot=(tilt_x, 0.0, rot_z)))
    parts.append(make_box(f"{prefix}_spine", (0.14, length - 0.1, 2.05), xform(0, 0, 1.15), "cream_dark", bevel=0.015, rot=(tilt_x, 0.0, rot_z)))
    for end_s in (-1, 1):
        parts.append(make_box(f"{prefix}_end_{end_s}", (1.26, 0.18, 2.20), xform(0, end_s * (length * 0.5 - 0.09), 1.10), "red_promo", bevel=0.02, rot=(tilt_x, 0.0, rot_z)))

    for tier, sz in enumerate([0.62, 1.24, 1.86]):
        parts.append(make_box(f"{prefix}_shelf_{tier}", (1.16, length - 0.24, 0.08), xform(0, 0, sz), "cream", bevel=0.012, rot=(tilt_x, 0.0, rot_z)))
        for side_s in (-1, 1):
            parts.append(make_box(f"{prefix}_rail_{tier}_{side_s}", (0.04, length - 0.26, 0.06), xform(side_s * 0.58, 0, sz), "yellow_market", bevel=0.006, rot=(tilt_x, 0.0, rot_z)))
        if has_goods:
            n_items = max(3, int(length * 1.4))
            for idx in range(n_items):
                gy = -length * 0.40 + idx * (length * 0.80 / max(n_items - 1, 1))
                side_s = -1 if idx % 2 == 0 else 1
                gx = side_s * 0.30
                tone = ("mint", "red_promo", "yellow_market", "coral")[idx % 4]
                if idx % 3 == 0:
                    parts.append(make_cyl(f"{prefix}_can_{tier}_{idx}", 0.10, 0.26, xform(gx, gy, sz + 0.17), tone, vertices=10, bevel=0.008, rot=(tilt_x, 0.0, rot_z)))
                else:
                    parts.append(make_box(f"{prefix}_box_{tier}_{idx}", (0.20, 0.26, 0.30), xform(gx, gy, sz + 0.19), tone, bevel=0.012, rot=(tilt_x, 0.0, rot_z)))


def _build_shopping_cart(prefix: str, loc, rot_z: float, parts: list):
    x, y, z = loc
    ca, sa = math.cos(rot_z), math.sin(rot_z)

    def wp(lx, ly, lz):
        return (x + lx * ca - ly * sa, y + lx * sa + ly * ca, z + lz)

    parts.append(make_box(f"{prefix}_frame", (0.58, 0.88, 0.08), wp(0, 0, 0.20), "tile_cold", mat_key="metal", bevel=0.012, rot=(0, 0, rot_z)))
    parts.append(make_box(f"{prefix}_basket", (0.56, 0.78, 0.44), wp(0, 0.04, 0.64), "tile_cold_light", mat_key="metal", bevel=0.02, rot=(0, 0, rot_z)))
    parts.append(make_box(f"{prefix}_handle", (0.62, 0.08, 0.08), wp(0, -0.44, 0.96), "red_promo", bevel=0.015, rot=(0, 0, rot_z)))
    for wx in (-0.24, 0.24):
        for wy in (-0.34, 0.34):
            parts.append(make_cyl(f"{prefix}_w_{wx}_{wy}", 0.08, 0.06, wp(wx, wy, 0.08), "tile_cold_dark", vertices=10, bevel=0.008, rot=(0.0, math.radians(90), rot_z)))


def build_module_01_parking_lot():
    """assets/models/module_01_parking_lot.glb — Parking lot, toppled booth, ATACAREJO PLANAR marquee."""
    clear_scene()
    floor_parts, rock_parts, wall_parts, sign_parts, prop_parts = [], [], [], [], []

    _build_floor_slab(floor_parts, rock_parts, tone="tile_cold_dark", trim="tile_cold", underside_seed=101)
    # Raised sidewalk apron in front of North store facade + perimeter curbs
    floor_parts.append(make_box("sidewalk", (15.8, 1.8, 0.14), (0.0, 6.7, 0.07), "cream_dark", bevel=0.025))
    for cx in (-5.5, 5.5):
        floor_parts.append(make_box(f"curb_s_{cx}", (4.6, 0.36, 0.24), (cx, -7.82, 0.12), "tile_cold", bevel=0.02))
    for cy in (-5.2, 4.4):
        floor_parts.append(make_box(f"curb_w_{cy}", (0.36, 4.6, 0.24), (-7.82, cy, 0.12), "tile_cold", bevel=0.02))
        floor_parts.append(make_box(f"curb_e_{cy}", (0.36, 4.6, 0.24), (7.82, cy, 0.12), "tile_cold", bevel=0.02))

    # Painted parking lines, concrete wheel stops & landing circle
    for sx in (-6.2, -3.8):
        for sy in (-3.2, -0.4, 2.4):
            floor_parts.append(make_box(f"pstripe_w_{sx}_{sy}", (2.2, 0.14, 0.02), (sx, sy, 0.01), "cream_light", bevel=0.004))
    for sy in (-3.2, -0.4, 2.4):
        floor_parts.append(make_box(f"pstripe_e_{sy}", (2.2, 0.14, 0.02), (5.2, sy, 0.01), "cream_light", bevel=0.004))
        floor_parts.append(make_box(f"wheelstop_e_{sy}", (0.24, 1.35, 0.14), (6.55, sy + 1.1, 0.07), "yellow_market", bevel=0.015))
    floor_parts.append(make_cyl("pad_ring", 2.5, 0.02, (0.0, -2.0, 0.01), "yellow_market", vertices=24, bevel=0.004))
    floor_parts.append(make_cyl("pad_inner", 2.1, 0.024, (0.0, -2.0, 0.012), "tile_cold_dark", vertices=24, bevel=0.004))

    # Architectural North Facade + windows + sidewalk bollards
    _build_architectural_wall("North", True, wall_parts, wall_tone="mint", trim_tone="yellow_market")
    for wx in (-5.2, 5.2):
        wall_parts.append(make_box(f"win_fr_{wx}", (3.4, 0.18, 2.1), (wx, 7.38, 2.18), "cream_light", bevel=0.02))
        wall_parts.append(make_box(f"win_gl_{wx}", (3.0, 0.08, 1.75), (wx, 7.33, 2.18), "indigo_dark", mat_key="glass", bevel=0.008))
    for bx in (-2.5, 2.5):
        prop_parts.append(make_cyl(f"bollard_ent_{bx}", 0.14, 0.90, (bx, 6.0, 0.52), "yellow_market", vertices=10, bevel=0.015))
        prop_parts.append(make_cyl(f"bollard_top_{bx}", 0.15, 0.12, (bx, 6.0, 0.98), "red_promo", vertices=10, bevel=0.01))

    # Torn red/cream striped awning & Giant "ATACAREJO PLANAR" rooftop marquee sign
    for i in range(9):
        ax = -6.4 + i * 1.6
        if abs(ax) < 1.2:
            continue
        tone = "red_promo" if i % 2 == 0 else "cream_light"
        tilt = 0.25 if i == 6 else 0.0
        sign_parts.append(make_box(f"awning_{i}", (1.52, 1.45, 0.12), (ax, 6.80, 3.95), tone, bevel=0.015, rot=(math.radians(22), tilt, 0.0)))
    sign_parts.append(make_box("sign_back", (11.6, 0.36, 2.1), (0.0, 7.55, 6.80), "yellow_market", bevel=0.03))
    sign_parts.append(make_box("sign_face", (11.1, 0.38, 1.75), (0.0, 7.52, 6.80), "red_promo", bevel=0.025))
    for sx in (-4.4, 0.0, 4.4):
        sign_parts.append(make_box(f"sign_strut_{sx}", (0.30, 0.30, 1.2), (sx, 7.60, 5.75), "tile_cold_dark", mat_key="metal", bevel=0.015))
    sign_parts.append(make_3d_text("sign_txt_1", "ATACAREJO", size=0.68, depth=0.14, loc=(0.0, 7.31, 7.17), rot=(math.radians(90), 0.0, 0.0), tone="cream_light", bevel=0.004))
    sign_parts.append(make_3d_text("sign_txt_2", "PLANAR", size=0.62, depth=0.14, loc=(0.0, 7.31, 6.43), rot=(math.radians(90), 0.0, 0.0), tone="yellow_market_light", bevel=0.004))

    # Toppled Security Booth (guarita tombada) & barrier gate
    bx, by = -4.8, 2.4
    prop_parts.append(make_box("booth_body", (1.8, 1.8, 2.3), (bx, by, 0.92), "mint_dark", bevel=0.03, rot=(math.radians(78), math.radians(12), math.radians(-24))))
    prop_parts.append(make_box("booth_roof", (2.1, 2.1, 0.24), (bx - 0.95, by + 0.35, 1.15), "red_promo", bevel=0.025, rot=(math.radians(78), math.radians(12), math.radians(-24))))
    prop_parts.append(make_box("booth_win", (1.2, 0.12, 0.95), (bx + 0.15, by - 0.55, 1.25), "indigo_dark", mat_key="glass", bevel=0.01, rot=(math.radians(78), math.radians(12), math.radians(-24))))
    prop_parts.append(make_box("barrier_box", (0.45, 0.45, 0.95), (-4.0, -0.4, 0.475), "yellow_market", bevel=0.02))
    for si in range(5):
        tone = "red_promo" if si % 2 == 0 else "cream_light"
        prop_parts.append(make_box(f"barrier_arm_{si}", (0.55, 0.12, 0.14), (-3.5 + si * 0.54, -0.4, 0.85 - si * 0.08), tone, bevel=0.01, rot=(0.0, math.radians(12), 0.0)))

    _build_shopping_cart("park_cart_1", (4.8, -1.8, 0.0), math.radians(28), prop_parts)
    prop_parts.append(make_box("park_pallet", (1.5, 1.3, 0.16), (5.2, 3.2, 0.08), "wood_honey", bevel=0.015))
    prop_parts.append(make_box("park_crate", (0.85, 0.85, 0.85), (5.1, 3.2, 0.58), "terracotta_light", bevel=0.02, rot=(0, 0, 0.2)))
    prop_parts.append(make_cyl("lamp_pole", 0.12, 4.6, (6.4, -5.6, 2.3), "tile_cold_dark", mat_key="metal", vertices=10, bevel=0.01, rot=(0.0, math.radians(-8), 0.0)))
    prop_parts.append(make_box("lamp_arm", (1.2, 0.16, 0.14), (5.5, -5.6, 4.55), "tile_cold_dark", mat_key="metal", bevel=0.012))
    prop_parts.append(make_box("lamp_head", (0.55, 0.32, 0.14), (5.1, -5.6, 4.46), "amber_light", mat_key="emissive_warm", bevel=0.01))

    objs = pack_into_submeshes([
        ("FloorAndCurbs", floor_parts),
        ("CliffUnderside", rock_parts),
        ("NorthFacadeWall", wall_parts),
        ("MarqueeSignAndAwning", sign_parts),
        ("ParkingLotProps", prop_parts),
    ], max_single_tris=4200)
    objs.extend(_build_connectors(["North"]))
    return export_glb(objs, os.path.join(MODELS_DIR, "module_01_parking_lot.glb"), max_tris=40000, max_single_mesh_tris=4500)


def build_module_02_entrance():
    """assets/models/module_02_entrance.glb — Retro mint/yellow entrance, broken sliding doors, torn awning."""
    clear_scene()
    floor_parts, rock_parts, wall_parts, roof_parts, prop_parts = [], [], [], [], []

    _build_floor_slab(floor_parts, rock_parts, tone="cream_dark", trim="tile_cold_dark", underside_seed=102)
    for ix in (-1.2, 1.2):
        for iy in range(-6, 7, 2):
            floor_parts.append(make_box(f"inlay_{ix}_{iy}", (0.9, 0.9, 0.02), (ix, iy * 1.0, 0.002), "mint_light", bevel=0.005))

    for side in ("North", "South", "East", "West"):
        _build_architectural_wall(side, True, wall_parts, wall_tone="mint", trim_tone="yellow_market")

    # Broken automatic sliding doors at South entrance (outside [-2, 2])
    prop_parts.append(make_box("door_header_box", (5.4, 0.45, 0.42), (0.0, -7.20, 3.68), "tile_cold_dark", mat_key="metal", bevel=0.02))
    prop_parts.append(make_box("door_leaf_l", (1.45, 0.12, 3.30), (-2.65, -7.26, 1.65), "mint_dark", bevel=0.015, rot=(0.0, 0.0, 0.06)))
    prop_parts.append(make_box("door_glass_l", (1.15, 0.06, 2.55), (-2.65, -7.26, 1.78), "mint_light", mat_key="glass", bevel=0.006, rot=(0.0, 0.0, 0.06)))
    prop_parts.append(make_box("door_leaf_r", (1.45, 0.12, 3.30), (2.75, -7.26, 1.65), "mint_dark", bevel=0.015, rot=(0.0, math.radians(-4), -0.10)))
    prop_parts.append(make_box("door_glass_r", (1.15, 0.06, 2.55), (2.75, -7.26, 1.78), "mint_light", mat_key="glass", bevel=0.006, rot=(0.0, math.radians(-4), -0.10)))

    # Torn striped awning flush within Y >= -8.0 (inner/outer canopy over South threshold)
    for i in range(9):
        ax = -6.4 + i * 1.6
        if i in (3, 5):
            continue
        tone = "red_promo" if i % 2 == 0 else "yellow_market"
        crooked = 0.28 if i == 4 else 0.0
        prop_parts.append(make_box(f"ent_awning_{i}", (1.50, 0.90, 0.12), (ax, -7.55, 4.10), tone, bevel=0.015, rot=(math.radians(-22), crooked, 0.0)))

    # Corner lobby props + checkout kiosks + promo bins + potted toy shrubs (central X/Y lanes clear!)
    for ti in range(3):
        prop_parts.append(make_cyl(f"turnstile_{ti}", 0.10, 1.05, (-5.8 + ti * 1.1, 4.4, 0.525), "tile_cold", mat_key="metal", vertices=10, bevel=0.01))
    prop_parts.append(make_box("turnstile_rail", (2.6, 0.14, 0.14), (-4.7, 4.4, 0.96), "red_promo", bevel=0.015))
    for bi in range(4):
        prop_parts.append(make_box(f"basket_{bi}", (0.55, 0.42, 0.24), (-6.2, 6.0, 0.12 + bi * 0.16), "red_promo", bevel=0.015, rot=(0, 0, 0.08 * bi)))

    # NE: SAC Desk + CRT + form stack
    prop_parts.append(make_box("sac_desk", (2.8, 1.1, 1.05), (5.0, 5.0, 0.525), "yellow_market", bevel=0.025, rot=(0, 0, math.radians(-35))))
    prop_parts.append(make_box("sac_top", (3.0, 1.25, 0.12), (5.0, 5.0, 1.08), "cream", bevel=0.02, rot=(0, 0, math.radians(-35))))
    prop_parts.append(make_box("sac_crt", (0.52, 0.48, 0.46), (4.8, 5.1, 1.36), "cream_dark", bevel=0.025, rot=(0, 0, math.radians(-35))))
    prop_parts.append(make_box("sac_screen", (0.40, 0.04, 0.30), (4.68, 4.90, 1.38), "mint_light", mat_key="emissive", bevel=0.008, rot=(0, 0, math.radians(-35))))

    # SW: Shopping cart corral + wooden pallet w/ boxes + potted planter
    _build_shopping_cart("ent_cart_1", (-5.8, -4.4, 0.0), math.radians(90), prop_parts)
    _build_shopping_cart("ent_cart_2", (-5.2, -5.6, 0.0), math.radians(78), prop_parts)
    prop_parts.append(make_box("ent_pallet", (1.4, 1.2, 0.14), (-3.8, -5.8, 0.07), "wood_honey", bevel=0.015))
    prop_parts.append(make_box("ent_pbox1", (0.68, 0.68, 0.68), (-3.9, -5.8, 0.48), "terracotta_light", bevel=0.02, rot=(0, 0, 0.25)))
    prop_parts.append(make_box("ent_pbox2", (0.52, 0.52, 0.52), (-3.5, -5.7, 0.40), "yellow_market", bevel=0.02, rot=(0, 0, -0.3)))

    # SE: Circular promo dump-bin + stacked goods + express checkout kiosk
    prop_parts.append(make_cyl("promo_bin", 0.78, 0.92, (5.5, -5.4, 0.46), "red_promo", bevel=0.02, vertices=12))
    prop_parts.append(make_box("promo_banner", (1.05, 0.12, 1.15), (5.5, -5.4, 1.55), "yellow_market", bevel=0.02, rot=(0, 0, math.radians(-45))))
    prop_parts.append(make_box("kiosk_se", (1.9, 0.85, 0.92), (4.6, -3.5, 0.46), "mint_dark", bevel=0.02))
    prop_parts.append(make_box("kiosk_belt", (1.4, 0.55, 0.08), (4.5, -3.5, 0.94), "tile_cold_dark", bevel=0.01))
    prop_parts.append(make_box("kiosk_mon", (0.36, 0.28, 0.32), (5.2, -3.5, 1.12), "amber_light", mat_key="emissive", bevel=0.01))

    # Perimeter roof frame, corrugated eaves, torn skylight trusses & rooftop HVAC
    for rx in (-6.2, -2.5, 2.5, 6.2):
        roof_parts.append(make_box(f"rafter_x_{rx}", (0.38, 15.2, 0.35), (rx, 0.0, 5.05), "tile_cold_dark", bevel=0.02))
    for ly in (-4.5, 4.5):
        roof_parts.append(make_box(f"neon_{ly}", (4.2, 0.28, 0.12), (0.0, ly, 4.86), "cream_light", mat_key="emissive_warm", bevel=0.01))
    roof_parts.append(make_box("ent_roof_n", (15.6, 3.6, 0.24), (0.0, 6.0, 5.16), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("ent_roof_s", (15.6, 3.6, 0.24), (0.0, -6.0, 5.16), "tile_cold_dark", bevel=0.02))
    _build_torn_skylight_trusses(roof_parts, -4.6, 4.6, -4.0, 4.0, z_roof=5.16, prefix="ent_sky")
    _build_rooftop_hvac(roof_parts, (-4.5, 5.8, 5.28), prefix="ent_hvac1")
    _build_rooftop_hvac(roof_parts, (4.5, -5.8, 5.28), prefix="ent_hvac2")

    objs = pack_into_submeshes([
        ("FloorAndInlay", floor_parts),
        ("CliffUnderside", rock_parts),
        ("EntranceWalls", wall_parts),
        ("RoofAndHVAC", roof_parts),
        ("EntranceLobbyProps", prop_parts),
    ], max_single_tris=4200)
    objs.extend(_build_connectors(["South", "North", "East", "West"]))
    return export_glb(objs, os.path.join(MODELS_DIR, "module_02_entrance.glb"), max_tris=40000, max_single_mesh_tris=4500)


def build_module_03_aisle_a():
    """assets/models/module_03_aisle_a.glb — Gondolas, toppled shelf, torn skylight roof with trusses & HVAC."""
    clear_scene()
    floor_parts, rock_parts, wall_parts, roof_parts, prop_parts = [], [], [], [], []

    _build_floor_slab(floor_parts, rock_parts, tone="tile_cold_light", trim="tile_cold_dark", underside_seed=103)
    _build_architectural_wall("North", True, wall_parts)
    _build_architectural_wall("South", True, wall_parts)
    _build_architectural_wall("East", False, wall_parts)
    _build_architectural_wall("West", False, wall_parts)

    # West upright chamfered gondolas (2 spaced shelves leaving walkway) + East toppled shelf
    _build_gondola("aisle_a_west", -4.4, 2.2, 5.2, 0.0, prop_parts, has_goods=True)
    _build_gondola("aisle_a_sw", -4.4, -4.0, 4.4, 0.0, prop_parts, has_goods=True)
    _build_gondola("aisle_a_east_toppled", 4.3, -0.5, 7.2, math.radians(-12), prop_parts, has_goods=False, tilt_x=math.radians(52), z_off=0.55)
    # Wet-floor yellow A-frame sign + acid puddle + wooden pallet w/ stacked crates
    prop_parts.append(make_box("wet_sign_a", (0.48, 0.06, 0.72), (-1.4, -2.6, 0.35), "yellow_market", bevel=0.01, rot=(math.radians(16), 0, 0.3)))
    prop_parts.append(make_box("wet_sign_b", (0.48, 0.06, 0.72), (-1.5, -2.4, 0.35), "yellow_market", bevel=0.01, rot=(math.radians(-16), 0, 0.3)))
    prop_parts.append(make_cyl("acid_spill", 1.15, 0.025, (-0.5, -3.2, 0.012), "acid_green", mat_key="acid", vertices=14, bevel=0.008))
    prop_parts.append(make_box("aisle_pallet", (1.35, 1.2, 0.14), (4.8, 5.2, 0.07), "wood_honey", bevel=0.015))
    prop_parts.append(make_box("aisle_pcrate", (0.72, 0.72, 0.72), (4.8, 5.2, 0.50), "terracotta_light", bevel=0.02, rot=(0, 0, 0.2)))
    for idx, (px, py, pz, tone) in enumerate([
        (2.4, -2.2, 0.18, "red_promo"), (2.9, -1.3, 0.15, "yellow_market"),
        (2.2, 0.6, 0.16, "mint"), (3.1, 1.8, 0.20, "coral"),
        (2.6, 3.0, 0.15, "yellow_market"), (1.9, -0.8, 0.14, "red_promo"),
    ]):
        prop_parts.append(make_box(f"spill_box_{idx}", (0.34, 0.30, 0.30), (px, py, pz), tone, bevel=0.015, rot=(0.1 * idx, 0.2, 0.4 * idx)))
    for sx, side_sign in ((-6.85, 1), (6.85, -1)):
        prop_parts.append(make_box(f"wall_rack_{sx}", (0.65, 11.2, 2.25), (sx, 0.0, 1.125), "cream_dark", bevel=0.02))
        prop_parts.append(make_box(f"wall_rail_{sx}", (0.08, 11.0, 0.10), (sx + side_sign * 0.32, 0.0, 1.8), "red_promo", bevel=0.01))

    # Torn Roof Skylight for Crane Mode + jagged flaps + lattice trusses + HVAC
    roof_parts.append(make_box("roof_n", (16.0, 4.4, 0.32), (0.0, 5.8, 5.16), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("roof_s", (16.0, 4.4, 0.32), (0.0, -5.8, 5.16), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("roof_w", (4.6, 7.2, 0.32), (-5.7, 0.0, 5.16), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("roof_e", (4.6, 7.2, 0.32), (5.7, 0.0, 5.16), "tile_cold_dark", bevel=0.02))
    for rx in range(-7, 8, 2):
        roof_parts.append(make_box(f"cor_rib_n_{rx}", (0.28, 4.2, 0.12), (rx * 1.0, 5.8, 5.36), "tile_cold", bevel=0.012))
        roof_parts.append(make_box(f"cor_rib_s_{rx}", (0.28, 4.2, 0.12), (rx * 1.0, -5.8, 5.36), "tile_cold", bevel=0.012))
    _build_torn_skylight_trusses(roof_parts, -3.4, 3.4, -3.6, 3.6, z_roof=5.16, prefix="aislea_sky")
    _build_rooftop_hvac(roof_parts, (-5.4, -5.6, 5.32), prefix="a_hvac1")
    _build_rooftop_hvac(roof_parts, (5.4, 5.6, 5.32), prefix="a_hvac2")

    objs = pack_into_submeshes([
        ("FloorSlab", floor_parts),
        ("CliffUnderside", rock_parts),
        ("AisleAWalls", wall_parts),
        ("RoofSkylightAndHVAC", roof_parts),
        ("GondolasAndSpill", prop_parts),
    ], max_single_tris=4200)
    objs.extend(_build_connectors(["South", "North"]))
    return export_glb(objs, os.path.join(MODELS_DIR, "module_03_aisle_a.glb"), max_tris=40000, max_single_mesh_tris=4500)


def build_module_04_aisle_b():
    """assets/models/module_04_aisle_b.glb — L-shaped aisle with central promotional island & rooftop ducts."""
    clear_scene()
    floor_parts, rock_parts, wall_parts, roof_parts, prop_parts = [], [], [], [], []

    _build_floor_slab(floor_parts, rock_parts, tone="cream_dark", trim="tile_cold_dark", underside_seed=104)
    _build_architectural_wall("North", True, wall_parts)
    _build_architectural_wall("South", True, wall_parts)
    _build_architectural_wall("East", True, wall_parts)
    _build_architectural_wall("West", False, wall_parts)

    # West wall refrigerated coolers w/ handles & kickplates
    for cy in (-4.4, 0.0, 4.4):
        prop_parts.append(make_box(f"cooler_body_{cy}", (1.15, 3.8, 2.65), (-6.78, cy, 1.325), "cream", bevel=0.025))
        prop_parts.append(make_box(f"cooler_kick_{cy}", (1.22, 3.84, 0.26), (-6.78, cy, 0.13), "tile_cold_dark", bevel=0.015))
        prop_parts.append(make_box(f"cooler_glow_{cy}", (0.12, 3.3, 1.65), (-6.19, cy, 1.55), "mint_light", mat_key="emissive", bevel=0.01))
        prop_parts.append(make_box(f"cooler_glass_{cy}", (0.06, 3.3, 1.65), (-6.11, cy, 1.55), "mint_light", mat_key="glass", bevel=0.008))
        for hy in (cy - 0.65, cy + 0.65):
            prop_parts.append(make_cyl(f"cooler_handle_{cy}_{hy}", 0.03, 0.55, (-6.04, hy, 1.45), "gold_sky", mat_key="metal", vertices=8, bevel=0.005))

    # Central Promotional Island + secondary wooden produce crates & endcap bin
    ix, iy = -1.5, 0.0
    prop_parts.append(make_cyl("promo_tier1", 1.95, 0.36, (ix, iy, 0.18), "red_promo", vertices=8, bevel=0.02))
    prop_parts.append(make_cyl("promo_tier2", 1.35, 0.42, (ix, iy, 0.56), "yellow_market", vertices=8, bevel=0.02))
    prop_parts.append(make_cyl("promo_tier3", 0.78, 0.45, (ix, iy, 0.98), "red_promo", vertices=8, bevel=0.02))
    prop_parts.append(make_cyl("promo_pole", 0.10, 1.55, (ix, iy, 1.85), "gold_sky", mat_key="metal", vertices=10, bevel=0.01))
    prop_parts.append(make_cyl("promo_crown", 0.95, 0.28, (ix, iy, 2.68), "yellow_market_light", vertices=8, bevel=0.02))
    prop_parts.append(make_box("promo_banner_n", (1.65, 0.12, 0.58), (ix, iy, 2.70), "red_promo", bevel=0.015))
    for i in range(6):
        ang = i * (math.pi / 3.0)
        prop_parts.append(make_cyl(f"promo_can_{i}", 0.16, 0.34, (ix + 1.52 * math.cos(ang), iy + 1.52 * math.sin(ang), 0.53), ("mint", "yellow_market", "coral")[i % 3], vertices=10, bevel=0.01))
    # Produce bin & crates in SW/NW corners
    for px, py in [(-3.8, -4.6), (-3.8, 4.6)]:
        prop_parts.append(make_box(f"prod_bin_{py}", (1.35, 1.1, 0.78), (px, py, 0.39), "wood_honey", bevel=0.02))
        prop_parts.append(make_box(f"prod_box_{py}", (0.62, 0.55, 0.42), (px, py, 0.92), "terracotta_light", bevel=0.015, rot=(0, 0, 0.2)))

    _build_gondola("l_gondola_ne", 4.4, 4.4, 3.6, math.radians(90), prop_parts, has_goods=True)
    _build_gondola("l_gondola_se", 4.4, -4.4, 3.6, math.radians(90), prop_parts, has_goods=True)

    # Roof beams, ducts, torn skylight trusses & turbine vents
    for rx in (-5.2, 0.0, 5.2):
        roof_parts.append(make_box(f"b_rafter_{rx}", (0.36, 15.4, 0.32), (rx, 0.0, 5.14), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("b_duct", (0.85, 13.8, 0.55), (-3.2, 0.0, 4.65), "tile_cold", bevel=0.025))
    roof_parts.append(make_box("b_roof_w", (6.5, 15.6, 0.25), (-4.5, 0.0, 5.15), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("b_roof_e", (5.5, 15.6, 0.25), (5.0, 0.0, 5.15), "tile_cold_dark", bevel=0.02))
    _build_torn_skylight_trusses(roof_parts, -1.5, 2.5, -5.0, 5.0, z_roof=5.15, prefix="aisleb_sky")
    _build_rooftop_hvac(roof_parts, (-4.8, 4.6, 5.28), prefix="b_hvac")
    for vy in (-4.8, 4.8):
        roof_parts.append(make_cyl(f"turb_base_{vy}", 0.45, 0.28, (5.2, vy, 5.42), "tile_cold", mat_key="metal", vertices=12, bevel=0.015))
        roof_parts.append(make_cyl(f"turb_head_{vy}", 0.52, 0.36, (5.2, vy, 5.72), "tile_cold_light", mat_key="metal", vertices=12, bevel=0.02, radius2=0.30))

    objs = pack_into_submeshes([
        ("FloorSlab", floor_parts),
        ("CliffUnderside", rock_parts),
        ("AisleBWalls", wall_parts),
        ("RoofDuctsAndHVAC", roof_parts),
        ("PromoIslandAndCoolers", prop_parts),
    ], max_single_tris=4200)
    objs.extend(_build_connectors(["South", "East", "North"]))
    return export_glb(objs, os.path.join(MODELS_DIR, "module_04_aisle_b.glb"), max_tris=40000, max_single_mesh_tris=4500)


def build_module_05_aisle_c():
    """assets/models/module_05_aisle_c.glb — Broken vitrines, floor rift with footbridge, torn roof."""
    clear_scene()
    floor_parts, rock_parts, wall_parts, roof_parts, prop_parts = [], [], [], [], []

    floor_parts.append(make_box("floor_west", (8.5, 16.0, 0.50), (-3.75, 0.0, -0.25), "tile_cold_light", bevel=0.02))
    floor_parts.append(make_box("floor_en", (7.5, 5.4, 0.50), (4.25, 5.3, -0.25), "tile_cold_light", bevel=0.02))
    floor_parts.append(make_box("floor_es", (7.5, 5.4, 0.50), (4.25, -5.3, -0.25), "tile_cold_light", bevel=0.02))
    floor_parts.append(make_box("floor_ee", (2.5, 5.2, 0.50), (6.75, 0.0, -0.25), "tile_cold_light", bevel=0.02))
    floor_parts.append(make_box("rift_bed", (5.4, 5.6, 0.35), (3.0, 0.0, -1.75), "indigo_dark", bevel=0.02))
    for ci, (cx, cy, h) in enumerate([(1.8, -1.2, 1.1), (3.2, 0.9, 1.3), (4.4, -0.6, 0.95), (2.5, 1.4, 0.85)]):
        floor_parts.append(make_cyl(f"rift_crys_{ci}", 0.28, h, (cx, cy, -1.25), "indigo_light", mat_key="emissive", vertices=6, bevel=0.01, rot=(0.25 * (ci - 1), -0.2, 0.5 * ci), radius2=0.04))
    rock_parts.extend(make_rock_underside("c_under", 5.8, 5.8, 4.4, (0.0, 0.0), seed=105, tone_main="terracotta", tone_dark="terracotta_dark", ring_count=8, include_pipes=True))

    # Footbridge spanning the floor rift + caution guardrails & hazard cones around rift edge
    prop_parts.append(make_box("bridge_stringer_l", (0.20, 6.4, 0.26), (1.95, 0.0, -0.06), "tile_cold_dark", mat_key="metal", bevel=0.015))
    prop_parts.append(make_box("bridge_stringer_r", (0.20, 6.4, 0.26), (4.05, 0.0, -0.06), "tile_cold_dark", mat_key="metal", bevel=0.015))
    for pi in range(11):
        py = -2.8 + pi * 0.56
        tone = "wood_honey" if pi % 2 == 0 else "wood_honey_dark"
        prop_parts.append(make_box(f"bridge_plank_{pi}", (2.1, 0.44, 0.08), (3.0, py, 0.04), tone, bevel=0.012))
    for rx in (2.00, 4.00):
        for py in (-2.4, 0.0, 2.4):
            prop_parts.append(make_cyl(f"bpost_{rx}_{py}", 0.06, 0.95, (rx, py, 0.52), "yellow_market", vertices=8, bevel=0.008))
        prop_parts.append(make_box(f"brail_{rx}", (0.09, 5.2, 0.09), (rx, 0.0, 0.98), "yellow_market", bevel=0.01))
    # Rift perimeter safety barriers & hazard cones (West lip & East lip)
    prop_parts.append(make_box("rift_rail_w", (0.10, 4.8, 0.85), (0.35, 0.0, 0.425), "yellow_market", bevel=0.015))
    for cy in (-2.4, 2.4):
        prop_parts.append(make_cyl(f"rift_cone_{cy}", 0.20, 0.56, (0.25, cy, 0.28), "coral", vertices=12, bevel=0.01, radius2=0.04))
    # Jagged exposed rebar jutting from rift floor lip
    prop_parts.append(make_tube("rift_rebar1", [(0.5, -1.0, -0.18), (1.1, -0.9, -0.35), (1.3, -1.1, -0.52)], 0.035, "tile_cold", mat_key="metal"))
    prop_parts.append(make_tube("rift_rebar2", [(5.5, 1.1, -0.18), (4.9, 1.0, -0.32)], 0.035, "tile_cold", mat_key="metal"))
    # West-side intact stocked gondola + tilted crate
    _build_gondola("c_west_gondola", -4.6, -4.6, 3.2, 0.0, prop_parts, has_goods=True)
    prop_parts.append(make_box("c_crate", (0.72, 0.72, 0.72), (5.8, 1.2, 0.36), "wood_honey", bevel=0.02, rot=(0, 0, 0.35)))

    _build_architectural_wall("North", True, wall_parts)
    _build_architectural_wall("South", True, wall_parts)
    _build_architectural_wall("West", True, wall_parts)
    _build_architectural_wall("East", False, wall_parts)

    # Broken glass vitrines + fallen display cushions & glass debris
    for idx, (vx, vy, rz) in enumerate([(5.6, -5.0, 0.0), (5.6, 5.0, 0.0), (-4.6, 5.2, math.radians(90))]):
        prop_parts.append(make_box(f"vit_ped_{idx}", (1.6, 1.1, 0.85), (vx, vy, 0.425), "terracotta", bevel=0.02, rot=(0, 0, rz)))
        prop_parts.append(make_box(f"vit_top_{idx}", (1.7, 1.2, 0.10), (vx, vy, 0.88), "wood_honey", bevel=0.015, rot=(0, 0, rz)))
        prop_parts.append(make_box(f"vit_cush_{idx}", (0.85, 0.55, 0.12), (vx, vy, 0.98), "indigo", bevel=0.015, rot=(0, 0, rz + 0.12)))
        for px in (-0.72, 0.72):
            for py in (-0.48, 0.48):
                ca, sa = math.cos(rz), math.sin(rz)
                wx, wy = vx + px * ca - py * sa, vy + px * sa + py * ca
                prop_parts.append(make_cyl(f"vit_post_{idx}_{px}_{py}", 0.04, 1.05, (wx, wy, 1.42), "gold_sky", mat_key="metal", vertices=8, bevel=0.005))
        prop_parts.append(make_prism(f"vit_shard1_{idx}", [(-0.65, -0.42), (0.15, -0.42), (-0.2, 0.1), (-0.65, 0.35)], 0.92, 1.72, "mint_light", mat_key="glass", bevel=0.005, loc=(vx, vy, 0.0), rot=(0, 0, rz)))
        prop_parts.append(make_prism(f"vit_shard2_{idx}", [(0.20, 0.42), (0.65, 0.42), (0.65, -0.15)], 0.92, 1.55, "mint_light", mat_key="glass", bevel=0.005, loc=(vx, vy, 0.0), rot=(0, 0, rz)))

    # Torn Roof above the Rift + jagged flaps + lattice trusses + HVAC
    roof_parts.append(make_box("c_roof_w", (6.4, 15.6, 0.28), (-4.6, 0.0, 5.14), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("c_roof_n", (9.2, 4.6, 0.28), (3.2, 5.5, 5.14), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("c_roof_s", (9.2, 4.6, 0.28), (3.2, -5.5, 5.14), "tile_cold_dark", bevel=0.02))
    _build_torn_skylight_trusses(roof_parts, -1.4, 6.8, -3.2, 3.2, z_roof=5.14, prefix="aislec_sky")
    _build_rooftop_hvac(roof_parts, (-4.8, -4.8, 5.28), prefix="c_hvac")

    objs = pack_into_submeshes([
        ("FloorAndRift", floor_parts),
        ("CliffUnderside", rock_parts),
        ("AisleCWalls", wall_parts),
        ("TornRoofAndHVAC", roof_parts),
        ("FootbridgeAndVitrines", prop_parts),
    ], max_single_tris=4200)
    objs.extend(_build_connectors(["South", "North", "West"]))
    return export_glb(objs, os.path.join(MODELS_DIR, "module_05_aisle_c.glb"), max_tris=40000, max_single_mesh_tris=4500)


def build_all():
    results = {
        "module_01_parking_lot.glb": build_module_01_parking_lot(),
        "module_02_entrance.glb": build_module_02_entrance(),
        "module_03_aisle_a.glb": build_module_03_aisle_a(),
        "module_04_aisle_b.glb": build_module_04_aisle_b(),
        "module_05_aisle_c.glb": build_module_05_aisle_c(),
    }
    print("\n=== MODULES 1-5 SUMMARY ===")
    for name, tris in results.items():
        print(f"  {name}: {tris} tris")


if __name__ == "__main__":
    build_all()
