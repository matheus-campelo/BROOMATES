"""Module 5, aisle C, the gifts. Its landmark is the Rift that opened in the floor, and the bridge over it."""

import math
import random

from kit import ball, box, rod, slab, smooth_to, tube, turned

import build_modules_batch as market
import mesh_kit
from goods import decal, frame, moved, plate
from shelving import gondola, stock_gondola
from shell import Room

GIFTS = ["gift_red", "gift_indigo", "gift_cream"]
POTIONS = ["potion_violet", "potion_green", "potion_coral"]
CANDLES = ["candle_cream", "candle_coral"]
BRIDGE_X = 3.0
## The middles of the showcases and how they are turned, as in the scene.
SHOWCASES = (((5.6, 5.0), 180), ((5.6, -5.0), 0), ((-4.6, -5.2), 90))
## The layers of the rock around the Rift, from the floor down to its bed: how high, how far back and in what tone.
LAYERS = ((0.3, 0.05, "terracotta_dark"), (0.42, 0.0, "terracotta"), (0.28, 0.1, "wood_honey_dark"), (0.46, 0.02, "terracotta_dark"))


def build():
    room = Room(105, ("North", "South", "West"), "indigo_light")
    _floor(room)
    _roof(room)
    _bridge(room)
    _barrier(room)
    where = frame((-4.6, 0, 4.6))
    room.fittings += moved(gondola(room.rng, 3.2, "cream_dark", "indigo"), where)
    stock_gondola(room.stock, (["plush", "gift_indigo"], GIFTS, POTIONS + CANDLES, GIFTS + CANDLES), 3.2, where, full=0.74)
    for index, ((x, z), turn) in enumerate(SHOWCASES):
        _showcase(room, index, frame((x, 0, z), (0, turn, 0)))
    _crate(room)
    for x, z, name in ((-2.3, 2.9, "gift_red"), (-5.6, -2.6, "potion_green"), (1.2, 5.0, "gift_cream"), (-1.2, -5.6, "candle_coral"),
                       (-6.6, 2.4, "potion_coral"), (4.4, -6.6, "candle_cream")):
        room.stock.scatter(name, (x, 0.0 if "gift" in name else 0.07, z), (0 if "gift" in name else 90,
                                                                            room.rng.uniform(0, 360), 0))
    room.save("module_05_aisle_c", "AisleC", floor="FloorAndRift", roof="TornRoofAndHVAC")


def _floor(room):
    """Four slabs around the Rift, x from 0.5 to 5.5 and z from -2.7 to 2.7, and its bed with the crystals."""
    areas = [(-8, -8, 0.5, 8), (0.5, -8, 5.5, -2.7), (0.5, 2.7, 5.5, 8), (5.5, -8, 8, 8)]
    room.tiles(areas, "cream_dark", "terracotta_light")
    for x0, z0, x1, z1 in areas:
        room.floor.append(box((x1 - x0, 0.5, z1 - z0), ((x0 + x1) / 2, -0.262, (z0 + z1) / 2), "tile_cold", rounds=2))
    room.floor.append(box((5.4, 0.35, 5.6), (3.0, -1.75, 0), "indigo_dark", rounds=2))
    room.cliff += mesh_kit.make_rock_underside("c_under", 5.8, 5.8, 4.4, (0.0, 0.0), seed=105, tone_main="terracotta",
                                               tone_dark="terracotta_dark", ring_count=8, include_pipes=True)
    for middle, turn, long in (((5.5, 0, 0), -90, 5.6), ((3.15, 0, -2.6), 0, 5.1), ((3.15, 0, 2.6), 180, 5.1)):
        room.floor += moved(_rift_side(long), frame(middle, (0, turn, 0)))
    rng = room.rng
    for x, y, z, high, lean in ((1.1, -0.6, 0.3, 1.05, 10), (0.9, -0.6, -0.35, 0.7, 24), (1.45, -0.65, 0.05, 0.62, -22),
                                (1.0, -0.6, 1.75, 0.66, 16), (1.5, -0.6, -1.9, 0.6, -14), (4.35, -1.55, 0.46, 0.95, 8),
                                (4.9, -1.6, -0.5, 0.9, -12), (4.7, -1.6, 1.6, 0.8, 16), (5.1, -1.6, -1.8, 0.7, -8),
                                (4.35, -1.55, -1.3, 0.55, 20), (1.25, -0.6, -1.05, 0.5, 30)):
        r = 0.1 + high * 0.1
        tone = rng.choice(("indigo", "indigo_light", "player_blue"))
        room.floor.append(smooth(turned(((r * 0.7, 0), (r, high * 0.3), (r * 0.82, high * 0.72), (0.012, high)),
                                        (x, y, z), tone, sides=6, mat="emissive", turn=(rng.uniform(-10, 10), 0, lean))))
    for x in (0.52, 5.48):
        for k in range(6):
            # The torn edge of the floor, with its iron.
            z = -2.3 + k * 0.92 + rng.uniform(-0.2, 0.2)
            inward = 1 if x < 3 else -1
            room.fittings.append(box((0.3, 0.16, rng.uniform(0.4, 0.75)), (x + inward * 0.04, -0.13 - 0.05 * (k % 2), z),
                                     "tile_cold", bevel=0.03, turn=(0, rng.uniform(-14, 14), inward * rng.uniform(-22, -6))))
            if k % 2:
                room.fittings.append(tube([(x, -0.2, z), (x + inward * 0.35, -0.24, z + 0.05), (x + inward * 0.5, -0.4, z)],
                                          0.022, "terracotta_dark", sides=5, mat="metal"))


def _rift_side(long):
    """Broken layers of rock, seen from +z. They start on the solid of the floor, z 0, and go back from it."""
    # Its own, so the goods of the aisle stay where they fell.
    rng = random.Random(int(long * 10))
    parts, top = [], -0.44
    for high, back, tone in LAYERS:
        front, x = [], -long / 2
        while x < long / 2:
            front.append((x, back + rng.uniform(0.0, 0.13)))
            x += rng.uniform(0.28, 0.62)
        front.append((long / 2, back))
        parts.append(smooth(slab(front + [(long / 2, 0.3), (-long / 2, 0.3)], high + 0.02, (0, top - high / 2, 0), tone,
                                 bevel=0.035, turn=(-90, 0, 0))))
        top -= high
    return parts


def smooth(crystal):
    smooth_to(crystal, 20)
    return crystal


def _bridge(room):
    """Of planks, 2.2 m wide, with a gate of lamps at each end that is seen over the shelves."""
    rng, parts = room.rng, []
    for side in (-1, 1):
        x = BRIDGE_X + side * 1.0
        parts.append(box((0.18, 0.24, 6.4), (x, -0.06, 0), "wood_honey_dark", bevel=0.02))
        for k in range(5):
            z = (k - 2) * 1.28
            parts.append(rod(0.055, 0.98, (x, 0.54, z), "yellow_market", sides=8))
            parts.append(rod(0.06, 0.12, (x, 0.72, z), "indigo_dark", sides=8, bevel=0.0))
        parts.append(box((0.1, 0.08, 5.3), (x, 1.0, 0), "yellow_market", bevel=0.02))
        parts.append(box((0.05, 0.1, 5.2), (x, 0.52, 0), "wood_honey", bevel=0.012))
        for end in (-1, 1):
            parts.append(box((0.13, 2.75, 0.13), (x + side * 0.02, 1.37, end * 2.68), "wood_honey_dark", bevel=0.02))
            parts.append(ball(0.1, (x + side * 0.02, 2.82, end * 2.68), "amber_light", sides=8, rings=6, mat="emissive_warm"))
    for end in (-1, 1):
        parts.append(box((2.5, 0.14, 0.12), (BRIDGE_X, 2.62, end * 2.68), "wood_honey", bevel=0.025, turn=(0, 0, end * 1.5)))
    for k in range(12):
        tone = ("wood_honey", "wood_honey_light", "wood_honey_dark")[k % 3]
        parts.append(box((2.12 + rng.uniform(-0.08, 0.08), 0.07, 0.49), (BRIDGE_X + rng.uniform(-0.03, 0.03), 0.045, (k - 5.5) * 0.53),
                         tone, bevel=0.014, turn=(0, rng.uniform(-2, 2), 0)))
    room.fittings += parts


def _barrier(room):
    """A fence of boards in stripes, 4.8 m along the Rift, and a cone at each end."""
    x = 0.35
    parts = []
    for z in (-2.2, 0, 2.2):
        parts.append(box((0.08, 0.84, 0.1), (x, 0.42, z), "tile_cold_dark", bevel=0.014))
        parts.append(box((0.34, 0.05, 0.12), (x, 0.025, z), "tile_cold_dark", bevel=0.012))
        parts.append(ball(0.06, (x, 0.87, z), "amber", sides=8, rings=5, mat="emissive_warm"))
    for y in (0.34, 0.7):
        parts.append(box((0.05, 0.22, 4.8), (x - 0.03, y, 0), "cream_light", bevel=0.012))
        for k in range(8):
            low = (k - 4) * 0.6 + 0.04
            for side in (-1, 1):
                leaning = [(low, -0.1), (low + 0.28, -0.1), (low + 0.48, 0.1), (low + 0.2, 0.1)]
                parts.append(slab(leaning, 0.006, (x - 0.03 + side * 0.028, y, 0), "red_promo", bevel=0.0, turn=(0, side * 90, 0)))
    for z in (-2.4, 2.4):
        cone = turned(((0.15, 0.04), (0.11, 0.2), (0.075, 0.36), (0.035, 0.54), (0.028, 0.56)), (0.25, 0, z), "coral", sides=12)
        parts.append(cone)
        parts.append(turned(((0.114, 0.2), (0.078, 0.36)), (0.25, 0, z), "cream_light", sides=12, scale=(1.05, 1, 1.05)))
        parts.append(box((0.38, 0.05, 0.38), (0.25, 0.025, z), "coral_dark", bevel=0.016))
    room.fittings += parts


def _showcase(room, index, where):
    """A plinth of 1.65 x 0.93 x 1.15 m with a broken glass case, and what the thief left in it."""
    rng = room.rng
    parts = [box((1.5, 0.12, 1.0), (0, 0.06, 0), "indigo_dark", bevel=0.016),
             box((1.5, 0.74, 1.0), (0, 0.48, 0), "terracotta", bevel=0.03, rounds=2),
             box((1.65, 0.1, 1.15), (0, 0.88, 0), "wood_honey", bevel=0.03, rounds=2),
             box((0.8, 0.13, 0.56), (0, 0.99, 0), "indigo", bevel=0.05, rounds=2, turn=(0, rng.uniform(-9, 9), 0))]
    for side in (-1, 1):
        parts.append(plate((1.2, 0.5), 0.06, 0.03, (0, 0.24, side * 0.505), "terracotta_light", bevel=0.01))
        parts.append(moved([plate((0.7, 0.5), 0.06, 0.03, (0, 0, 0), "terracotta_light", bevel=0.01)],
                           frame((side * 0.755, 0.24, 0), (0, 90, 0)))[0])
        for end in (-1, 1):
            parts.append(rod(0.028, 0.72, (side * 0.75, 1.28, end * 0.5), "gold_sky", sides=8, mat="metal"))
            parts.append(ball(0.05, (side * 0.75, 1.66, end * 0.5), "gold_sky_light", sides=8, rings=5))
        parts.append(rod(0.018, 1.0, (side * 0.75, 1.62, 0), "gold_sky", sides=6, mat="metal", turn=(90, 0, 0)))
    parts.append(rod(0.018, 1.5, (0, 1.62, -0.5), "gold_sky", sides=6, mat="metal", turn=(0, 0, 90)))
    parts.append(slab([(-0.17, -0.06), (0.17, -0.06), (0.17, 0.06), (-0.17, 0.06)], 0.02, (0, 0.89, 0.585), "gold_sky", bevel=0.005))
    parts += (_crystal_ball, _trophy, _print)[index]()
    room.fittings += moved(parts, where)
    panes = [slab([(-0.72, 0), (0.72, 0), (0.72, 0.68), (-0.72, 0.68)], 0.012, (0, 0.94, -0.5), "mint_light", bevel=0.0, mat="glass"),
             slab([(-0.47, 0), (0.47, 0), (0.47, 0.34), (0.1, 0.62), (-0.47, 0.68)], 0.012, (-0.75, 0.94, 0), "mint_light",
                  bevel=0.0, mat="glass", turn=(0, 90, 0)),
             slab([(-0.47, 0), (0.47, 0), (0.47, 0.68), (-0.47, 0.68)], 0.012, (0.75, 0.94, 0), "mint_light", bevel=0.0,
                  mat="glass", turn=(0, 90, 0)),
             slab([(-0.72, 0), (0.72, 0), (0.72, 0.5), (0.52, 0.16), (0.2, 0.24), (-0.1, 0.07), (-0.44, 0.3), (-0.72, 0.58)], 0.012,
                  (0, 0.94, 0.5), "mint_light", bevel=0.0, mat="glass")]
    for _ in range(4):
        wide = rng.uniform(0.1, 0.2)
        panes.append(slab([(-wide, -wide * 0.5), (wide * 0.8, -wide * 0.3), (0, wide)], 0.012,
                          (rng.uniform(-0.7, 0.7), 0.008, rng.uniform(0.68, 1.05)), "mint_light", bevel=0.0, mat="glass",
                          turn=(-90, 0, rng.uniform(0, 360))))
    room.glass += moved(panes, where)


def _crystal_ball():
    return [turned(((0.17, 0), (0.15, 0.04), (0.08, 0.08), (0.12, 0.12)), (0, 1.05, 0), "gold_sky", sides=12),
            ball(0.17, (0, 1.3, 0), "indigo_light", sides=14, rings=9, mat="emissive")]


def _trophy():
    """The pigeon of the year, in gold, fallen on its side."""
    parts = [box((0.26, 0.1, 0.26), (0, 0.05, 0), "indigo_dark", bevel=0.016),
             turned(((0.05, 0.1), (0.035, 0.16), (0.05, 0.2)), (0, 0, 0), "gold_sky", sides=10),
             ball(0.12, (0, 0.28, 0), "gold_sky", sides=12, rings=8, scale=(0.85, 0.9, 1.15)),
             ball(0.075, (0, 0.41, 0.08), "gold_sky_light", sides=10, rings=7),
             turned(((0.022, 0), (0.003, 0.06)), (0, 0.4, 0.15), "amber", sides=6, turn=(90, 0, 0)),
             slab([(-0.05, 0), (0.05, 0), (0.09, 0.2), (-0.09, 0.2)], 0.03, (0, 0.28, -0.11), "gold_sky", bevel=0.01, turn=(-68, 0, 0))]
    for side in (-1, 1):
        parts.append(ball(0.09, (side * 0.1, 0.3, -0.01), "gold_sky_dark", sides=8, rings=5, scale=(0.35, 0.7, 1.2)))
    return moved(parts, frame((0.16, 1.16, 0.03), (0, 24, 82)))


def _print():
    """Nothing but the mark of what was there, with a feather on it."""
    return [turned(((0.17, 0), (0.17, 0.006)), (0, 1.053, 0), "indigo_dark", sides=14),
            slab([(0, -0.15), (0.045, -0.02), (0.03, 0.12), (0, 0.16), (-0.03, 0.12), (-0.045, -0.02)], 0.01, (0.05, 1.07, 0.03),
                 "cream_light", bevel=0.0, turn=(-90, 0, 35))]


def _crate(room):
    where = frame((5.8, 0, -1.2), (0, 20, 0))
    parts = [box((0.66, 0.66, 0.66), (0, 0.36, 0), "wood_honey_dark", bevel=0.01)]
    for side in (-1, 1):
        for k in range(3):
            y = 0.13 + k * 0.23
            tone = "wood_honey_light" if k == 1 else "wood_honey"
            parts.append(box((0.72, 0.19, 0.04), (0, y, side * 0.34), tone, bevel=0.01))
            parts.append(box((0.04, 0.19, 0.66), (side * 0.34, y, 0), tone, bevel=0.01))
        parts.append(box((0.72, 0.05, 0.2), (0, 0.7, side * 0.24), "wood_honey", bevel=0.01))
        parts.append(decal((0.3, 0.16), (0, 0.36, side * 0.366), "red_promo", turn=(0, 0 if side > 0 else 180, 0)))
    parts.append(box((0.72, 0.05, 0.2), (0, 0.7, 0), "wood_honey_light", bevel=0.01))
    room.fittings += moved(parts, where)
    room.stock.put("plush", where @ frame((0, 0.725, 0), (0, -115, 0)))


def _roof(room):
    roof = room.roof
    roof.append(box((6.4, 0.28, 15.6), (-4.6, 5.14, 0), "tile_cold_dark", rounds=2))
    for z in (-5.5, 5.5):
        roof.append(box((9.2, 0.28, 4.6), (3.2, 5.14, z), "tile_cold_dark", rounds=2))
    market._build_torn_skylight_trusses(roof, -1.4, 7.6, -3.2, 3.2, z_roof=5.14, prefix="aislec_sky")
    market._build_rooftop_hvac(roof, (-4.8, -4.8, 5.28), prefix="c_hvac")
    for x, z in ((-5.0, 5.0), (-5.0, -4.0), (4.6, -5.6)):
        room.lamp((x, 4.74, z), 90)
    room.lamp((4.6, 4.74, 5.6), 90, lit=False, fallen=36)
    for x in (-1.2, 1.2):
        roof.append(tube([(x, 4.26, 0), (x, 4.88, 0)], 0.02, "tile_cold_dark", sides=5))
    for z in (-1.1, 1.1):
        roof.append(tube([(-1.62, 4.26, z), (-1.62, 5.02, z)], 0.02, "tile_cold_dark", sides=5))
