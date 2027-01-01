"""Build and export the 4 new active-scene World Assets (prop_skylight_shop, prop_sky_rock, prop_toy_tree, prop_stylized_cloud).

Every individual mesh object is <= 4,500 tris (tests/perf_check.gd).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from mesh_kit import (
    clear_scene,
    export_glb,
    make_3d_text,
    make_box,
    make_curved_branch,
    make_cyl,
    make_faceted_cliff,
    make_metaball_cluster,
    make_prism,
    make_sphere,
    make_tube,
    pack_into_submeshes,
)

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")


def build_prop_skylight_shop():
    """assets/models/prop_skylight_shop.glb — ~7.0x6.4m Mercadinho with torn skylight, continuous awning & rich exterior/interior."""
    clear_scene()
    wall_parts = []
    roof_parts = []
    sign_parts = []
    interior_parts = []

    # Checkered floor slab (Z=0.0 top) & subtle tile pattern
    wall_parts.append(make_box("shop_floor", (7.0, 6.4, 0.24), (0.0, 0.0, -0.12), "cream_dark", bevel=0.02))
    for ix in (-1.2, 0.0, 1.2):
        for iy in (-1.2, 0.0, 1.2):
            if (int(ix * 10) + int(iy * 10)) % 2 == 0:
                wall_parts.append(make_box(f"tile_{ix}_{iy}", (1.05, 1.05, 0.02), (ix, iy, 0.002), "mint_light", bevel=0.005))

    # Back (-Y), West (-X), East (+X) solid walls with pilasters, baseboards, cornices, boarded windows & utility pipes
    wall_parts.append(make_box("wall_back", (7.0, 0.34, 3.10), (0.0, -3.03, 1.55), "cream", bevel=0.02))
    wall_parts.append(make_box("wall_back_wain", (7.06, 0.38, 1.05), (0.0, -3.03, 0.525), "mint", bevel=0.015))
    wall_parts.append(make_box("wall_back_base", (7.12, 0.42, 0.24), (0.0, -3.03, 0.12), "tile_cold_dark", bevel=0.012))
    wall_parts.append(make_box("wall_back_cornice", (7.28, 0.48, 0.22), (0.0, -3.05, 3.04), "terracotta", bevel=0.02))

    for side_x, tag, sign_x in ((-3.33, "w", -1.0), (3.33, "e", 1.0)):
        wall_parts.append(make_box(f"wall_{tag}", (0.34, 6.0, 3.10), (side_x, 0.0, 1.55), "cream", bevel=0.02))
        wall_parts.append(make_box(f"wall_{tag}_wain", (0.38, 6.04, 1.05), (side_x, 0.0, 0.525), "mint", bevel=0.015))
        wall_parts.append(make_box(f"wall_{tag}_base", (0.42, 6.10, 0.24), (side_x, 0.0, 0.12), "tile_cold_dark", bevel=0.012))
        wall_parts.append(make_box(f"wall_{tag}_cornice", (0.50, 6.28, 0.22), (side_x + sign_x * 0.03, 0.0, 3.04), "terracotta", bevel=0.02))
        # Mid-wall pilaster + boarded side window + utility louver & pipe
        wall_parts.append(make_box(f"mid_pil_{tag}", (0.42, 0.38, 3.15), (side_x + sign_x * 0.05, 0.0, 1.575), "mint_dark", bevel=0.02))
        wall_parts.append(make_box(f"side_win_fr_{tag}", (0.14, 1.75, 1.15), (side_x + sign_x * 0.16, -1.5, 1.85), "wood_honey_dark", bevel=0.015))
        wall_parts.append(make_box(f"side_win_gl_{tag}", (0.08, 1.50, 0.92), (side_x + sign_x * 0.18, -1.5, 1.85), "indigo_dark", mat_key="glass", bevel=0.008))
        # Diagonal wooden boards nailed across window
        wall_parts.append(make_box(f"plank_a_{tag}", (0.06, 1.85, 0.16), (side_x + sign_x * 0.23, -1.5, 1.85), "wood_honey", bevel=0.008, rot=(math.radians(22), 0.0, 0.0)))
        wall_parts.append(make_box(f"plank_b_{tag}", (0.06, 1.85, 0.16), (side_x + sign_x * 0.25, -1.5, 1.85), "wood_honey_light", bevel=0.008, rot=(math.radians(-18), 0.0, 0.0)))
        wall_parts.append(make_box(f"side_vent_{tag}", (0.14, 0.95, 0.65), (side_x + sign_x * 0.16, 1.45, 2.05), "tile_cold", mat_key="metal", bevel=0.012))
        wall_parts.append(make_tube(f"side_pipe_{tag}", [(side_x + sign_x * 0.22, -2.6, 2.65), (side_x + sign_x * 0.22, 2.6, 2.65)], 0.045, "tile_cold_dark", mat_key="metal", bevel_res=1, res_u=4))

    # Corner & back exterior pilasters
    for px in (-3.36, 3.36):
        for py in (-3.04, 3.04):
            wall_parts.append(make_box(f"pilaster_{px}_{py}", (0.46, 0.46, 3.32), (px, py, 1.66), "mint_dark", bevel=0.02))
    wall_parts.append(make_box("back_pil_mid", (0.42, 0.46, 3.20), (0.0, -3.08, 1.60), "mint_dark", bevel=0.02))
    wall_parts.append(make_box("back_vent", (1.20, 0.14, 0.72), (-1.65, -3.22, 2.05), "tile_cold", mat_key="metal", bevel=0.015))
    wall_parts.append(make_box("back_elec", (0.55, 0.16, 0.75), (1.75, -3.22, 1.65), "amber", mat_key="metal", bevel=0.015))

    # Front facade (+Y = +3.03) with left doorway & right display window
    wall_parts.append(make_box("front_l", (0.95, 0.34, 3.10), (-3.025, 3.03, 1.55), "mint", bevel=0.02))
    wall_parts.append(make_box("door_lintel", (1.05, 0.34, 0.90), (-2.05, 3.03, 2.65), "cream", bevel=0.02))
    wall_parts.append(make_box("front_mid", (1.60, 0.34, 3.10), (-0.75, 3.03, 1.55), "cream", bevel=0.02))
    wall_parts.append(make_box("front_mid_base", (1.62, 0.38, 1.05), (-0.75, 3.03, 0.525), "mint", bevel=0.015))
    wall_parts.append(make_box("win_sill", (2.55, 0.38, 1.05), (1.32, 3.03, 0.525), "mint", bevel=0.02))
    wall_parts.append(make_box("win_lintel", (2.55, 0.34, 0.90), (1.32, 3.03, 2.65), "cream", bevel=0.02))
    wall_parts.append(make_box("win_glass", (2.40, 0.06, 1.15), (1.32, 3.03, 1.62), "mint_light", mat_key="glass", bevel=0.006))
    wall_parts.append(make_box("front_r", (0.92, 0.34, 3.10), (3.04, 3.03, 1.55), "mint", bevel=0.02))
    wall_parts.append(make_box("doormat", (1.00, 0.70, 0.04), (-2.05, 3.55, 0.02), "red_promo", bevel=0.01))

    # Torn-open skylight roof + jagged crooked broken planks + exposed steel truss + AC unit
    roof_parts.append(make_box("roof_back", (7.30, 1.90, 0.26), (0.0, -2.40, 3.23), "mint_dark", bevel=0.025))
    roof_parts.append(make_box("roof_front", (7.30, 1.90, 0.26), (0.0, 2.40, 3.23), "mint_dark", bevel=0.025))
    roof_parts.append(make_box("roof_west", (2.20, 2.95, 0.26), (-2.55, 0.0, 3.23), "mint_dark", bevel=0.025))
    roof_parts.append(make_box("roof_east", (2.20, 2.95, 0.26), (2.55, 0.0, 3.23), "mint_dark", bevel=0.025))
    roof_parts.append(make_box("sky_rim_b", (3.30, 0.20, 0.14), (0.0, -1.55, 3.40), "yellow_market", bevel=0.015))
    roof_parts.append(make_box("sky_rim_f", (3.30, 0.20, 0.14), (0.0, 1.55, 3.40), "yellow_market", bevel=0.015))
    roof_parts.append(make_box("sky_rim_w", (0.20, 2.95, 0.14), (-1.55, 0.0, 3.40), "yellow_market", bevel=0.015))
    roof_parts.append(make_box("sky_rim_e", (0.20, 2.95, 0.14), (1.55, 0.0, 3.40), "yellow_market", bevel=0.015))
    roof_parts.append(make_prism("torn_flap_1", [(-1.45, -1.45), (0.2, -1.45), (-0.4, -0.75), (-1.45, -0.95)], 3.20, 3.30, "mint", bevel=0.01, rot=(0.25, 0.0, 0.0)))
    roof_parts.append(make_prism("torn_flap_2", [(0.4, 1.45), (1.45, 1.45), (1.45, 0.70), (0.7, 0.90)], 3.20, 3.30, "mint", bevel=0.01, rot=(-0.22, 0.0, 0.0)))
    roof_parts.append(make_tube("sky_rebar", [(-1.5, -0.4, 3.25), (-0.8, -0.35, 3.48), (-0.3, -0.5, 3.12)], 0.04, "tile_cold", mat_key="metal"))
    roof_parts.append(make_box("ac_unit", (1.25, 0.95, 0.68), (-2.35, -2.25, 3.70), "tile_cold", bevel=0.02))
    roof_parts.append(make_cyl("ac_fan", 0.34, 0.14, (-2.35, -2.25, 4.06), "tile_cold_dark", mat_key="metal", vertices=12, bevel=0.01))

    # Solid CONTINUOUS striped front awning (ZERO gaps between slats!) + valance + iron tie-rods
    sign_parts.append(make_box("awning_backing", (7.10, 1.24, 0.06), (0.0, 3.65, 2.40), "tile_cold_dark", bevel=0.015, rot=(math.radians(-20), 0.0, 0.0)))
    for ai in range(7):
        ax = -3.0 + ai * 1.0
        tone = "red_promo" if ai % 2 == 0 else "cream_light"
        sign_parts.append(make_box(f"awning_{ai}", (1.02, 1.26, 0.10), (ax, 3.66, 2.52), tone, bevel=0.015, rot=(math.radians(-20), 0.0, 0.0)))
        sign_parts.append(make_box(f"valance_{ai}", (1.02, 0.08, 0.22), (ax, 4.24, 2.24), tone, bevel=0.012))
    for rx in (-3.1, -1.0, 1.0, 3.1):
        sign_parts.append(make_tube(f"awn_rod_{rx}", [(rx, 3.12, 2.98), (rx, 4.18, 2.34)], 0.025, "tile_cold_dark", mat_key="metal"))
    for sx in (-1.9, 1.9):
        sign_parts.append(make_box(f"sign_leg_{sx}", (0.18, 0.18, 0.75), (sx, 3.10, 3.70), "indigo", bevel=0.015))
    sign_parts.append(make_box("sign_board", (5.10, 0.22, 0.98), (0.0, 3.15, 4.28), "yellow_market", bevel=0.025))
    sign_parts.append(make_box("sign_inner", (4.80, 0.22, 0.74), (0.0, 3.17, 4.28), "red_promo", bevel=0.02))
    sign_parts.append(make_3d_text("sign_text", "MERCADINHO", size=0.42, depth=0.08, loc=(0.0, 3.29, 4.28), rot=(math.radians(90), 0.0, math.radians(180)), tone="cream_light", bevel=0.004))

    # Rich Interior: checkout counter w/ CRT, double-tiered stocked shelves, fallen crate & spilled goods
    interior_parts.append(make_box("checkout_base", (1.65, 0.80, 0.90), (1.75, 1.65, 0.45), "yellow_market", bevel=0.02))
    interior_parts.append(make_box("checkout_top", (1.75, 0.90, 0.08), (1.75, 1.65, 0.94), "cream", bevel=0.015))
    interior_parts.append(make_box("checkout_reg", (0.44, 0.40, 0.36), (1.95, 1.65, 1.16), "tile_cold_dark", bevel=0.015))
    # Back & West tiered gondolas
    for s_name, size, loc, has_x in [
        ("shelf_back", (5.0, 0.65, 2.0), (0.1, -2.45, 1.0), True),
        ("shelf_west", (0.65, 2.8, 2.0), (-2.75, -0.75, 1.0), False),
    ]:
        interior_parts.append(make_box(f"{s_name}_back", (size[0] - 0.02 if has_x else 0.12, 0.12 if has_x else size[1] - 0.02, size[2]), (loc[0] - (0.0 if has_x else 0.25), loc[1] - (0.25 if has_x else 0.0), 1.0), "mint_dark", bevel=0.015))
        for tier_z in (0.65, 1.32, 1.96):
            interior_parts.append(make_box(f"{s_name}_t_{tier_z}", (size[0], size[1], 0.07), (loc[0], loc[1], tier_z), "cream", bevel=0.01))
            interior_parts.append(make_box(f"{s_name}_r_{tier_z}", (size[0] - 0.02 if has_x else 0.04, 0.04 if has_x else size[1] - 0.02, 0.06), (loc[0] + (0.0 if has_x else 0.32), loc[1] + (0.32 if has_x else 0.0), tier_z), "yellow_market", bevel=0.005))
    for si in range(6):
        sx = -1.9 + si * 0.80
        for tz in (0.85, 1.52):
            tone = ("red_promo", "yellow_market", "mint", "coral")[((si + int(tz * 10)) % 4)]
            interior_parts.append(make_box(f"prod_b_{si}_{tz}", (0.32, 0.28, 0.34), (sx, -2.38, tz), tone, bevel=0.012))
    # Tilted wooden crate & spilled cans on floor
    interior_parts.append(make_box("floor_crate", (0.65, 0.65, 0.65), (-1.2, -0.6, 0.325), "wood_honey", bevel=0.02, rot=(0.0, 0.0, 0.4)))
    interior_parts.append(make_cyl("spill_can1", 0.11, 0.28, (-0.5, -0.2, 0.11), "red_promo", vertices=10, bevel=0.008, rot=(math.radians(90), 0.3, 0.8)))
    interior_parts.append(make_cyl("spill_can2", 0.11, 0.28, (-0.2, -0.7, 0.11), "yellow_market", vertices=10, bevel=0.008, rot=(math.radians(90), -0.2, 1.6)))

    objs = pack_into_submeshes([
        ("ShopWalls", wall_parts),
        ("ShopRoofAndSkylight", roof_parts),
        ("ShopAwningAndSign", sign_parts),
        ("ShopInteriorShelves", interior_parts),
    ], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "prop_skylight_shop.glb"), max_tris=18000, max_single_mesh_tris=4500)


def build_prop_sky_rock():
    """assets/models/prop_sky_rock.glb — Integrated stepped stylized cliff strata with thick hugging turf crown."""
    clear_scene()
    parts = []
    # 3 Interlocking stepped angular cliff strata tapering downward (no detached side-lump or floating beret!)
    parts.append(make_faceted_cliff("cliff_upper", rx=1.28, ry=1.12, height=1.15, center=(0.0, 0.0, -0.45), seed=71, tone="terracotta", subdivs=2, taper=0.65))
    parts.append(make_faceted_cliff("cliff_mid", rx=0.98, ry=0.88, height=1.25, center=(0.08, -0.05, -0.98), seed=72, tone="terracotta_dark", subdivs=2, taper=0.45))
    parts.append(make_faceted_cliff("cliff_tip", rx=0.62, ry=0.56, height=1.10, center=(-0.04, 0.04, -1.55), seed=73, tone="terracotta_dark", subdivs=1, taper=0.18))
    # Thick overhanging sculpted turf crown hugging the cliff rim cleanly
    parts.append(make_metaball_cluster("turf_crown", [
        (0.0, 0.0, 0.06, 1.18, 1.24, 1.08, 0.44),
        (0.45, 0.22, 0.04, 0.78, 1.08, 0.96, 0.42),
        (-0.48, -0.18, 0.03, 0.82, 1.06, 1.00, 0.42),
        (0.0, -0.42, 0.04, 0.70, 1.05, 0.95, 0.40),
    ], resolution=0.13, target_tris=850, tone="mint_dark", flat_bottom_z=-0.18))
    # Small mossy tuft, 3 accent pebbles & gnarled root
    parts.append(make_metaball_cluster("moss_tuft", [
        (0.32, 0.12, 0.36, 0.34, 1.1, 1.0, 0.88),
        (0.56, -0.08, 0.30, 0.25, 1.0, 1.0, 0.85),
    ], resolution=0.09, target_tris=380, tone="mint_light"))
    for pi, (px, py, r) in enumerate([(-0.55, 0.35, 0.13), (-0.70, 0.18, 0.09), (0.68, -0.35, 0.11)]):
        parts.append(make_sphere(f"pebble_{pi}", r, (px, py, 0.22), "tile_cold", u_seg=8, v_seg=6, scale=(1.2, 0.9, 0.7)))
    parts.append(make_curved_branch("hang_root", [(-0.42, 0.24, -0.35, 0.065), (-0.56, 0.32, -0.95, 0.038), (-0.50, 0.28, -1.55, 0.015)], "wood_honey_dark", bevel_res=1, res_u=4))

    objs = pack_into_submeshes([("SkyRock", parts)], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "prop_sky_rock.glb"), max_tris=4500, max_single_mesh_tris=4500)


def build_prop_toy_tree():
    """assets/models/prop_toy_tree.glb — Charming chunky stylized toy tree with curved trunk, roots & puffy foliage."""
    clear_scene()
    trunk_parts = []
    canopy_parts = []

    trunk_parts.append(make_curved_branch("trunk_main", [
        (0.0, 0.0, -0.02, 0.28),
        (0.07, -0.04, 0.60, 0.21),
        (-0.05, 0.05, 1.35, 0.16),
        (0.02, 0.02, 2.05, 0.10),
    ], "wood_honey_dark", bevel_res=2, res_u=5))
    trunk_parts.append(make_curved_branch("branch_r", [
        (-0.02, 0.02, 1.25, 0.12),
        (0.32, 0.18, 1.60, 0.09),
        (0.58, 0.28, 1.85, 0.05),
    ], "wood_honey_dark", bevel_res=1, res_u=4))
    trunk_parts.append(make_curved_branch("branch_l", [
        (-0.03, 0.03, 1.40, 0.11),
        (-0.34, -0.15, 1.72, 0.08),
        (-0.56, -0.22, 1.98, 0.045),
    ], "wood_honey_dark", bevel_res=1, res_u=4))
    for ri in range(4):
        ang = ri * (math.pi * 0.5) + 0.35
        ca, sa = math.cos(ang), math.sin(ang)
        trunk_parts.append(make_curved_branch(f"root_{ri}", [
            (0.14 * ca, 0.14 * sa, 0.26, 0.11),
            (0.34 * ca, 0.34 * sa, 0.06, 0.06),
            (0.46 * ca, 0.46 * sa, 0.01, 0.02),
        ], "wood_honey_dark", bevel_res=1, res_u=3))

    canopy_parts.append(make_metaball_cluster("canopy_main", [
        (0.0, 0.0, 2.20, 0.90, 1.18, 1.12, 0.90),
        (0.58, 0.26, 1.98, 0.64, 1.05, 1.05, 0.88),
        (-0.56, -0.22, 2.06, 0.68, 1.05, 1.05, 0.90),
        (0.10, -0.48, 2.12, 0.58, 1.00, 1.00, 0.88),
        (-0.20, 0.44, 2.20, 0.54, 1.00, 1.00, 0.88),
    ], resolution=0.14, target_tris=1250, tone="mint"))
    canopy_parts.append(make_metaball_cluster("canopy_crown", [
        (0.10, 0.08, 2.86, 0.62, 1.15, 1.10, 0.86),
        (-0.26, 0.22, 2.68, 0.48, 1.05, 1.05, 0.86),
        (0.38, -0.24, 2.58, 0.44, 1.05, 1.00, 0.86),
    ], resolution=0.12, target_tris=850, tone="mint_light"))

    objs = pack_into_submeshes([
        ("TreeTrunk", trunk_parts),
        ("TreeCanopy", canopy_parts),
    ], max_single_tris=4200)
    return export_glb(objs, os.path.join(MODELS_DIR, "prop_toy_tree.glb"), max_tris=4500, max_single_mesh_tris=4500)


def build_prop_stylized_cloud():
    """assets/models/prop_stylized_cloud.glb — Chunky fluffy overlapping Pixar-style cloud (no pinched tails)."""
    clear_scene()
    lobes = [
        (0.00, 0.00, 0.16, 1.08, 1.18, 0.96, 0.92),
        (0.88, 0.06, 0.00, 0.88, 1.10, 0.92, 0.86),
        (-0.90, -0.04, 0.02, 0.90, 1.10, 0.94, 0.88),
        (0.42, -0.14, 0.46, 0.74, 1.05, 0.92, 0.90),
        (-0.44, 0.14, 0.40, 0.70, 1.05, 0.90, 0.88),
        (1.36, -0.05, -0.10, 0.62, 1.02, 0.88, 0.82),
        (-1.38, 0.05, -0.10, 0.64, 1.02, 0.88, 0.82),
    ]
    cloud = make_metaball_cluster("StylizedCloud", lobes, resolution=0.12, target_tris=1500, tone="cream_light", flat_bottom_z=-0.34)
    return export_glb([cloud], os.path.join(MODELS_DIR, "prop_stylized_cloud.glb"), max_tris=3000, max_single_mesh_tris=4500)


def build_all():
    results = {
        "prop_skylight_shop.glb": build_prop_skylight_shop(),
        "prop_sky_rock.glb": build_prop_sky_rock(),
        "prop_toy_tree.glb": build_prop_toy_tree(),
        "prop_stylized_cloud.glb": build_prop_stylized_cloud(),
    }
    print("\n=== WORLD PROPS SUMMARY ===")
    for name, tris in results.items():
        print(f"  {name}: {tris} tris")


if __name__ == "__main__":
    build_all()
