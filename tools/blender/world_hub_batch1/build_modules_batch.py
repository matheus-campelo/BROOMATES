"""Build and export the shell of Module 2, the market entrance. Modules 3 to 5 are
in tools/blender/market_aisles, which takes its walls, cliffs and torn roofs from here.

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
        for fu in (-2.17, 2.17):
            # 1 cm into the opening: the wall, its wainscot and its base all end at 2.0, and would flicker.
            box_oriented(f"dport_{side}_{fu}", 0.36, WALL_T + 0.22, DOOR_H + 0.45, fu, c_pos + sign * 0.04, (DOOR_H + 0.45) * 0.5, base_tone)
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
    # Jagged torn sheet metal, hanging into the opening. Each sheet turns around the edge that still holds
    # it to the roof: turned around the middle of the room, it would end up in the air or in a wall.
    def flap(side, edge, points, tone, rot):
        roof_parts.append(make_prism(f"{prefix}_flap_{side}", points, -0.04, 0.06, tone, bevel=0.012, loc=(*edge, z_roof), rot=rot))

    flap("w", (x0 - 0.3, y0), [(0, 0.4), (1.15, 0.9), (0.85, y1 - y0 - 0.6), (0, y1 - y0 - 0.3)], "mint_dark", (0, math.radians(26), 0))
    flap("e", (x1 + 0.3, y0), [(0, 0.5), (-1.25, 1.1), (-0.75, y1 - y0 - 0.8), (0, y1 - y0 - 0.4)], "mint_dark", (0, math.radians(-30), 0))
    flap("n", (x0, y1 + 0.3), [(0.6, 0), (x1 - x0 - 0.8, 0), (x1 - x0 - 1.2, -1.05), (1.1, -0.85)], "tile_cold", (math.radians(22), 0, 0))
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


def build_module_02_entrance():
    """assets/models/module_02_entrance.glb: the shell of the entrance. What stands in it comes from
    tools/blender/market_final/entrance.py."""
    clear_scene()
    floor_parts, rock_parts, wall_parts, roof_parts = [], [], [], []

    _build_floor_slab(floor_parts, rock_parts, tone="cream_dark", trim="tile_cold_dark", underside_seed=102)
    for side in ("North", "South", "East", "West"):
        _build_architectural_wall(side, True, wall_parts, wall_tone="mint", trim_tone="yellow_market")

    # Perimeter roof frame, corrugated eaves, torn skylight trusses & rooftop HVAC
    for rx in (-6.2, -2.5, 2.5, 6.2):
        roof_parts.append(make_box(f"rafter_x_{rx}", (0.38, 15.2, 0.35), (rx, 0.0, 5.05), "tile_cold_dark", bevel=0.02))
    for ly in (-4.5, 4.5):
        roof_parts.append(make_box(f"neon_{ly}", (4.2, 0.28, 0.12), (0.0, ly, 4.86), "cream_light", mat_key="emissive_warm", bevel=0.01))
    roof_parts.append(make_box("ent_roof_n", (15.6, 3.6, 0.24), (0.0, 6.0, 5.16), "tile_cold_dark", bevel=0.02))
    roof_parts.append(make_box("ent_roof_s", (15.6, 3.6, 0.24), (0.0, -6.0, 5.16), "tile_cold_dark", bevel=0.02))
    _build_torn_skylight_trusses(roof_parts, -7.6, 7.6, -4.0, 4.0, z_roof=5.16, prefix="ent_sky")
    _build_rooftop_hvac(roof_parts, (-4.5, 5.8, 5.28), prefix="ent_hvac1")
    _build_rooftop_hvac(roof_parts, (4.5, -5.8, 5.28), prefix="ent_hvac2")

    objs = pack_into_submeshes([
        ("FloorAndInlay", floor_parts),
        ("CliffUnderside", rock_parts),
        ("EntranceWalls", wall_parts),
        ("RoofAndHVAC", roof_parts),
    ], max_single_tris=4200)
    objs.extend(_build_connectors(["South", "North", "East", "West"]))
    return export_glb(objs, os.path.join(MODELS_DIR, "module_02_entrance.glb"), max_tris=40000, max_single_mesh_tris=4500)


if __name__ == "__main__":
    build_module_02_entrance()
