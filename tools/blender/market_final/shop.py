"""The shop of module_01_parking_lot.tscn. Its points are the ones of the Shop node: the street is at
+z, and the front wall is at z 3.

  blender --background --factory-startup --python tools/blender/market_final/shop.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from stock import awning, band, block, bottle, can, crate, disc, drum, loaf, pineapple, row, sheet  # noqa: E402
from kit import ball, box, fresh, rod, save, shape, slab, smooth_to, tube  # noqa: E402

FRONT = 3.0
## The windows: how far from the door, half of their width, and from where to where up.
WINDOWS = (6.0, 11.2)
HALF, LOW, HIGH = 2.05, 1.05, 3.45
## How deep the goods stand.
DEEP = 0.58
## The collider of an awning, in its own axes, and how it leans.
AWNING_WIDE, AWNING_DEEP, AWNING_LEAN = 12.96, 2.0, 20.0
STRIPES = 8


def facade():
    fresh(210)
    walls, trim = [block((4, 3.4, 6), (0, 5.3, 0), "mint")], []
    for side in (-1, 1):
        walls += [block((13, 7, 6 - DEEP - 0.02), (side * 8.5, 3.5, -(DEEP + 0.02) / 2), "mint"),
                  block((13, LOW, DEEP + 0.02), (side * 8.5, LOW / 2, FRONT - DEEP / 2), "mint"),
                  block((13, 7 - HIGH, DEEP + 0.02), (side * 8.5, (7 + HIGH) / 2, FRONT - DEEP / 2), "mint")]
        for x0, x1 in ((2, WINDOWS[0] - HALF), (WINDOWS[0] + HALF, WINDOWS[1] - HALF), (WINDOWS[1] + HALF, 15)):
            walls.append(block((x1 - x0, HIGH - LOW, DEEP + 0.02), (side * (x0 + x1) / 2, (LOW + HIGH) / 2, FRONT - DEEP / 2), "mint"))
        trim += [box((13.0, 0.6, 0.2), (side * 8.62, 0.3, FRONT + 0.06), "mint_dark", bevel=0.03),
                 box((0.16, 0.6, 6.2), (side * 15.04, 0.3, 0), "mint_dark", bevel=0.03),
                 box((0.34, 6.9, 0.2), (side * 2.18, 3.45, FRONT + 0.04), "cream", bevel=0.03),
                 box((0.4, 6.3, 0.2), (side * 14.86, 3.7, FRONT + 0.04), "cream", bevel=0.03),
                 box((0.44, 3.2, 0.14), (side * 8.6, 2.15, FRONT + 0.04), "cream_dark", bevel=0.03),
                 block((0.1, 0.3, 5.9), (side * 15.02, 4.0, 0), "red_promo"),
                 block((0.1, 0.3, 5.9), (side * 15.02, 4.45, 0), "cream")]
    trim += [box((4.1, 0.34, 0.24), (0, 3.78, FRONT + 0.06), "yellow_market", bevel=0.04),
             box((31, 1.0, 6.8), (0, 7.3, 0), "cream", bevel=0.05),
             box((31.1, 0.2, 0.14), (0, 6.98, FRONT + 0.42), "terracotta", bevel=0.03),
             block((4.2, 0.05, 0.3), (0, 0.02, FRONT + 0.05), "tile_cold_dark"),
             # A piece of the roof that the rift tore off, with the iron that was inside it.
             box((6, 1.6, 3), (12, 8, -0.6), "cream", bevel=0.05, turn=(0, 8, 14)),
             box((5.6, 0.3, 2.6), (12.2, 7.15, -0.6), "terracotta_dark", bevel=0.03, turn=(0, 8, 14))]
    for z in (-1.4, -0.3, 0.7):
        trim.append(tube([(9.3, 7.5, z), (8.9, 7.75, z + 0.05), (8.75, 8.15, z + 0.2)], 0.03, "terracotta_dark", sides=4))
    save("market_facade", {"Walls": walls, "Trim": trim}, 1400)


def vitrine(name, seed, shown):
    """Origin in the middle of the window, on the wall. The light behind the goods is a mesh of its
    own, which a blackout hides, and so is the glass."""
    rng = fresh(seed)
    low, high, back = LOW - 2.25, HIGH - 2.25, -DEEP + 0.02
    # The lining stands 1 cm off the hole of the wall, or the two would flicker.
    wide, floor, roof = HALF - 0.01, low + 0.01, high - 0.01
    case = [sheet([(-wide, floor, 0), (-wide, floor, back), (-wide, roof, back), (-wide, roof, 0)][::-1], "cream_dark"),
            sheet([(wide, floor, 0), (wide, floor, back), (wide, roof, back), (wide, roof, 0)], "cream_dark"),
            sheet([(-wide, floor, 0), (wide, floor, 0), (wide, floor, back), (-wide, floor, back)], "wood_honey_light"),
            sheet([(-wide, roof, back), (wide, roof, back), (wide, roof, 0), (-wide, roof, 0)], "cream_light")]
    for side in (-1, 1):
        case.append(box((0.18, high - low + 0.32, 0.22), (side * (HALF + 0.06), 0, 0.04), "cream", bevel=0.035))
    case += [box((2 * HALF + 0.29, 0.17, 0.2), (0, high + 0.065, 0.04), "cream", bevel=0.035),
             box((2 * HALF + 0.5, 0.14, 0.34), (0, low - 0.05, 0.09), "yellow_market", bevel=0.035),
             block((0.07, high - low, 0.07), (0, 0, -0.01), "cream")]
    shelves = (-0.38, 0.42)
    for y in shelves:
        case += [block((2 * HALF, 0.05, 0.34), (0, y - 0.025, back + 0.18), "wood_honey_light"),
                 block((2 * HALF, 0.09, 0.03), (0, y - 0.02, back + 0.36), "yellow_market")]
    goods = shown(rng, low, back)
    for y, tall in ((shelves[0], 0.6), (shelves[1], 0.62)):
        goods += row(rng, -HALF + 0.14, HALF - 0.12, y, back + 0.17, tall, 0.02, 0.1)
    glow = [sheet([(-HALF, low, back + 0.001), (HALF, low, back + 0.001), (HALF, high, back + 0.001), (-HALF, high, back + 0.001)],
                  "amber_light")]
    glass = [sheet([(-HALF, low, 0), (HALF, low, 0), (HALF, high, 0), (-HALF, high, 0)], "mint_light", mat="glass")]
    save(name, {"Case": case, "Goods": goods, "Glow": glow, "Glass": glass}, 1300)


def cans_and_fruit(rng, low, back):
    """On the floor of the window: a pyramid of cans and a box of pineapples."""
    parts, z = [], back + 0.28
    for level, count in enumerate((4, 3, 2)):
        for i in range(count):
            parts += can((-1.25 + (i - (count - 1) / 2) * 0.235, low + level * 0.245, z), "tile_cold_light", "red_promo", 0.11, 0.24)
    parts += crate((0.95, low, z), 1.1)
    for x in (0.6, 0.95, 1.3):
        parts += pineapple((x, low + 0.1, z + rng.uniform(-0.04, 0.04)), 0.95)
    return parts


def bread_and_bottles(rng, low, back):
    """A basket of bread, and the soda on offer."""
    parts, z = crate((-1.0, low, back + 0.28), 1.3), back + 0.28
    for i in range(5):
        parts += loaf((-1.45 + i * 0.22, low + 0.16 + 0.05 * (i % 2), z + rng.uniform(-0.05, 0.05)), 60 + 12 * i, 1.0)
    for i in range(5):
        parts += bottle((0.4 + i * 0.28, low, z + 0.06 * (-1) ** i), ("coral", "acid_green")[i % 2], "cream_light", 0.085, 0.56)
    return parts


def rooftop():
    """The water tank is a can of peas that nobody finished: the one thing of the lot that is seen from any side."""
    rng = fresh(215)
    x, y, z = -10.6, 7.8, -1.1
    parts = []
    for a, b in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        parts.append(block((0.2, 0.75, 0.2), (x + a * 0.95, y + 0.35, z + b * 0.95), "wood_honey_dark"))
    parts += [box((2.6, 0.16, 2.6), (x, y + 0.75, z), "wood_honey", bevel=0.03)]
    foot = y + 0.83
    for radius, low, high, tone in ((1.58, 0.0, 0.14, "tile_cold"), (1.5, 0.14, 0.4, "tile_cold_light"), (1.535, 0.4, 2.3, "red_promo"),
                                    (1.555, 0.55, 0.7, "cream_light"), (1.555, 2.0, 2.15, "cream_light"), (1.5, 2.3, 2.56, "tile_cold_light"),
                                    (1.58, 2.56, 2.72, "tile_cold")):
        parts.append(band(radius, low, high, (x, foot, z), tone, 18))
    parts.append(disc(1.56, (x, foot + 2.7, z), "mint_dark", 18))
    # The label, towards the street and towards whoever comes along the east side.
    for turn in (18, 108):
        angle = math.radians(turn)
        out = (x + math.sin(angle) * 1.5, foot + 1.35, z + math.cos(angle) * 1.5)
        oval = [(0.78 * math.cos(math.tau * k / 14), 0.56 * math.sin(math.tau * k / 14)) for k in range(14)]
        parts.append(slab(oval, 0.16, out, "cream_light", bevel=0.0, turn=(0, turn, 0)))
        for px, py, size in ((-0.3, -0.1, 0.24), (0.27, -0.14, 0.24), (0.0, 0.16, 0.26)):
            parts.append(ball(size, (out[0] + math.cos(angle) * px + math.sin(angle) * 0.1, out[1] + py,
                                     out[2] - math.sin(angle) * px + math.cos(angle) * 0.1), "acid_green", sides=7, rings=5, scale=(1, 1, 0.5),
                              turn=(0, turn, 0)))
    parts.append(rod(1.5, 0.07, (x - 0.75, foot + 3.35, z - 0.85), "tile_cold_light", sides=18, bevel=0.0, turn=(-52, 30, 0)))
    smooth_to(parts[-1], 40)
    for k in range(6):
        angle, far = math.tau * k / 5 + rng.uniform(-0.2, 0.2), 0.88 if k < 5 else 0.0
        parts.append(ball(0.5, (x + math.cos(angle) * far, foot + 2.7, z + math.sin(angle) * far), "acid_green", sides=7, rings=5))
    # A fan for the cold room, and the aerial of the radio.
    parts += [box((1.5, 0.9, 1.2), (-13.4, 8.25, 0.4), "tile_cold", bevel=0.05), box((1.6, 0.14, 1.3), (-13.4, 8.74, 0.4), "tile_cold_dark", bevel=0.03),
              rod(0.4, 0.08, (-13.4, 8.22, 1.02), "indigo_dark", sides=12, bevel=0.0, turn=(90, 0, 0)),
              block((0.66, 0.1, 0.04), (-13.4, 8.22, 1.08), "tile_cold_light", turn=(0, 0, 35)), block((0.66, 0.1, 0.04), (-13.4, 8.22, 1.08), "tile_cold_light", turn=(0, 0, -55)),
              tube([(8.4, 7.7, -2), (8.4, 11.6, -2)], 0.045, "tile_cold_dark", sides=5)]
    for up, wide in ((11.4, 1.5), (10.98, 1.2), (10.56, 0.9)):
        parts.append(block((wide, 0.05, 0.05), (8.4, up, -2), "tile_cold_dark"))
    for xx, zz in ((-3.5, -1.5), (3.2, -2.0)):
        parts += [drum(0.22, 0.7, (xx, 7.75, zz), "terracotta", 8), drum(0.34, 0.2, (xx, 8.45, zz), "terracotta_dark", 8, top=0.08)]
    save("market_rooftop", {"Rooftop": parts}, 1600)


def board(name, face, rail, thick):
    """For sign_board.gd. The one of the front is thick enough to be read as a box from the far end of the lot."""
    fresh(216)
    wide, high = 2.0, 1.0
    parts = [block((wide - 0.1, high - 0.1, thick - 0.1), (0, 0, 0.05 - thick / 2), face)]
    edge = thick
    for side in (-1, 1):
        parts += [box((wide, edge, thick), (0, side * (high - edge) / 2, 0.08 - thick / 2), rail, bevel=edge / 5),
                  box((edge + 0.01, high + 0.01, thick + 0.02), (side * (wide - edge) / 2, 0, 0.08 - thick / 2), rail, bevel=edge / 5)]
    save(name, {"Board": parts}, 260)


def arrow():
    """Points to +x, as wide as 1.1 m."""
    fresh(217)
    outline = [(-0.5, -0.17), (0.02, -0.17), (0.02, -0.42), (0.56, 0), (0.02, 0.42), (0.02, 0.17), (-0.5, 0.17)]
    save("market_arrow", {"Arrow": [slab(outline, 0.14, (0, 0, 0), "yellow_market", bevel=0.03)]}, 120)


def lights(sign, tilt):
    """Each lamp is a mesh of its own, for the scene to give it a material that a blackout knows. sign is (x, y, z, wide, high)."""
    fresh(218)
    x, y, z, wide, high = sign
    lean = math.radians(tilt)

    def on_sign(a, b, out=0.0):
        return (x + a * math.cos(lean) - b * math.sin(lean), y + a * math.sin(lean) + b * math.cos(lean), z + out)

    bulbs, coral, mint = [], [], []
    around = [(-wide / 2 + 0.12 + i * (wide - 0.24) / 27, s * (high / 2 - 0.12)) for s in (-1, 1) for i in range(28)]
    around += [(s * (wide / 2 - 0.12), -high / 2 + 0.12 + i * (high - 0.24) / 5) for s in (-1, 1) for i in range(1, 5)]
    for a, b in around:
        at = on_sign(a, b, 0.1)
        bulbs.append(shape([(at[0] + 0.085, at[1], at[2]), (at[0], at[1] + 0.085, at[2]), (at[0] - 0.085, at[1], at[2]), (at[0], at[1] - 0.085, at[2]),
                            (at[0], at[1], at[2] + 0.1)], [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], "amber_light"))
    w, h = wide / 2 - 0.34, high / 2 - 0.34
    coral.append(tube([on_sign(a, b, 0.11) for a, b in ((-w, -h), (w, -h), (w, h), (-w, h))], 0.04, "coral", sides=5, closed=True))
    for x0, x1 in ((-14.6, -2.5), (2.5, 9.0), (10.1, 14.6)):
        mint.append(tube([(x0, 6.55, FRONT + 0.2), (x1, 6.55, FRONT + 0.2)], 0.05, "mint_light", sides=6))
    # What leaks from under the shutter.
    rift = [block((3.9, 0.04, 0.02), (0, 0.04, 2.37), "indigo_light")]
    save("market_lights", {"Bulbs": bulbs, "Coral": coral, "Mint": mint, "Rift": rift}, 700)


def build():
    facade()
    vitrine("market_vitrine_fruit", 211, cans_and_fruit)
    vitrine("market_vitrine_bread", 212, bread_and_bottles)
    for name, torn in (("market_awning", None), ("market_awning_torn", 4)):
        fresh(214)
        save(name, {"Awning": awning(AWNING_WIDE, AWNING_DEEP, STRIPES, AWNING_LEAN, torn)}, 900)
    rooftop()
    board("market_marquee", "red_promo", "yellow_market", 0.24)
    board("market_sign", "indigo", "wood_honey_dark", 0.11)
    board("market_promo", "red_promo", "yellow_market", 0.11)
    arrow()
    lights((0, 9.1, FRONT - 0.1 + 0.16, 15.5, 2.8), -2.5)


build()
