import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from toy_helpers import (
    AssetBuilder,
    add_room_shell,
    reset_scene,
)


def add_crate_stack(
    b: AssetBuilder,
    origin: tuple[float, float, float],
    scale: float = 1.0,
    yaw_deg: float = 0.0,
    group: str = "Interior_Crates",
) -> None:
    """Place a compact pallet + 3 stylized crates at origin (Z=bottom)."""
    ox, oy, oz = origin
    rad = math.radians(yaw_deg)
    ca, sa = math.cos(rad), math.sin(rad)

    def xform(lx: float, ly: float, lz: float) -> tuple[float, float, float]:
        return (ox + (lx * ca - ly * sa) * scale, oy + (lx * sa + ly * ca) * scale, oz + lz * scale)

    b.add_box(xform(0.0, 0.0, 0.07), (1.15 * scale, 0.95 * scale, 0.14 * scale), "honey_wood", "matte", rot_deg=(0, 0, yaw_deg), bevel=0.012, segments=1, group=group)
    b.add_box(xform(-0.24, -0.05, 0.38), (0.54 * scale, 0.58 * scale, 0.48 * scale), "cream_dark", "matte", rot_deg=(0, 0, yaw_deg + 3), bevel=0.015, segments=1, group=group)
    b.add_box(xform(0.28, 0.04, 0.34), (0.44 * scale, 0.48 * scale, 0.40 * scale), "terracotta", "matte", rot_deg=(0, 0, yaw_deg - 4), bevel=0.015, segments=1, group=group)
    b.add_box(xform(-0.10, 0.02, 0.76), (0.42 * scale, 0.42 * scale, 0.28 * scale), "indigo_light", "matte", rot_deg=(0, 0, yaw_deg - 7), bevel=0.015, segments=1, group=group)


def add_freezer_door(b: AssetBuilder, hinge_pos: tuple[float, float, float], swing_deg: float) -> None:
    """Heavy insulated freezer door swung wide open so 4x3.5m doorway stays clear."""
    hx, hy, hz = hinge_pos
    rad = math.radians(swing_deg)
    dx, dy = math.cos(rad), math.sin(rad)
    cx, cy = hx + dx * 0.95, hy + dy * 0.95
    b.add_box((cx, cy, hz + 1.65), (1.85, 0.22, 3.25), "cold_tile_light", "matte", rot_deg=(0, 0, swing_deg), bevel=0.025, segments=2, group="Freezer_Doors")
    px, py = hx + dx * 1.15, hy + dy * 1.15
    b.add_cylinder((px, py, hz + 2.05), 0.28, 0.26, "cold_tile_dark", "matte", segments=14, rot_deg=(90, 0, swing_deg), bevel=0.01, bev_segments=1, group="Freezer_Doors")
    b.add_cylinder((px, py, hz + 2.05), 0.21, 0.28, "mint_light", "glass", segments=12, rot_deg=(90, 0, swing_deg), bevel=0.0, bev_segments=1, group="Freezer_Doors")
    # A pressed panel and a kick plate on each face, and the long handle
    for face in (-1, 1):
        ox, oy = -dy * 0.115 * face, dx * 0.115 * face
        b.add_box((cx + ox, cy + oy, hz + 0.34), (1.62, 0.03, 0.42), "cold_tile_dark", "matte", rot_deg=(0, 0, swing_deg), bevel=0.01, segments=1, group="Freezer_Doors")
        b.add_box((cx + ox, cy + oy, hz + 1.08), (1.62, 0.03, 0.84), "cold_tile", "matte", rot_deg=(0, 0, swing_deg), bevel=0.012, segments=1, group="Freezer_Doors")
        b.add_box((cx + ox, cy + oy, hz + 2.83), (1.62, 0.03, 0.55), "cold_tile", "matte", rot_deg=(0, 0, swing_deg), bevel=0.012, segments=1, group="Freezer_Doors")
        lx, ly = hx + dx * 1.72 - dy * 0.19 * face, hy + dy * 1.72 + dx * 0.19 * face
        b.add_cylinder((lx, ly, hz + 1.35), 0.045, 0.72, "promo_red", "matte", segments=10, bevel=0.012, bev_segments=1, group="Freezer_Doors")
        for end in (-0.27, 0.27):
            b.add_box(((lx + cx + ox + dx * 0.77) / 2, (ly + cy + oy + dy * 0.77) / 2, hz + 1.35 + end), (0.07, 0.12, 0.07), "cold_tile_dark", "matte", rot_deg=(0, 0, swing_deg), bevel=0.008, segments=1, group="Freezer_Doors")
    for hh in (0.65, 2.55):
        b.add_cylinder((hx, hy, hz + hh), 0.10, 0.24, "cold_tile_dark", "matte", segments=10, bevel=0.01, bev_segments=1, group="Freezer_Doors")


def build_module_06_cold_storage() -> int:
    """Module 06: Camara Fria (South, East connectors)."""
    reset_scene()
    b = AssetBuilder("module_06_cold_storage")
    add_room_shell(
        b,
        connectors={"South", "East"},
        floor_color="cold_tile_dark",
        wall_color="cold_tile",
        trim_color="cold_tile_dark",
        stripe_color="mint_dark",
        roof_mode="solid",
    )

    # EXTERIOR: Bulky rooftop chiller units + frosted exterior pipes + warning chevrons
    for cx, cy in ((-3.4, 2.6), (2.8, 3.2)):
        b.add_box((cx, cy, 5.50), (3.4, 2.4, 1.3), "cold_tile_light", "matte", bevel=0.04, segments=2, group="Roof_Chillers")
        b.add_box((cx, cy, 4.92), (3.7, 2.7, 0.22), "cold_tile_dark", "matte", bevel=0.02, segments=1, group="Roof_Chillers")
        # Twin chiller fan shrouds on top
        for fx in (-0.85, 0.85):
            b.add_cylinder((cx + fx, cy, 6.20), 0.62, 0.16, "cold_tile_dark", "matte", segments=14, bevel=0.015, bev_segments=1, group="Roof_Chillers")
            b.add_cylinder((cx + fx, cy, 6.22), 0.50, 0.14, "indigo_dark", "matte", segments=14, bevel=0.0, bev_segments=1, group="Roof_Chillers")
            for blade in range(4):
                b.add_box((cx + fx, cy, 6.30), (0.94, 0.17, 0.03), "mint_light", "matte", rot_deg=(14, 0, 25 + blade * 45), bevel=0.0, segments=1, group="Roof_Chillers")
        # Side cooling louvers
        for li in range(3):
            b.add_box((cx, cy - 1.22, 5.20 + li * 0.28), (2.6, 0.08, 0.12), "cold_tile_dark", "matte", bevel=0.008, segments=1, group="Roof_Chillers")
    # Connecting frosted pipes from rooftop chillers + chunky insulated coolant tank
    b.add_cylinder((-0.3, 2.9, 5.35), 0.16, 3.2, "cold_tile_light", "matte", segments=10, rot_deg=(0, 90, 0), bevel=0.0, bev_segments=1, group="Exterior_Pipes")
    b.add_cylinder((0.0, -3.2, 5.65), 1.05, 1.65, "cold_tile_light", "matte", segments=14, rot_deg=(0, 90, 0), bevel=0.03, bev_segments=1, group="Roof_Chillers")
    for tx in (-0.65, 0.65):
        b.add_torus((tx, -3.2, 5.65), 1.06, 0.06, "mint_dark", "matte", major_segs=16, minor_segs=8, rot_deg=(0, 90, 0), group="Roof_Chillers")
        b.add_box((tx, -3.2, 4.98), (0.28, 1.25, 0.36), "cold_tile_dark", "matte", bevel=0.02, segments=1, group="Roof_Chillers")
    b.add_box((0.0, -3.2, 6.72), (0.65, 0.45, 0.22), "mint_light", "emissive", bevel=0.02, segments=1, group="Exterior_Lights")
    for px in (-4.2, -3.5):
        b.add_cylinder((px, 8.15, 2.6), 0.14, 4.6, "cold_tile_light", "matte", segments=10, bevel=0.0, bev_segments=1, group="Exterior_Pipes")
        b.add_cylinder((px, 8.15, 4.9), 0.22, 0.28, "mint_light", "glass", segments=10, bevel=0.01, bev_segments=1, group="Exterior_Pipes")
    b.add_cylinder((-8.15, -2.5, 2.5), 0.14, 4.4, "cold_tile_light", "matte", segments=10, bevel=0.0, bev_segments=1, group="Exterior_Pipes")
    # Exterior frost clusters & warning beacons on doorways
    b.add_crystal_chunk((-7.9, 4.2, 0.0), 0.55, 1.35, "mint_light", "glass", rot_deg=(0, 0, 20), group="Exterior_Ice")
    b.add_crystal_chunk((-2.2, 8.0, 0.0), 0.65, 1.55, "mint_light", "glass", rot_deg=(0, 0, -15), group="Exterior_Ice")
    for i in range(6):
        col = "yellow" if i % 2 == 0 else "coral"
        b.add_box((-1.65 + i * 0.66, -8.08, 3.65), (0.60, 0.10, 0.22), col, "matte", bevel=0.01, segments=1, group="Exterior_Architecture")
        b.add_box((8.08, -1.65 + i * 0.66, 3.65), (0.10, 0.60, 0.22), col, "matte", bevel=0.01, segments=1, group="Exterior_Architecture")
    b.add_box((0.0, -8.12, 4.02), (0.56, 0.22, 0.26), "coral", "emissive", bevel=0.02, segments=1, group="Exterior_Lights")
    b.add_box((8.12, 0.0, 4.02), (0.22, 0.56, 0.26), "coral", "emissive", bevel=0.02, segments=1, group="Exterior_Lights")

    # INTERIOR: the drain and the joints of the insulated panels. Goods, snow and what hangs are
    # models of their own (cold_room.py), which the scene places.
    b.add_box((0.0, 0.0, 0.008), (1.2, 1.2, 0.016), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Floor")
    for i in range(7):
        b.add_box((0.0, -0.48 + i * 0.16, 0.018), (1.06, 0.07, 0.02), "cold_tile_light", "matte", bevel=0.005, segments=1, group="Interior_Floor")
    for i in range(-3, 4):
        b.add_box((i * 2.0 + (0.14 if i == 0 else 0.0), 7.475, 2.35), (0.07, 0.05, 3.9), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Panels")
        b.add_box((-7.475, i * 2.0, 2.35), (0.05, 0.07, 3.9), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Panels")
    for i in (2.6, 4.6, 6.4):
        b.add_box((i, -7.475, 2.35), (0.07, 0.05, 3.9), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Panels")
        b.add_box((-i, -7.475, 2.35), (0.07, 0.05, 3.9), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Panels")
        b.add_box((7.475, i, 2.35), (0.05, 0.07, 3.9), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Panels")
        b.add_box((7.475, -i, 2.35), (0.05, 0.07, 3.9), "cold_tile_dark", "matte", bevel=0.0, segments=1, group="Interior_Panels")

    add_freezer_door(b, (-2.15, -7.25, 0.0), swing_deg=110.0)
    add_freezer_door(b, (7.25, 2.15, 0.0), swing_deg=-160.0)

    # PVC strip curtains on South & East doorways
    b.add_box((0.0, -7.45, 3.35), (3.95, 0.14, 0.18), "cold_tile_dark", "matte", bevel=0.01, segments=1, group="Strip_Curtains")
    for i in range(10):
        sx = -1.75 + i * 0.39
        strip_h = 0.85 if abs(sx) < 1.1 else 2.2
        b.add_box((sx, -7.42, 3.32 - strip_h * 0.5), (0.30, 0.03, strip_h), "mint_light", "glass", rot_deg=(4, 0, 0), bevel=0.0, segments=1, group="Strip_Curtains")
    b.add_box((7.45, 0.0, 3.35), (0.14, 3.95, 0.18), "cold_tile_dark", "matte", bevel=0.01, segments=1, group="Strip_Curtains")
    for i in range(10):
        sy = -1.75 + i * 0.39
        strip_h = 0.85 if abs(sy) < 1.1 else 2.2
        b.add_box((7.42, sy, 3.32 - strip_h * 0.5), (0.03, 0.30, strip_h), "mint_light", "glass", rot_deg=(0, -4, 0), bevel=0.0, segments=1, group="Strip_Curtains")

    # Frosty ceiling light tubes + warning beacons
    b.add_box((0.0, -7.35, 3.85), (0.46, 0.16, 0.22), "coral", "emissive", bevel=0.02, segments=1, group="Interior_Lights")
    b.add_box((7.35, 0.0, 3.85), (0.16, 0.46, 0.22), "coral", "emissive", bevel=0.02, segments=1, group="Interior_Lights")
    for lx in (-2.5, 2.5):
        b.add_box((lx, 0.0, 4.08), (0.18, 3.4, 0.10), "mint_light", "emissive", bevel=0.01, segments=1, group="Interior_Lights")

    # Frozen shelving units along West & North walls
    def add_frozen_rack(cx: float, cy: float, length: float, along_x: bool) -> None:
        w, d = (length, 1.0) if along_x else (1.0, length)
        px_off, py_off = w * 0.5 - 0.08, d * 0.5 - 0.08
        for sx in (-1.0, 1.0):
            for sy in (-1.0, 1.0):
                b.add_box((cx + sx * px_off, cy + sy * py_off, 1.4), (0.12, 0.12, 2.8), "cold_tile_light", "matte", bevel=0.01, segments=1, group="Frozen_Racks")
        for sz in (0.35, 1.35, 2.35):
            b.add_box((cx, cy, sz), (w, d, 0.08), "mint_light", "matte", bevel=0.01, segments=1, group="Frozen_Racks")
            # The lip that keeps the goods in and holds their prices
            lip = (w + 0.02, 0.05, 0.14) if along_x else (0.05, d + 0.02, 0.14)
            at = (cx, cy - d * 0.5, sz + 0.02) if along_x else (cx + w * 0.5, cy, sz + 0.02)
            b.add_box(at, lip, "cold_tile_light", "matte", bevel=0.012, segments=1, group="Frozen_Racks")
            for i in range(int(length / 0.8)):
                off = -length * 0.5 + 0.55 + i * 0.8
                tag = (cx + off, cy - d * 0.5 - 0.03, sz + 0.02) if along_x else (cx + w * 0.5 + 0.03, cy + off, sz + 0.02)
                b.add_box(tag, (0.2, 0.012, 0.09) if along_x else (0.012, 0.2, 0.09), "yellow" if i % 3 else "promo_red", "matte", bevel=0.0, segments=1, group="Frozen_Racks")
            # Ice hangs from the lip
            for i in range(int(length / 0.55)):
                off = -length * 0.5 + 0.2 + i * 0.55 + 0.1 * math.sin(i * 2.7 + sz)
                drop = 0.13 + 0.09 * math.sin(i * 1.9 + sz * 3.0 + length)
                tip = (cx + off, cy - d * 0.5, sz - 0.05 - drop * 0.5) if along_x else (cx + w * 0.5, cy + off, sz - 0.05 - drop * 0.5)
                b.add_cylinder(tip, 0.008, drop, "mint_light", "glass", segments=5, radius_top=0.035, bevel=0.0, bev_segments=1, group="Frozen_Ice")

    add_frozen_rack(-6.3, 0.5, 4.6, along_x=False)
    add_frozen_rack(-6.3, -4.6, 3.2, along_x=False)
    add_frozen_rack(-1.5, 6.3, 4.8, along_x=True)
    add_frozen_rack(3.8, 6.3, 3.4, along_x=True)

    # Blocks of ice around what the scene puts in them. They start off the floor: two faces in
    # one plane flicker.
    for idx, (ix, iy, r, h) in enumerate(((-3.6, 3.2, 0.85, 1.65), (-3.8, -1.2, 0.72, 1.35), (2.2, 3.6, 0.82, 1.50))):
        b.add_crystal_chunk((ix, iy, 0.03), r, h, "mint_light", "glass", rot_deg=(0, 0, idx * 25), group="Frozen_Ice")
    # Puddles that froze where they stood.
    for px, py, long, turn in ((0.5, -3.4, 1.45, 20), (-1.5, 2.9, 1.3, 75), (4.6, -0.9, 1.5, -35), (-4.5, 0.5, 1.2, 10)):
        rim = [(math.cos(math.tau * k / 14) * long * (1 + 0.13 * math.sin(k * 2.3 + turn)),
                math.sin(math.tau * k / 14) * long * 0.68 * (1 + 0.16 * math.cos(k * 3.1 + turn))) for k in range(14)]
        b.add_prism(rim, 0.006, 0.022, "mint_light", "glass", center=(px, py, 0.0), rot_deg=(0, 0, turn), bevel=0.0, group="Frozen_Ice")

    # Interior ceiling refrigeration blower + frosty pipes + icicles
    b.add_box((0.0, 6.0, 3.65), (4.2, 1.4, 1.0), "cold_tile_light", "matte", bevel=0.05, segments=2, group="Interior_Chiller")
    b.add_box((0.0, 5.98, 3.12), (4.0, 1.5, 0.08), "cold_tile_dark", "matte", bevel=0.015, segments=1, group="Interior_Chiller")
    for fx in (-1.1, 1.1):
        b.add_cylinder((fx, 5.27, 3.65), 0.43, 0.12, "cold_tile_dark", "matte", segments=18, rot_deg=(90, 0, 0), bevel=0.02, bev_segments=1, group="Interior_Chiller")
        b.add_cylinder((fx, 5.22, 3.65), 0.35, 0.06, "mint", "emissive", segments=18, rot_deg=(90, 0, 0), bevel=0.0, bev_segments=1, group="Interior_Lights")
        for blade in range(3):
            b.add_box((fx, 5.18, 3.65), (0.64, 0.02, 0.15), "indigo_dark", "matte", rot_deg=(12, blade * 60 + 20, 0), bevel=0.0, segments=1, group="Interior_Chiller")
        b.add_cylinder((fx, 5.16, 3.65), 0.09, 0.06, "cold_tile_light", "matte", segments=10, rot_deg=(90, 0, 0), bevel=0.01, bev_segments=1, group="Interior_Chiller")
        for ring in (0.2, 0.34):
            b.add_torus((fx, 5.13, 3.65), ring, 0.012, "cold_tile_light", "matte", major_segs=16, minor_segs=4, rot_deg=(90, 0, 0), group="Interior_Chiller")
    for lx in (-0.45, -0.15, 0.15, 0.45):
        b.add_box((lx, 5.28, 3.65), (0.16, 0.03, 0.7), "cold_tile", "matte", bevel=0.008, segments=1, group="Interior_Chiller")
    # Its pipes run along the ceiling to the corner
    for px, pz, col in ((2.3, 3.95, "cold_tile_light"), (2.3, 3.72, "coral_dark")):
        b.add_cylinder((4.75, 7.3 if pz > 3.8 else 7.34, pz), 0.07, 5.3, col, "matte", segments=8, rot_deg=(0, 90, 0), bevel=0.0, bev_segments=1, group="Interior_Chiller")
        for cx in (3.1, 5.1, 7.1):
            b.add_box((cx, 7.36, pz), (0.09, 0.24, 0.2), "cold_tile_dark", "matte", bevel=0.01, segments=1, group="Interior_Chiller")
    # Icicles in threes, from the beams and from the tray under the blower
    for ix, iy, iz, ih in ((-4.0, 2.0, 4.22, 0.62), (-4.0, -2.5, 4.22, 0.5), (-4.0, -5.6, 4.22, 0.58), (4.0, 3.0, 4.22, 0.64), (4.0, -1.4, 4.22, 0.52),
                           (4.0, -4.8, 4.22, 0.6), (-1.9, 5.26, 3.1, 0.34), (1.9, 5.26, 3.1, 0.3)):
        for side, share in ((0.0, 1.0), (-0.17, 0.55), (0.15, 0.7)):
            tall = ih * share
            shift = (side, 0.0) if iy > 5.0 else (0.0, side)
            b.add_cylinder((ix + shift[0], iy + shift[1], iz - tall * 0.5), 0.012, tall, "mint_light", "glass", segments=6, radius_top=0.05 + 0.05 * share, bevel=0.0, bev_segments=1, group="Frozen_Ice")

    _, tris = b.build_and_export("module_06_cold_storage.glb")
    return tris


def build_module_07_stockroom() -> int:
    """Module 07: Estoque (South, North, West connectors + sawtooth industrial roof)."""
    reset_scene()
    b = AssetBuilder("module_07_stockroom")
    add_room_shell(
        b,
        connectors={"South", "North", "West"},
        floor_color="cold_tile",
        wall_color="cream_dark",
        trim_color="terracotta_dark",
        stripe_color="yellow",
        roof_mode="solid",
    )

    # EXTERIOR: 3 pitched industrial sawtooth roof bays rising toward north-facing clerestory glass
    for sy in (-4.4, 0.0, 4.4):
        b.add_box((0.0, sy, 5.42), (13.8, 3.05, 0.20), "terracotta_dark", "matte", rot_deg=(21.0, 0, 0), bevel=0.02, segments=1, group="Roof_Sawtooth")
        # Vertical north-facing clerestory frosted window strip + frame
        b.add_box((0.0, sy + 1.42, 5.42), (13.8, 0.18, 1.08), "mint_light", "glass", bevel=0.0, segments=1, group="Roof_Sawtooth_Glass")
        for mx in (-6.85, -3.4, 0.0, 3.4, 6.85):
            b.add_box((mx, sy + 1.42, 5.42), (0.24, 0.24, 1.18), "cold_tile_dark", "matte", bevel=0.015, segments=1, group="Roof_Sawtooth")
        # Sloped side triangular gable caps closing each sawtooth bay
        for gx in (-6.85, 6.85):
            b.add_box((gx, sy + 0.55, 5.25), (0.22, 1.9, 0.85), "terracotta", "matte", bevel=0.015, segments=1, group="Roof_Sawtooth")
    # Rooftop turbine exhaust vents seated flush on top ridge + galvanized duct
    for vx in (-4.6, 4.6):
        b.add_cylinder((vx, -3.2, 6.08), 0.50, 0.52, "cold_tile_light", "matte", segments=12, bevel=0.015, bev_segments=1, group="Roof_Vents")
        b.add_sphere((vx, -3.2, 6.42), 0.46, "cold_tile_light", "matte", scale=(1.0, 1.0, 0.72), u_segs=12, v_segs=8, group="Roof_Vents")
    b.add_box((5.2, 1.2, 5.30), (1.1, 3.2, 0.65), "cold_tile", "matte", bevel=0.02, segments=1, group="Roof_Vents")
    # Yellow bollard guards & industrial floodlights over doorways
    for dx, dy in ((0.0, -8.12), (0.0, 8.12)):
        b.add_box((dx, dy, 4.02), (0.75, 0.24, 0.24), "amber", "emissive", bevel=0.015, segments=1, group="Exterior_Lights")
    b.add_box((-8.12, 0.0, 4.02), (0.24, 0.75, 0.24), "amber", "emissive", bevel=0.015, segments=1, group="Exterior_Lights")

    # INTERIOR: the ribbed sheets of the ceiling
    for i in range(16):
        b.add_box((-7.03 + i * 0.9375, 0.0, 4.475), (0.84, 14.9, 0.05), "cream_dark" if i % 2 else "cream", "matte", bevel=0.012, segments=1, group="Interior_Ceiling")
    # Warehouse yellow safety walkway stripes
    for sx in (-2.15, 2.15):
        b.add_box((sx, 0.0, 0.01), (0.16, 14.5, 0.02), "yellow", "matte", bevel=0.005, segments=1, group="Interior_Floor")
    for sy in (-2.15, 2.15):
        b.add_box((-4.7, sy, 0.01), (5.2, 0.16, 0.02), "yellow", "matte", bevel=0.005, segments=1, group="Interior_Floor")

    # Hazard bars where the ramp of the catwalk lands, and the bays of the floor pallets
    for i in range(6):
        b.add_box((3.55 + i * 0.3, -7.24, 0.01), (0.14, 0.42, 0.02), "yellow" if i % 2 else "indigo_dark", "matte", rot_deg=(0, 0, -28), bevel=0.0, segments=1, group="Interior_Floor")
    for bx, by in ((-3.8, 4.8), (-3.9, -4.6)):
        for cx, cy, sx, sy in ((0.0, 0.85, 1.9, 0.08), (0.0, -0.85, 1.9, 0.08), (0.91, 0.0, 0.08, 1.62), (-0.91, 0.0, 0.08, 1.62)):
            b.add_box((bx + cx, by + cy, 0.01), (sx, sy, 0.02), "cream_light", "matte", bevel=0.0, segments=1, group="Interior_Floor")

    # Tall industrial pallet racks
    def add_pallet_rack(cx: float, cy: float, length: float) -> None:
        d = 1.3
        for px in (-d * 0.5 + 0.08, d * 0.5 - 0.08):
            for py in (-length * 0.5 + 0.08, 0.0, length * 0.5 - 0.08):
                b.add_box((cx + px, cy + py, 1.85), (0.14, 0.14, 3.7), "terracotta", "matte", bevel=0.012, segments=1, group="Pallet_Racks")
        for sz in (1.2, 2.4, 3.5):
            for px in (-d * 0.5 + 0.08, d * 0.5 - 0.08):
                b.add_box((cx + px, cy, sz), (0.10, length, 0.12), "amber", "matte", bevel=0.01, segments=1, group="Pallet_Racks")
            b.add_box((cx, cy, sz + 0.06), (d - 0.1, length - 0.1, 0.06), "honey_wood_dark", "matte", bevel=0.008, segments=1, group="Pallet_Racks")
        # Feet, the guards of the front posts and the braces of the ends
        front = -1.0 if cx > 0 else 1.0
        for py in (-length * 0.5 + 0.08, 0.0, length * 0.5 - 0.08):
            for px in (-d * 0.5 + 0.08, d * 0.5 - 0.08):
                b.add_box((cx + px, cy + py, 0.02), (0.24, 0.24, 0.04), "cold_tile_dark", "matte", bevel=0.008, segments=1, group="Pallet_Racks")
            b.add_box((cx + front * (d * 0.5 - 0.06), cy + py, 0.3), (0.2, 0.2, 0.52), "yellow", "matte", bevel=0.02, segments=1, group="Pallet_Racks")
        for py in (-length * 0.5 + 0.08, length * 0.5 - 0.08):
            for low, lean in ((0.65, 46.0), (1.8, -46.0), (2.95, 46.0)):
                b.add_box((cx, cy + py, low), (1.42, 0.05, 0.07), "terracotta_dark", "matte", rot_deg=(0, lean, 0), bevel=0.008, segments=1, group="Pallet_Racks")
        for sz in (1.2, 2.4, 3.5):
            for i in range(int(length)):
                b.add_box((cx + front * d * 0.5, cy - length * 0.5 + 0.75 + i * 1.0, sz), (0.015, 0.3, 0.1), "cream_light", "matte", bevel=0.0, segments=1, group="Pallet_Racks")

    add_pallet_rack(6.2, -3.2, 5.2)
    add_pallet_rack(6.2, 3.2, 5.2)
    add_pallet_rack(-6.2, 4.8, 3.8)
    add_pallet_rack(-6.2, -4.8, 3.8)

    # Elevated catwalk bridge + ramp + railings
    b.add_box((4.3, 1.2, 2.40), (1.7, 9.6, 0.16), "cold_tile_dark", "matte", bevel=0.02, segments=1, group="Catwalk")
    for py in (-3.2, 1.2, 5.6):
        b.add_cylinder((3.55, py, 1.2), 0.10, 2.4, "terracotta_dark", "matte", segments=10, bevel=0.01, bev_segments=1, group="Catwalk")
        b.add_cylinder((5.05, py, 1.2), 0.10, 2.4, "terracotta_dark", "matte", segments=10, bevel=0.01, bev_segments=1, group="Catwalk")
    b.add_box((3.50, 1.2, 3.35), (0.08, 9.6, 0.08), "yellow", "matte", bevel=0.01, segments=1, group="Catwalk")
    b.add_box((3.50, 1.2, 2.90), (0.06, 9.6, 0.06), "yellow", "matte", bevel=0.01, segments=1, group="Catwalk")
    for py in (-3.2, -1.0, 1.2, 3.4, 5.8):
        b.add_box((3.50, py, 2.92), (0.08, 0.08, 0.96), "yellow", "matte", bevel=0.01, segments=1, group="Catwalk")
    b.add_box((4.3, -5.0, 1.20), (1.5, 4.0, 0.14), "cold_tile_dark", "matte", rot_deg=(36.8, 0, 0), bevel=0.015, segments=1, group="Catwalk")

    for i in range(19):
        b.add_box((4.3, -3.35 + i * 0.506, 2.485), (1.5, 0.3, 0.02), "cold_tile", "matte", bevel=0.0, segments=1, group="Catwalk")
    for i in range(9):
        along = -1.7 + i * 0.42
        b.add_box((4.3, -5.0 + along * 0.8 - 0.045, 1.2 + along * 0.6 + 0.062), (1.3, 0.06, 0.03), "yellow", "matte", rot_deg=(36.8, 0, 0), bevel=0.006, segments=1, group="Catwalk")
    for px in (3.55, 5.05):
        for py in (-3.2, 1.2, 5.6):
            b.add_cylinder((px, py, 0.05), 0.2, 0.1, "cold_tile_dark", "matte", segments=10, bevel=0.015, bev_segments=1, group="Catwalk")
        for py, lean in ((-2.72, 45.0), (0.72, -45.0), (1.68, 45.0), (5.12, -45.0)):
            b.add_box((px, py, 1.92), (0.07, 1.34, 0.07), "terracotta_dark", "matte", rot_deg=(lean, 0, 0), bevel=0.01, segments=1, group="Catwalk")

    for lx, ly in ((0.0, -3.2), (0.0, 3.2), (-4.0, 0.0)):
        b.add_cylinder((lx, ly, 4.27), 0.025, 0.42, "cold_tile_dark", "matte", segments=6, bevel=0.0, bev_segments=1, group="Pendant_Lamps")
        b.add_cylinder((lx, ly, 4.07), 0.1, 0.12, "cold_tile_dark", "matte", segments=10, bevel=0.015, bev_segments=1, group="Pendant_Lamps")
        b.add_cylinder((lx, ly, 3.95), 0.38, 0.22, "mint_dark", "matte", segments=16, radius_top=0.14, bevel=0.01, bev_segments=1, group="Pendant_Lamps")
        b.add_torus((lx, ly, 3.84), 0.38, 0.022, "cream_light", "matte", major_segs=16, minor_segs=5, group="Pendant_Lamps")
        b.add_sphere((lx, ly, 3.82), 0.16, "amber", "emissive", u_segs=10, v_segs=8, group="Interior_Lights")

    _, tris = b.build_and_export("module_07_stockroom.glb")
    return tris


def main() -> None:
    results = {
        "module_06_cold_storage.glb": build_module_06_cold_storage(),
        "module_07_stockroom.glb": build_module_07_stockroom(),
    }
    print("MODULES 6-7 SUMMARY:", results)
    for name, tris in results.items():
        if tris > 40000:
            raise RuntimeError(f"{name} exceeded 40,000 tris: {tris}")


if __name__ == "__main__":
    main()
