"""Build and export the overhauled Hub Island & 5 Diegetic Guild Terminals (6 GLBs).

Every individual mesh object is packed <= 4,200 tris (<= 4,500 cap for tests/perf_check.gd).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from mesh_kit import (
    clear_scene,
    export_glb,
    make_3d_text,
    make_arch,
    make_box,
    make_curved_branch,
    make_cyl,
    make_faceted_cliff,
    make_metaball_cluster,
    make_prism,
    make_rock_underside,
    make_sphere,
    make_tube,
    pack_into_submeshes,
)

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")


def _build_lantern(prefix: str, loc, parts: list):
    """Add a chunky post lantern with curved bracket and warm emissive core."""
    x, y, z = loc
    parts.append(make_cyl(f"{prefix}_base", 0.24, 0.24, (x, y, z + 0.12), "terracotta_dark", vertices=10, bevel=0.02))
    parts.append(make_cyl(f"{prefix}_post", 0.10, 2.25, (x, y, z + 1.15), "wood_honey_dark", vertices=10, bevel=0.01))
    parts.append(make_tube(f"{prefix}_arm", [(x, y, z + 2.10), (x, y + 0.18, z + 2.34), (x, y + 0.42, z + 2.24)], 0.045, "gold_sky", mat_key="metal", bevel_res=1, res_u=4))
    parts.append(make_cyl(f"{prefix}_cap", 0.24, 0.14, (x, y + 0.42, z + 2.08), "terracotta", vertices=8, bevel=0.01, radius2=0.05))
    parts.append(make_cyl(f"{prefix}_glow", 0.14, 0.24, (x, y + 0.42, z + 1.90), "amber_light", mat_key="emissive_warm", vertices=8, bevel=0.01))
    parts.append(make_cyl(f"{prefix}_bot", 0.16, 0.08, (x, y + 0.42, z + 1.75), "terracotta_dark", vertices=8, bevel=0.01))


def _build_sculpted_tree(prefix: str, loc, scale: float, parts: list, seed_off: int = 0):
    """Add a charming curved toy tree with roots and unified metaball canopy."""
    x, y, z = loc
    s = scale
    # Curved trunk
    trunk_pts = [
        (x, y, z - 0.05, 0.28 * s),
        (x + 0.06 * s, y - 0.04 * s, z + 0.7 * s, 0.21 * s),
        (x - 0.05 * s, y + 0.05 * s, z + 1.5 * s, 0.16 * s),
        (x + 0.02 * s, y + 0.02 * s, z + 2.1 * s, 0.10 * s),
    ]
    parts.append(make_curved_branch(f"{prefix}_trunk", trunk_pts, "wood_honey_dark", bevel_res=2, res_u=4))
    # Flared roots
    for ri in range(3):
        ang = ri * (2.0 * math.pi / 3.0) + seed_off
        ca, sa = math.cos(ang), math.sin(ang)
        r_pts = [
            (x + 0.14 * s * ca, y + 0.14 * s * sa, z + 0.28 * s, 0.11 * s),
            (x + 0.36 * s * ca, y + 0.36 * s * sa, z + 0.04 * s, 0.06 * s),
        ]
        parts.append(make_curved_branch(f"{prefix}_root_{ri}", r_pts, "wood_honey_dark", bevel_res=1, res_u=3))

    # Unified metaball leafy canopy (zero snowman sphere seams!)
    lobes = [
        (x, y, z + 2.45 * s, 0.95 * s, 1.15, 1.10, 0.90),
        (x + 0.65 * s, y - 0.35 * s, z + 2.15 * s, 0.68 * s, 1.0, 1.0, 0.85),
        (x - 0.60 * s, y + 0.40 * s, z + 2.30 * s, 0.72 * s, 1.0, 1.0, 0.88),
        (x + 0.15 * s, y + 0.55 * s, z + 2.85 * s, 0.60 * s, 1.0, 1.0, 0.90),
    ]
    parts.append(make_metaball_cluster(f"{prefix}_canopy", lobes, resolution=0.22 * s, target_tris=750, tone="mint"))


def build_hub_dock_island():
    """assets/models/hub_dock_island.glb — Overhauled Floating Guild Hub Island."""
    clear_scene()
    terrain_parts = []
    rock_parts = []
    dock_parts = []
    arch_parts = []
    arena_parts = []
    foliage_parts = []
    prop_parts = []

    # 1. Main Plaza & Island Deck (thick stepped beveled rim down to Z=-1.05 so it feels chunky!)
    terrain_parts.append(make_cyl("plaza_grass", 13.9, 0.72, (0.0, 0.0, -0.35), "mint_dark", vertices=28, bevel=0.08, segments=2))
    terrain_parts.append(make_cyl("plaza_stone", 10.6, 0.28, (0.0, -0.4, -0.135), "cream_dark", vertices=24, bevel=0.03, segments=2))
    terrain_parts.append(make_cyl("plaza_rim_upper", 14.25, 0.56, (0.0, 0.0, -0.58), "terracotta", vertices=28, bevel=0.06, segments=2))
    terrain_parts.append(make_cyl("plaza_rim_lower", 13.45, 0.58, (0.0, 0.0, -0.96), "terracotta_dark", vertices=24, bevel=0.06, segments=2, radius2=14.10))
    # Stone retaining buttress blocks around perimeter rim
    for bi in range(12):
        ang = bi * (2.0 * math.pi / 12.0) + 0.15
        if abs(ang - math.pi * 0.5) < 0.35:
            continue  # leave North pier opening clear
        bx, by = 13.7 * math.cos(ang), 13.7 * math.sin(ang)
        terrain_parts.append(make_box(f"rim_buttress_{bi}", (0.75, 0.95, 0.85), (bx, by, -0.52), "terracotta_light", bevel=0.04, rot=(0.0, 0.0, ang)))
    # Cobblestone pathway stones connecting pier, plaza, and mini-arena
    for pi, py in enumerate([-3.2, -1.8, 7.2]):
        terrain_parts.append(make_box(f"cobble_{pi}", (2.6, 1.1, 0.04), (0.0, py, 0.005), "cream", bevel=0.015))

    # Sculpted multi-clustered floating cliff underside + 3 faceted satellite islets
    rock_parts.extend(make_rock_underside("hub_under", 12.4, 12.4, 7.2, (0.0, 0.0), seed=42,
                                          tone_main="terracotta", tone_dark="terracotta_dark", ring_count=7, include_pipes=True))
    for idx, (sx, sy, sz, rad) in enumerate([(-16.5, 8.5, -1.6, 2.3), (16.2, 9.4, -1.3, 2.1), (15.8, -10.2, -2.0, 2.5)]):
        rock_parts.append(make_cyl(f"sat_top_{idx}", rad, 0.36, (sx, sy, sz), "mint_dark", vertices=12, bevel=0.04))
        rock_parts.append(make_faceted_cliff(f"sat_cliff_{idx}", rad * 0.95, rad * 0.90, 2.8, (sx, sy, sz - 1.4), seed=300 + idx, tone="terracotta_dark", subdivs=1, taper=0.2))

    # 2. Landing Pad at (0, +3.2, 0.01)
    pad_x, pad_y = 0.0, 3.2
    dock_parts.append(make_cyl("landing_pad_disc", 3.6, 0.06, (pad_x, pad_y, 0.02), "tile_cold_dark", vertices=24, bevel=0.015))
    dock_parts.append(make_cyl("landing_pad_inner", 2.9, 0.07, (pad_x, pad_y, 0.022), "gold_sky", vertices=24, bevel=0.01))
    dock_parts.append(make_cyl("landing_pad_center", 2.45, 0.075, (pad_x, pad_y, 0.024), "tile_cold", vertices=24, bevel=0.01))
    for ci, cy in enumerate([pad_y - 0.6, pad_y + 0.6]):
        pts = [(-0.9, cy - 0.3), (0.0, cy + 0.5), (0.9, cy - 0.3), (0.55, cy - 0.45), (0.0, cy + 0.05), (-0.55, cy - 0.45)]
        dock_parts.append(make_prism(f"landing_chev_{ci}", pts, 0.04, 0.08, "cream_light", bevel=0.008))

    # 3. Honey-Wood Takeoff Pier extending North (+Y: Y=7.5 to Y=16.5)
    for i in range(16):
        py = 7.6 + i * 0.56
        tone = "wood_honey" if i % 3 != 0 else "wood_honey_light"
        dock_parts.append(make_box(f"pier_plank_{i}", (5.6, 0.48, 0.22), (0.0, py, -0.09), tone, bevel=0.018))
    for sx in (-2.6, 2.6):
        dock_parts.append(make_box(f"pier_beam_{sx}", (0.36, 9.4, 0.34), (sx, 12.0, -0.22), "wood_honey_dark", bevel=0.02))
        # Sagging pier rope rails between stanchions
        dock_parts.append(make_tube(f"pier_rope_{sx}", [(sx, 8.6, 0.85), (sx, 10.4, 0.68), (sx, 12.2, 0.85), (sx, 13.9, 0.68), (sx, 15.6, 0.85)], 0.035, "cream_dark", bevel_res=1, res_u=4))
    for px in (-2.5, 2.5):
        for py in (9.0, 12.5, 15.6):
            dock_parts.append(make_cyl(f"piling_{px}_{py}", 0.24, 3.6, (px, py, -1.6), "wood_honey_dark", vertices=10, bevel=0.02))
    for bx, by in [(-2.45, 15.6), (2.45, 15.6), (-2.45, 12.2), (2.45, 12.2), (-2.45, 8.6), (2.45, 8.6)]:
        dock_parts.append(make_cyl(f"bollard_{bx}_{by}", 0.18, 0.90, (bx, by, 0.45), "wood_honey_dark", vertices=10, bevel=0.02))
        dock_parts.append(make_cyl(f"bollard_cap_{bx}_{by}", 0.23, 0.12, (bx, by, 0.92), "gold_sky", mat_key="metal", vertices=10, bevel=0.015))
    # Small dockside winch davit crane
    dock_parts.append(make_cyl("davit_post", 0.14, 2.2, (2.3, 14.2, 1.1), "tile_cold_dark", mat_key="metal", vertices=10, bevel=0.01))
    dock_parts.append(make_tube("davit_arm", [(2.3, 14.2, 2.0), (2.8, 14.9, 2.5), (3.1, 15.2, 2.2)], 0.08, "tile_cold_dark", mat_key="metal", bevel_res=1, res_u=4))

    # 4. Ornate Guild Arches
    arch_parts.append(make_arch("arch_pier_gate", span=6.4, height=4.9, thickness=0.65, depth=0.90, center=(0.0, 7.6, 0.0), tone="terracotta_light", bevel=0.025))
    arch_parts.append(make_box("arch_pier_keystone", (0.85, 1.04, 0.95), (0.0, 7.6, 4.60), "gold_sky", bevel=0.025))
    for sx in (-2.9, 2.9):
        arch_parts.append(make_box(f"arch_plinth_{sx}", (1.05, 1.15, 0.65), (sx, 7.6, 0.325), "terracotta_dark", bevel=0.025))
    arch_parts.append(make_arch("arch_west", span=4.8, height=4.1, thickness=0.55, depth=0.78, center=(-8.6, -0.5, 0.0), tone="terracotta", bevel=0.02, rot=(0.0, 0.0, math.radians(90))))
    arch_parts.append(make_arch("arch_east", span=4.8, height=4.1, thickness=0.55, depth=0.78, center=(8.6, -0.5, 0.0), tone="terracotta", bevel=0.02, rot=(0.0, 0.0, math.radians(90))))

    # 5. Mini-Arena (South testing pit at (0, -7.2, 0))
    ax, ay = 0.0, -7.2
    arena_parts.append(make_cyl("arena_floor", 4.1, 0.08, (ax, ay, 0.01), "wood_honey_light", vertices=8, bevel=0.015))
    arena_parts.append(make_cyl("arena_ring", 3.2, 0.09, (ax, ay, 0.018), "terracotta_light", vertices=16, bevel=0.01))
    arena_parts.append(make_cyl("arena_center_dot", 0.75, 0.10, (ax, ay, 0.022), "cream", vertices=16, bevel=0.01))
    for seg_idx in range(8):
        if seg_idx in (2, 6):
            continue
        ang = seg_idx * (math.pi / 4.0)
        rx = ax + 4.15 * math.cos(ang)
        ry = ay + 4.15 * math.sin(ang)
        arena_parts.append(make_box(f"arena_wall_{seg_idx}", (0.38, 2.75, 0.70), (rx, ry, 0.35), "wood_honey", bevel=0.025, rot=(0.0, 0.0, ang)))
        arena_parts.append(make_box(f"arena_cap_{seg_idx}", (0.46, 2.82, 0.14), (rx, ry, 0.72), "terracotta", bevel=0.02, rot=(0.0, 0.0, ang)))

    # 6. Sculpted Trees & Props
    _build_sculpted_tree("tree_nw", (-10.6, 5.8, 0.0), 1.15, foliage_parts, seed_off=0)
    _build_sculpted_tree("tree_ne", (10.8, 5.4, 0.0), 1.05, foliage_parts, seed_off=1)
    _build_sculpted_tree("tree_sw", (-10.2, -6.8, 0.0), 1.25, foliage_parts, seed_off=2)
    _build_sculpted_tree("tree_se", (10.5, -6.5, 0.0), 1.10, foliage_parts, seed_off=3)

    _build_lantern("pier_l", (-2.6, 15.8, 0.0), prop_parts)
    _build_lantern("pier_r", (2.6, 15.8, 0.0), prop_parts)
    _build_lantern("plaza_l1", (-4.8, 6.2, 0.0), prop_parts)
    _build_lantern("plaza_l2", (4.8, 6.2, 0.0), prop_parts)
    _build_lantern("plaza_l3", (-6.2, -3.5, 0.0), prop_parts)
    _build_lantern("plaza_l4", (6.2, -3.5, 0.0), prop_parts)

    # Practice mooring post, dummy & dockside cargo
    prop_parts.append(make_cyl("practice_mooring_post", 0.18, 1.4, (-2.6, -6.2, 0.70), "wood_honey_dark", vertices=12, bevel=0.02))
    prop_parts.append(make_cyl("practice_mooring_ring", 0.25, 0.12, (-2.6, -6.2, 1.15), "gold_sky", mat_key="metal", vertices=12, bevel=0.01))
    prop_parts.append(make_cyl("dummy_stand", 0.12, 1.3, (2.4, -7.8, 0.65), "wood_honey_dark", vertices=10, bevel=0.01))
    prop_parts.append(make_cyl("dummy_torso", 0.28, 0.65, (2.4, -7.8, 1.10), "cream_dark", vertices=12, bevel=0.02))
    prop_parts.append(make_sphere("dummy_head", 0.22, (2.4, -7.8, 1.62), "cream", u_seg=10, v_seg=8))
    prop_parts.append(make_cyl("dummy_hat", 0.30, 0.38, (2.4, -7.8, 1.94), "player_blue", vertices=12, bevel=0.01, radius2=0.03))
    prop_parts.append(make_box("dock_crate_1", (0.85, 0.85, 0.85), (-4.2, 8.8, 0.425), "wood_honey_light", bevel=0.025))
    prop_parts.append(make_box("dock_crate_2", (0.68, 0.68, 0.68), (-4.1, 8.9, 1.18), "terracotta_light", bevel=0.025, rot=(0.0, 0.0, 0.35)))
    prop_parts.append(make_cyl("dock_barrel_1", 0.38, 0.95, (4.0, 8.7, 0.475), "wood_honey", vertices=12, bevel=0.02))

    objs = pack_into_submeshes([
        ("IslandTerrain", terrain_parts),
        ("IslandCliffRocks", rock_parts),
        ("DockAndLandingPad", dock_parts),
        ("GuildArches", arch_parts),
        ("MiniArena", arena_parts),
        ("HubTrees", foliage_parts),
        ("HubLanternsAndProps", prop_parts),
    ], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "hub_dock_island.glb"), max_tris=40000, max_single_mesh_tris=4500)


def build_hub_guild_terminal():
    """assets/models/hub_guild_terminal.glb — A.R.C.A. bureaucracy counter with chunky CRT & stamp."""
    clear_scene()
    parts = []
    parts.append(make_box("plinth", (2.05, 1.05, 0.14), (0.0, 0.0, 0.07), "terracotta_dark", bevel=0.02))
    parts.append(make_box("counter_body", (1.92, 0.92, 0.86), (0.0, 0.0, 0.56), "wood_honey_dark", bevel=0.025))
    parts.append(make_box("front_trim", (1.66, 0.08, 0.62), (0.0, 0.47, 0.56), "wood_honey", bevel=0.02))
    parts.append(make_box("brass_plate", (0.72, 0.05, 0.24), (0.0, 0.52, 0.62), "gold_sky", mat_key="metal", bevel=0.01))
    parts.append(make_box("counter_top", (2.12, 1.08, 0.12), (0.0, 0.02, 1.03), "wood_honey_light", bevel=0.025))

    parts.append(make_cyl("post_l", 0.07, 1.15, (-0.90, -0.35, 1.65), "wood_honey_dark", vertices=10, bevel=0.01))
    parts.append(make_cyl("post_r", 0.07, 1.15, (0.90, -0.35, 1.65), "wood_honey_dark", vertices=10, bevel=0.01))
    parts.append(make_box("header_board", (2.05, 0.16, 0.38), (0.0, -0.35, 2.15), "terracotta", bevel=0.02))
    parts.append(make_box("header_trim", (2.12, 0.12, 0.44), (0.0, -0.37, 2.15), "gold_sky", mat_key="metal", bevel=0.015))
    parts.append(make_3d_text("arca_sign", "A.R.C.A.", size=0.22, depth=0.05, loc=(0.0, -0.26, 2.15), rot=(math.radians(90), 0.0, math.radians(180)), tone="cream_light", bevel=0.005))

    cx, cy, cz = -0.45, 0.0, 1.09
    parts.append(make_box("crt_base", (0.48, 0.44, 0.08), (cx, cy, cz + 0.04), "tile_cold_dark", bevel=0.015))
    parts.append(make_box("crt_casing", (0.64, 0.56, 0.54), (cx, cy, cz + 0.34), "cream", bevel=0.035, segments=2))
    parts.append(make_box("crt_rear", (0.44, 0.24, 0.38), (cx, cy - 0.30, cz + 0.34), "cream_dark", bevel=0.03))
    parts.append(make_box("crt_bezel", (0.52, 0.08, 0.40), (cx, cy + 0.27, cz + 0.36), "tile_cold_dark", bevel=0.015))
    parts.append(make_box("crt_screen", (0.44, 0.03, 0.32), (cx, cy + 0.31, cz + 0.36), "mint_light", mat_key="emissive", bevel=0.008))
    parts.append(make_box("crt_glass", (0.46, 0.02, 0.34), (cx, cy + 0.325, cz + 0.36), "mint_light", mat_key="glass", bevel=0.006))
    for ki, kz in enumerate([cz + 0.24, cz + 0.38]):
        parts.append(make_cyl(f"crt_knob_{ki}", 0.035, 0.05, (cx + 0.27, cy + 0.29, kz), "amber", mat_key="metal", vertices=10, bevel=0.005, rot=(math.radians(90), 0.0, 0.0)))

    sx, sy = 0.45, 0.16
    parts.append(make_box("ink_pad", (0.28, 0.22, 0.05), (sx - 0.28, sy + 0.10, cz + 0.025), "red_promo_dark", bevel=0.01))
    parts.append(make_box("stamp_base", (0.22, 0.16, 0.07), (sx + 0.06, sy, cz + 0.035), "wood_honey", bevel=0.012))
    parts.append(make_cyl("stamp_neck", 0.045, 0.10, (sx + 0.06, sy, cz + 0.12), "terracotta_dark", vertices=10, bevel=0.008))
    parts.append(make_sphere("stamp_knob", 0.075, (sx + 0.06, sy, cz + 0.20), "terracotta", u_seg=12, v_seg=8, scale=(1.0, 1.0, 1.25)))
    for fi in range(3):
        parts.append(make_box(f"form_{fi}", (0.30, 0.38, 0.025), (sx + 0.36, sy - 0.05, cz + 0.015 + fi * 0.026), "cream_light", bevel=0.005, rot=(0.0, 0.0, 0.08 * (fi - 1))))
    parts.append(make_cyl("bell_base", 0.09, 0.03, (0.05, 0.32, cz + 0.015), "wood_honey_dark", vertices=12, bevel=0.005))
    parts.append(make_sphere("bell_dome", 0.075, (0.05, 0.32, cz + 0.03), "gold_sky", mat_key="metal", u_seg=12, v_seg=8, scale=(1.0, 1.0, 0.75)))

    objs = pack_into_submeshes([("GuildTerminal", parts)], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "hub_guild_terminal.glb"), max_tris=5000, max_single_mesh_tris=4500)


def build_hub_arcane_scale():
    """assets/models/hub_arcane_scale.glb — Two-pan Arcane Balance Scale with synergy visor."""
    clear_scene()
    parts = []
    parts.append(make_cyl("pedestal_foot", 0.56, 0.18, (0.0, 0.0, 0.09), "terracotta_dark", vertices=8, bevel=0.02))
    parts.append(make_cyl("pedestal_body", 0.42, 0.78, (0.0, 0.0, 0.54), "wood_honey_dark", vertices=8, bevel=0.02))
    parts.append(make_cyl("pedestal_cap", 0.52, 0.14, (0.0, 0.0, 0.96), "wood_honey_light", vertices=8, bevel=0.02))
    parts.append(make_box("visor_housing", (0.56, 0.24, 0.42), (0.0, 0.24, 0.72), "indigo_dark", bevel=0.02))
    parts.append(make_box("visor_frame", (0.48, 0.06, 0.34), (0.0, 0.36, 0.72), "gold_sky", mat_key="metal", bevel=0.01))
    parts.append(make_box("visor_screen", (0.40, 0.03, 0.26), (0.0, 0.39, 0.72), "indigo_light", mat_key="emissive", bevel=0.006))
    for bi, bx in enumerate([-0.12, 0.0, 0.12]):
        tone = "mint_light" if bi == 1 else "amber_light"
        parts.append(make_box(f"synergy_bar_{bi}", (0.07, 0.03, 0.10 + bi * 0.03), (bx, 0.41, 0.71), tone, mat_key="emissive_warm", bevel=0.005))

    parts.append(make_cyl("scale_pillar", 0.09, 0.92, (0.0, 0.0, 1.48), "gold_sky", mat_key="metal", vertices=12, bevel=0.01, radius2=0.065))
    parts.append(make_sphere("scale_finial", 0.11, (0.0, 0.0, 2.02), "indigo_light", mat_key="emissive", u_seg=12, v_seg=8))
    parts.append(make_box("balance_beam", (1.38, 0.10, 0.10), (0.0, 0.0, 1.86), "gold_sky", mat_key="metal", bevel=0.015, rot=(0.0, math.radians(6.0), 0.0)))

    lx, lz = -0.64, 1.79
    for ang_deg in (0, 120, 240):
        a = math.radians(ang_deg)
        parts.append(make_tube(f"chain_l_{ang_deg}", [(lx, 0.0, lz), (lx + 0.22 * math.cos(a), 0.22 * math.sin(a), lz - 0.56)], 0.015, "gold_sky_dark", mat_key="metal"))
    parts.append(make_cyl("pan_l", 0.28, 0.07, (lx, 0.0, lz - 0.58), "gold_sky", mat_key="metal", vertices=16, bevel=0.012, radius2=0.22))
    parts.append(make_box("pan_book", (0.22, 0.26, 0.09), (lx, 0.0, lz - 0.50), "indigo", bevel=0.012, rot=(0.0, 0.0, 0.25)))

    rx, rz = 0.64, 1.93
    for ang_deg in (0, 120, 240):
        a = math.radians(ang_deg)
        parts.append(make_tube(f"chain_r_{ang_deg}", [(rx, 0.0, rz), (rx + 0.22 * math.cos(a), 0.22 * math.sin(a), rz - 0.56)], 0.015, "gold_sky_dark", mat_key="metal"))
    parts.append(make_cyl("pan_r", 0.28, 0.07, (rx, 0.0, rz - 0.58), "gold_sky", mat_key="metal", vertices=16, bevel=0.012, radius2=0.22))
    for wi in range(3):
        parts.append(make_cyl(f"coin_wt_{wi}", 0.09 - wi * 0.015, 0.06, (rx + (wi - 1) * 0.04, 0.0, rz - 0.51 + wi * 0.055), "amber_light", mat_key="metal", vertices=12, bevel=0.008))

    objs = pack_into_submeshes([("ArcaneScale", parts)], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "hub_arcane_scale.glb"), max_tris=5000, max_single_mesh_tris=4500)


def build_hub_star_map():
    """assets/models/hub_star_map.glb — Star Map console table with 3 route globes & displays."""
    clear_scene()
    parts = []
    parts.append(make_box("table_base", (2.10, 1.15, 0.14), (0.0, 0.0, 0.07), "terracotta_dark", bevel=0.02))
    for lx in (-0.85, 0.85):
        for ly in (-0.40, 0.40):
            parts.append(make_cyl(f"leg_{lx}_{ly}", 0.10, 0.78, (lx, ly, 0.48), "wood_honey_dark", vertices=10, bevel=0.015))
    parts.append(make_box("table_deck", (2.26, 1.32, 0.14), (0.0, 0.0, 0.88), "wood_honey", bevel=0.025))
    parts.append(make_box("map_surface", (1.96, 1.02, 0.04), (0.0, 0.02, 0.96), "indigo_dark", bevel=0.01))
    for cx in (-1.06, 1.06):
        for cy in (-0.59, 0.59):
            parts.append(make_box(f"corner_{cx}_{cy}", (0.16, 0.16, 0.16), (cx, cy, 0.88), "gold_sky", mat_key="metal", bevel=0.01))

    for idx, (gx, screen_tone, globe_tone) in enumerate([(-0.68, "mint_light", "mint"), (0.00, "amber_light", "amber"), (0.68, "coral_light", "indigo_light")]):
        parts.append(make_cyl(f"globe_stand_{idx}", 0.10, 0.20, (gx, -0.15, 1.06), "gold_sky", mat_key="metal", vertices=12, bevel=0.01))
        ring_pts = [(gx + 0.24 * math.cos(a), -0.15, 1.38 + 0.24 * math.sin(a)) for a in [i * math.pi / 8 for i in range(16)]]
        parts.append(make_tube(f"gimbal_{idx}", ring_pts, 0.022, "gold_sky", mat_key="metal", cyclic=True))
        parts.append(make_sphere(f"globe_{idx}", 0.16, (gx, -0.15, 1.38), globe_tone, mat_key="emissive", u_seg=12, v_seg=8))
        parts.append(make_box(f"route_housing_{idx}", (0.44, 0.12, 0.28), (gx, 0.30, 1.08), "wood_honey_dark", bevel=0.015, rot=(math.radians(-30), 0.0, 0.0)))
        parts.append(make_box(f"route_screen_{idx}", (0.36, 0.03, 0.20), (gx, 0.33, 1.11), screen_tone, mat_key="emissive", bevel=0.006, rot=(math.radians(-30), 0.0, 0.0)))

    parts.append(make_cyl("spyglass_body", 0.045, 0.38, (0.68, 0.45, 1.00), "gold_sky", mat_key="metal", vertices=12, bevel=0.008, rot=(math.radians(90), 0.0, math.radians(65)), radius2=0.03))
    objs = pack_into_submeshes([("StarMap", parts)], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "hub_star_map.glb"), max_tris=5000, max_single_mesh_tris=4500)


def build_hub_cosmetic_mirror():
    """assets/models/hub_cosmetic_mirror.glb — Standing cheval mirror + hat/beard coat rack."""
    clear_scene()
    parts = []
    parts.append(make_box("base_step", (1.88, 0.84, 0.09), (0.04, 0.0, 0.045), "wood_honey_dark", bevel=0.02))
    parts.append(make_box("rug_pad", (1.48, 0.62, 0.03), (0.04, 0.10, 0.10), "terracotta", bevel=0.012))

    mx = -0.34
    for sx in (-0.48, 0.48):
        parts.append(make_cyl(f"mirror_post_{sx}", 0.055, 1.92, (mx + sx, 0.0, 1.04), "wood_honey", vertices=10, bevel=0.01))
        parts.append(make_sphere(f"mirror_knob_{sx}", 0.075, (mx + sx, 0.0, 2.02), "gold_sky", mat_key="metal", u_seg=10, v_seg=8))
        parts.append(make_cyl(f"swivel_{sx}", 0.055, 0.08, (mx + sx, 0.0, 1.15), "gold_sky", mat_key="metal", vertices=10, bevel=0.008, rot=(0.0, math.radians(90), 0.0)))
    parts.append(make_box("mirror_frame", (0.86, 0.10, 1.56), (mx, 0.0, 1.18), "wood_honey_light", bevel=0.025))
    parts.append(make_box("mirror_back", (0.72, 0.04, 1.40), (mx, -0.04, 1.18), "wood_honey_dark", bevel=0.01))
    parts.append(make_box("mirror_glass", (0.72, 0.025, 1.40), (mx, 0.045, 1.18), "mint_light", mat_key="glass", bevel=0.005))
    parts.append(make_box("mirror_glint_1", (0.08, 0.01, 0.68), (mx - 0.14, 0.062, 1.42), "cream_light", mat_key="glass", bevel=0.003, rot=(0.0, math.radians(28), 0.0)))
    parts.append(make_box("mirror_glint_2", (0.04, 0.01, 0.45), (mx - 0.04, 0.062, 1.32), "cream_light", mat_key="glass", bevel=0.002, rot=(0.0, math.radians(28), 0.0)))

    rx = 0.64
    parts.append(make_cyl("rack_base", 0.24, 0.12, (rx, -0.02, 0.15), "wood_honey_dark", vertices=12, bevel=0.015))
    parts.append(make_cyl("rack_pole", 0.055, 1.75, (rx, -0.02, 1.04), "wood_honey", vertices=10, bevel=0.01, radius2=0.04))
    parts.append(make_sphere("rack_top", 0.075, (rx, -0.02, 1.94), "gold_sky", mat_key="metal", u_seg=10, v_seg=8))
    for i, ang_deg in enumerate((25, 145, 225, 315)):
        a = math.radians(ang_deg)
        px = rx + 0.16 * math.cos(a)
        py = -0.02 + 0.16 * math.sin(a)
        pz = 1.56 + (i % 2) * 0.16
        parts.append(make_tube(f"peg_{i}", [(rx, -0.02, pz - 0.06), (px, py, pz + 0.04)], 0.022, "gold_sky", mat_key="metal"))
    parts.append(make_cyl("sample_hat_brim", 0.22, 0.04, (rx + 0.16, 0.10, 1.66), "player_blue", vertices=14, bevel=0.008, rot=(0.35, 0.2, 0.0)))
    parts.append(make_cyl("sample_hat_cone", 0.13, 0.34, (rx + 0.20, 0.15, 1.81), "player_blue_light", vertices=12, bevel=0.01, rot=(0.35, 0.2, 0.0), radius2=0.02))
    parts.append(make_cyl("sample_cone_base", 0.16, 0.04, (rx - 0.16, 0.12, 1.50), "coral", vertices=12, bevel=0.008, rot=(0.3, -0.35, 0.0)))
    parts.append(make_cyl("sample_cone_top", 0.10, 0.26, (rx - 0.20, 0.18, 1.61), "coral_light", vertices=12, bevel=0.008, rot=(0.3, -0.35, 0.0), radius2=0.025))

    objs = pack_into_submeshes([("CosmeticMirror", parts)], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "hub_cosmetic_mirror.glb"), max_tris=5000, max_single_mesh_tris=4500)


def build_hub_repair_workbench():
    """assets/models/hub_repair_workbench.glb — Broom repair workbench with vise, cradle & tools."""
    clear_scene()
    parts = []
    for lx in (-0.90, 0.90):
        for ly in (-0.36, 0.36):
            parts.append(make_box(f"wb_leg_{lx}_{ly}", (0.14, 0.14, 0.86), (lx, ly, 0.43), "wood_honey_dark", bevel=0.02))
    parts.append(make_box("lower_shelf", (1.84, 0.76, 0.07), (0.0, 0.0, 0.25), "wood_honey", bevel=0.015))
    parts.append(make_box("tabletop", (2.14, 0.96, 0.12), (0.0, 0.0, 0.90), "wood_honey_light", bevel=0.025))
    parts.append(make_box("backboard", (2.06, 0.09, 0.98), (0.0, -0.43, 1.44), "wood_honey_dark", bevel=0.02))
    parts.append(make_box("back_trim", (2.12, 0.12, 0.10), (0.0, -0.43, 1.94), "terracotta", bevel=0.02))

    vx, vy, vz = 0.78, 0.42, 0.96
    parts.append(make_box("vise_body", (0.24, 0.28, 0.18), (vx, vy, vz + 0.09), "tile_cold_dark", mat_key="metal", bevel=0.015))
    parts.append(make_box("vise_jaw", (0.22, 0.08, 0.16), (vx, vy + 0.16, vz + 0.12), "tile_cold", mat_key="metal", bevel=0.01))
    parts.append(make_cyl("vise_screw", 0.03, 0.24, (vx, vy + 0.22, vz + 0.09), "gold_sky", mat_key="metal", vertices=10, bevel=0.005, rot=(math.radians(90), 0.0, 0.0)))
    parts.append(make_cyl("vise_handle", 0.018, 0.28, (vx, vy + 0.30, vz + 0.09), "coral", mat_key="metal", vertices=8, bevel=0.005, rot=(0.0, math.radians(90), 0.0)))

    for cx in (-0.48, 0.22):
        parts.append(make_box(f"cradle_base_{cx}", (0.14, 0.32, 0.08), (cx, 0.05, 1.00), "terracotta", bevel=0.01))
        parts.append(make_box(f"cradle_l_{cx}", (0.10, 0.07, 0.18), (cx, -0.06, 1.11), "terracotta", bevel=0.01))
        parts.append(make_box(f"cradle_r_{cx}", (0.10, 0.07, 0.18), (cx, 0.16, 1.11), "terracotta", bevel=0.01))

    parts.append(make_cyl("mallet_handle", 0.025, 0.34, (-0.12, 0.28, 0.99), "wood_honey", vertices=8, bevel=0.005, rot=(math.radians(90), 0.0, math.radians(40))))
    parts.append(make_box("mallet_head", (0.14, 0.09, 0.09), (-0.01, 0.38, 1.01), "terracotta_dark", bevel=0.015, rot=(0.0, 0.0, math.radians(40))))
    parts.append(make_cyl("bench_lantern_glow", 0.09, 0.16, (-0.82, -0.22, 1.08), "amber_light", mat_key="emissive_warm", vertices=10, bevel=0.008))
    parts.append(make_cyl("bench_lantern_cap", 0.12, 0.07, (-0.82, -0.22, 1.19), "gold_sky", mat_key="metal", vertices=10, bevel=0.008, radius2=0.04))
    parts.append(make_box("peg_wrench", (0.08, 0.04, 0.44), (-0.42, -0.37, 1.46), "tile_cold_light", mat_key="metal", bevel=0.008, rot=(0.0, math.radians(15), 0.0)))
    parts.append(make_box("peg_saw_blade", (0.48, 0.02, 0.14), (0.28, -0.37, 1.48), "tile_cold", mat_key="metal", bevel=0.005, rot=(0.0, math.radians(-10), 0.0)))
    parts.append(make_box("peg_saw_handle", (0.14, 0.04, 0.16), (0.56, -0.37, 1.52), "terracotta", bevel=0.01, rot=(0.0, math.radians(-10), 0.0)))
    parts.append(make_cyl("spare_straw", 0.18, 0.82, (-0.35, 0.0, 0.46), "gold_sky", vertices=12, bevel=0.02, rot=(0.0, math.radians(90), 0.0), radius2=0.12))
    parts.append(make_cyl("rope_coil", 0.22, 0.14, (0.48, 0.02, 0.36), "cream_dark", vertices=14, bevel=0.02))

    objs = pack_into_submeshes([("RepairWorkbench", parts)], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "hub_repair_workbench.glb"), max_tris=5000, max_single_mesh_tris=4500)


def build_all():
    results = {
        "hub_dock_island.glb": build_hub_dock_island(),
        "hub_guild_terminal.glb": build_hub_guild_terminal(),
        "hub_arcane_scale.glb": build_hub_arcane_scale(),
        "hub_star_map.glb": build_hub_star_map(),
        "hub_cosmetic_mirror.glb": build_hub_cosmetic_mirror(),
        "hub_repair_workbench.glb": build_hub_repair_workbench(),
    }
    print("\n=== HUB BATCH SUMMARY ===")
    for name, tris in results.items():
        print(f"  {name}: {tris} tris")


if __name__ == "__main__":
    build_all()
