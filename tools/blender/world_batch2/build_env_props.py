import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from toy_helpers import AssetBuilder, reset_scene


def build_gondola_shelf() -> int:
    """Modular supermarket gondola (2.4m x 0.9m x 2.1m, pivot Z=0, facing +Y)."""
    reset_scene()
    b = AssetBuilder("env_gondola_shelf")

    # Chunky base plinth + end-cap frames + promo header
    b.add_box((0.0, 0.0, 0.08), (2.38, 0.90, 0.16), "mint_dark", "matte", bevel=0.02, group="Gondola_Frame")
    for sx in (-1.06, 1.06):
        b.add_box((sx, 0.0, 1.02), (0.14, 0.86, 1.78), "mint", "matte", bevel=0.02, group="Gondola_Frame")
        b.add_box((sx, 0.0, 1.94), (0.18, 0.90, 0.12), "mint_dark", "matte", bevel=0.02, group="Gondola_Frame")
        # End-cap mini wire/metal basket display
        b.add_box((sx + (0.16 if sx > 0 else -0.16), 0.0, 0.65), (0.20, 0.56, 0.24), "yellow", "matte", bevel=0.015, segments=1, group="Gondola_Frame")

    # Central spine pegboard + promo top header sign
    b.add_box((0.0, 0.0, 1.02), (2.16, 0.08, 1.74), "cream_dark", "matte", bevel=0.015, group="Gondola_Frame")
    b.add_box((0.0, 0.0, 2.04), (2.36, 0.24, 0.26), "promo_red", "matte", bevel=0.02, group="Gondola_Frame")
    b.add_box((0.0, 0.0, 2.04), (1.84, 0.27, 0.13), "yellow", "matte", bevel=0.01, group="Gondola_Frame")

    # 4 tiers of shelves on both +Y and -Y sides with yellow price strips
    shelf_zs = (0.20, 0.68, 1.16, 1.60)
    for idx, sz in enumerate(shelf_zs):
        depth = 0.38 if idx == 0 else 0.32
        for side in (-1.0, 1.0):
            sy = side * (0.06 + depth * 0.5)
            b.add_box((0.0, sy, sz), (2.12, depth, 0.05), "cream", "matte", bevel=0.01, group="Gondola_Frame")
            rail_y = side * (0.06 + depth + 0.015)
            b.add_box((0.0, rail_y, sz), (2.12, 0.03, 0.055), "yellow", "matte", bevel=0.006, group="Gondola_Frame")

    # Stylized chunky products on shelves (cans, cereal boxes, bottles)
    box_colors = ("promo_red", "yellow", "mint", "terracotta", "indigo_light", "amber")
    for s_idx, sz in enumerate(shelf_zs):
        top_z = sz + 0.025
        for side in (-1.0, 1.0):
            py = side * 0.22
            for i in range(2):
                cx = -0.72 + i * 0.28
                h = 0.24 + ((i + s_idx) % 2) * 0.06
                col = box_colors[(s_idx * 3 + i + (1 if side > 0 else 0)) % len(box_colors)]
                yaw = 8.0 if (i == 1 and s_idx == 1) else (-5.0 if i == 0 and s_idx == 2 else 0.0)
                b.add_box((cx, py, top_z + h * 0.5), (0.20, 0.15, h), col, "matte", rot_deg=(0, 0, yaw), bevel=0.01, segments=1, group="Gondola_Products")
            for i in range(2):
                cx = -0.10 + i * 0.22
                col = box_colors[(s_idx + i + 2) % len(box_colors)]
                b.add_cylinder((cx, py + side * 0.02, top_z + 0.095), 0.065, 0.19, col, "matte", segments=10, bevel=0.0, group="Gondola_Products")
            cx = 0.62 if (s_idx % 2 == 0) else 0.72
            col = "mint_light" if s_idx % 2 == 0 else "amber"
            b.add_cylinder((cx, py, top_z + 0.13), 0.075, 0.26, col, "matte", segments=10, bevel=0.0, radius_top=0.045, group="Gondola_Products")
            b.add_cylinder((cx, py, top_z + 0.275), 0.032, 0.04, "promo_red", "matte", segments=8, bevel=0.0, group="Gondola_Products")

    _, tris = b.build_and_export("env_gondola_shelf.glb")
    return tris


def build_ether_barrel() -> int:
    """Expired ether barrel leaking glowing acid/indigo ooze (pivot Z=0, facing +Y)."""
    reset_scene()
    b = AssetBuilder("env_ether_barrel")

    # Main drum body + hazard band + warning diamond
    b.add_cylinder((0.0, 0.0, 0.56), 0.40, 1.10, "indigo", "matte", segments=20, bevel=0.02, group="Barrel_Body")
    b.add_cylinder((0.0, 0.0, 0.57), 0.406, 0.22, "coral", "matte", segments=20, bevel=0.008, group="Barrel_Body")
    b.add_box((0.0, 0.405, 0.57), (0.19, 0.03, 0.19), "amber", "matte", rot_deg=(0, 45, 0), bevel=0.008, group="Barrel_Body")
    b.add_box((0.0, 0.415, 0.57), (0.10, 0.03, 0.10), "indigo_dark", "matte", rot_deg=(0, 45, 0), bevel=0.005, segments=1, group="Barrel_Body")

    # Metal hoops, cracked lid & bung cap
    for hz in (0.10, 0.42, 0.72, 1.04):
        b.add_torus((0.0, 0.0, hz), 0.405, 0.028, "cold_tile_light", "metal", major_segs=20, minor_segs=8, group="Barrel_Hardware")
    b.add_cylinder((0.05, 0.04, 1.13), 0.37, 0.04, "indigo_dark", "metal", segments=18, rot_deg=(12.0, -8.0, 0.0), bevel=0.008, group="Barrel_Hardware")
    b.add_cylinder((-0.18, 0.15, 1.13), 0.05, 0.05, "yellow", "metal", segments=10, bevel=0.005, group="Barrel_Hardware")

    # Glowing acid/indigo ether leak + bubbling puddle spheres
    b.add_cylinder((0.0, 0.02, 1.10), 0.33, 0.04, "acid", "emissive", segments=16, bevel=0.01, group="Barrel_EtherGlow")
    b.add_box((0.06, 0.405, 0.90), (0.12, 0.05, 0.42), "acid", "emissive", rot_deg=(0, 0, -4), bevel=0.015, group="Barrel_EtherGlow")
    b.add_box((0.12, 0.41, 0.46), (0.09, 0.05, 0.54), "acid", "emissive", rot_deg=(0, 0, 5), bevel=0.015, group="Barrel_EtherGlow")
    b.add_sphere((0.14, 0.43, 0.16), 0.065, "acid_light", "emissive", scale=(1.0, 0.7, 1.4), group="Barrel_EtherGlow")
    b.add_cylinder((0.14, 0.48, 0.018), 0.36, 0.03, "acid", "emissive", segments=18, bevel=0.01, group="Barrel_EtherGlow")
    b.add_cylinder((-0.12, 0.55, 0.015), 0.20, 0.025, "indigo_light", "emissive", segments=14, bevel=0.008, group="Barrel_EtherGlow")
    b.add_sphere((0.26, 0.54, 0.045), 0.05, "acid_light", "emissive", u_segs=8, v_segs=6, group="Barrel_EtherGlow")
    b.add_sphere((0.02, 0.68, 0.035), 0.038, "acid_light", "emissive", u_segs=8, v_segs=6, group="Barrel_EtherGlow")

    _, tris = b.build_and_export("env_ether_barrel.glb")
    return tris


def build_promo_sign() -> int:
    """Freestanding 'LIQUIDACAO PLANAR' totem/sign (pivot Z=0, facing +Y)."""
    reset_scene()
    b = AssetBuilder("env_promo_sign")

    # Weighted base + chamfered footing + side brackets
    b.add_box((0.0, 0.0, 0.07), (1.22, 0.66, 0.14), "cold_tile_dark", "matte", bevel=0.025, group="Sign_Frame")
    b.add_box((0.0, 0.0, 0.17), (1.04, 0.50, 0.08), "yellow", "matte", bevel=0.015, group="Sign_Frame")

    for sx in (-0.48, 0.48):
        b.add_cylinder((sx, 0.0, 1.04), 0.055, 1.72, "mint_dark", "metal", segments=12, bevel=0.01, group="Sign_Hardware")
        b.add_sphere((sx, 0.0, 1.92), 0.075, "yellow", "matte", group="Sign_Frame")

    # Main sign board + inner cream card + banners
    b.add_box((0.0, 0.0, 1.18), (0.94, 0.14, 1.32), "promo_red", "matte", bevel=0.025, group="Sign_Frame")
    b.add_box((0.0, 0.0, 1.18), (0.82, 0.16, 1.18), "cream", "matte", bevel=0.015, group="Sign_Frame")
    b.add_box((0.0, 0.0, 1.66), (0.86, 0.18, 0.24), "yellow", "matte", bevel=0.015, group="Sign_Frame")
    b.add_box((0.0, 0.0, 0.66), (0.82, 0.18, 0.16), "promo_red", "matte", bevel=0.01, group="Sign_Frame")

    # Clean layered circular badge clearly offset from right post finial
    b.add_cylinder((0.56, 0.0, 1.98), 0.21, 0.12, "amber", "emissive", segments=12, rot_deg=(90, 0, 0), bevel=0.01, group="Sign_Badge")
    b.add_cylinder((0.56, 0.0, 1.98), 0.11, 0.15, "promo_red", "matte", segments=12, rot_deg=(90, 0, 0), bevel=0.008, group="Sign_Badge")

    # Front (+Y) & Back (-Y) 3D text
    b.add_text_3d("LIQUIDAÇÃO", (0.0, 0.085, 1.32), 0.115, 0.016, "promo_red_dark", "matte", rot_deg=(90, 0, 180), bevel=0.0, group="Sign_Text")
    b.add_text_3d("PLANAR!", (0.0, 0.085, 1.04), 0.145, 0.018, "indigo", "matte", rot_deg=(90, 0, 180), bevel=0.0, group="Sign_Text")
    b.add_text_3d("LIQUIDAÇÃO", (0.0, -0.085, 1.32), 0.115, 0.016, "promo_red_dark", "matte", rot_deg=(90, 0, 0), bevel=0.0, group="Sign_Text")
    b.add_text_3d("PLANAR!", (0.0, -0.085, 1.04), 0.145, 0.018, "indigo", "matte", rot_deg=(90, 0, 0), bevel=0.0, group="Sign_Text")

    _, tris = b.build_and_export("env_promo_sign.glb")
    return tris


def build_wooden_pallet() -> int:
    """Wooden pallet with stacked stylized crates & strapping (pivot Z=0, facing +Y)."""
    reset_scene()
    b = AssetBuilder("env_wooden_pallet")

    # Pallet bottom runners + spacer blocks + top slats
    for sx in (-0.50, 0.0, 0.50):
        b.add_box((sx, 0.0, 0.025), (0.12, 1.00, 0.05), "honey_wood_dark", "matte", bevel=0.008, group="Pallet_Wood")
        for sy in (-0.42, 0.0, 0.42):
            b.add_box((sx, sy, 0.085), (0.12, 0.12, 0.08), "honey_wood_dark", "matte", bevel=0.008, group="Pallet_Wood")
    for i in range(5):
        py = -0.42 + i * 0.21
        b.add_box((0.0, py, 0.145), (1.20, 0.14, 0.04), "honey_wood", "matte", bevel=0.008, group="Pallet_Wood")

    # Stacked stylized crates + cargo strapping
    b.add_box((-0.24, -0.08, 0.42), (0.56, 0.62, 0.50), "cream_dark", "matte", rot_deg=(0, 0, 3), bevel=0.02, group="Pallet_Crates")
    b.add_box((-0.24, -0.08, 0.42), (0.58, 0.10, 0.51), "yellow", "matte", rot_deg=(0, 0, 3), bevel=0.008, group="Pallet_Crates")
    b.add_box((0.30, 0.06, 0.37), (0.44, 0.52, 0.40), "terracotta", "matte", rot_deg=(0, 0, -4), bevel=0.02, group="Pallet_Crates")
    b.add_box((0.30, 0.06, 0.37), (0.46, 0.48, 0.10), "indigo", "matte", rot_deg=(0, 0, -4), bevel=0.008, group="Pallet_Crates")
    b.add_box((0.26, -0.28, 0.30), (0.40, 0.26, 0.26), "mint", "matte", bevel=0.015, group="Pallet_Crates")
    b.add_box((-0.18, -0.06, 0.82), (0.42, 0.44, 0.30), "honey_wood_light", "matte", rot_deg=(0, 0, -6), bevel=0.018, group="Pallet_Crates")
    b.add_box((0.26, 0.04, 0.72), (0.34, 0.34, 0.30), "promo_red", "matte", rot_deg=(0, 0, 8), bevel=0.018, group="Pallet_Crates")
    b.add_box((-0.22, -0.07, 0.57), (0.06, 0.64, 0.82), "yellow", "matte", bevel=0.005, group="Pallet_Crates")
    b.add_box((0.28, 0.05, 0.52), (0.06, 0.54, 0.72), "yellow", "matte", bevel=0.005, group="Pallet_Crates")

    _, tris = b.build_and_export("env_wooden_pallet.glb")
    return tris


def main() -> None:
    results = {
        "env_gondola_shelf.glb": build_gondola_shelf(),
        "env_ether_barrel.glb": build_ether_barrel(),
        "env_promo_sign.glb": build_promo_sign(),
        "env_wooden_pallet.glb": build_wooden_pallet(),
    }
    print("ENV PROPS SUMMARY:", results)
    for name, tris in results.items():
        if tris > 5000:
            raise RuntimeError(f"{name} exceeded 5,000 tris: {tris}")


if __name__ == "__main__":
    main()
