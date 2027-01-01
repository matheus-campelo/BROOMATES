"""What stands in module_02_entrance.tscn, each thing in the axes and the size of the colliders that the
scene already had for it: on the floor, its front at +z.

  blender --background --factory-startup --python tools/blender/market_final/entrance.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from stock import LOUD, awning, band, block, bottle, can, carton, disc, drum, loaf, pack, pineapple, row, sheet  # noqa: E402
from kit import ball, box, fresh, rod, sag, save, shape, slab, smooth_to, tube, turned  # noqa: E402


def tiles():
    """1 m each, every other one, over the floor of the shell. A few came off."""
    rng = fresh(239)
    parts = []
    for x in range(-8, 8):
        for z in range(-8, 8):
            if (x + z) % 2 == 0 and rng.random() > 0.06:
                x0, z0, x1, z1 = max(x, -7.95), max(z, -7.95), min(x + 1, 7.95), min(z + 1, 7.95)
                parts.append(sheet([(x0, 0.008, z1), (x1, 0.008, z1), (x1, 0.008, z0), (x0, 0.008, z0)], "mint_light"))
    save("market_floor_tiles", {"Tiles": parts}, 260)


def both_sides(points, tone, mat="matte"):
    return [sheet(points, tone, mat), sheet(points[::-1], tone, mat)]


def basket(at, wide, high, deep, tone, bars=0):
    """Narrower at the bottom. With bars its sides are open, without them closed."""
    x, y, z = at
    parts = []
    for side in (-1, 1):
        parts += [box((wide, high * 0.14, deep * 0.07), (x, y + high * 0.93, z + side * deep * 0.465), tone, bevel=high * 0.03),
                  box((deep * 0.07, high * 0.14, deep * 0.9), (x + side * (wide - deep * 0.07) / 2, y + high * 0.93, z), tone, bevel=high * 0.03)]
    low, top = 0.84, 0.95
    if not bars:
        ring = [(x + a * wide * s / 2, y + h, z + b * deep * s / 2) for s, h in ((low, 0), (top, high * 0.9)) for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
        parts.append(shape(ring, [[k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k] for k in range(4)], tone))
        smooth_to(parts[-1], 30)
        return parts + [sheet([(x - wide * 0.46, y + high * 0.6, z + deep * 0.44), (x + wide * 0.46, y + high * 0.6, z + deep * 0.44),
                               (x + wide * 0.46, y + high * 0.6, z - deep * 0.44), (x - wide * 0.46, y + high * 0.6, z - deep * 0.44)], "red_promo_dark")]
    thick = deep * 0.035
    parts.append(block((wide * low, thick * 2, deep * low), (x, y + thick, z), tone))
    for side in (-1, 1):
        parts += [block((wide * 0.9, high * 0.1, thick), (x, y + high * 0.45, z + side * deep * 0.446), tone),
                  block((thick, high * 0.1, deep * 0.9), (x + side * wide * 0.446, y + high * 0.45, z), tone)]
        for k in range(bars):
            t = k / (bars - 1) - 0.5
            parts.append(tube([(x + t * wide * low, y, z + side * deep * low / 2), (x + t * wide * top, y + high * 0.9, z + side * deep * top / 2)],
                              thick * 0.9, tone, sides=4, ends=False))
        across = max(3, bars // 2)
        for k in range(1, across):
            t = k / across - 0.5
            parts.append(tube([(x + side * wide * low / 2, y, z + t * deep * low), (x + side * wide * top / 2, y + high * 0.9, z + t * deep * top)],
                              thick * 0.9, tone, sides=4, ends=False))
    return parts


def landmark():
    """Hangs from the truss over the middle of the room. Its signs go round the block at y 2.9 to 3.7,
    and the origin is on the floor."""
    fresh(240)
    parts = [block((2.24, 0.7, 2.24), (0, 3.3, 0), "wood_honey_dark")]
    parts += basket((0, 3.68, 0), 2.3, 0.72, 1.36, "red_promo", 9)
    parts += pineapple((-0.62, 3.72, 0.26), 2.5) + carton((0.72, 3.74, -0.28), "indigo_light", (0.46, 1.02, 0.46))
    parts += can((0.16, 3.74, 0.3), "tile_cold_light", "yellow_market", 0.27, 0.82, 12) + bottle((0.24, 3.74, -0.34), "mint", "cream_light", 0.2, 1.1, 9)
    parts += bottle((-0.3, 3.74, -0.3), "coral", "cream_light", 0.19, 1.02, 9)
    parts += [ball(0.27, (-0.2, 4.05, 0.1), "acid_green", sides=9, rings=6, scale=(1, 0.9, 1)), ball(0.19, (0.6, 4.1, 0.05), "red_promo", sides=8, rings=6)]
    parts += loaf((-0.72, 4.18, -0.3), 65, 2.3) + loaf((0.76, 4.14, 0.34), 20, 2.1)
    for side in (-1, 1):
        for deep in (-1, 1):
            parts.append(tube([(side * 1.08, 4.36, deep * 0.62), (side * 0.9, 4.9, 0.0)], 0.03, "cream_dark", sides=4))
        # The handles lie open, one on each side.
        parts.append(tube([(-0.62, 4.36, side * 0.66), (-0.5, 4.2, side * 0.92), (0.5, 4.2, side * 0.92), (0.62, 4.36, side * 0.66)], 0.045, "tile_cold_dark", sides=6))
    save("market_landmark_basket", {"Basket": parts}, 1900)


def desk():
    """3 m by 1.25 m, 1.14 m high. Its right end stays free."""
    fresh(241)
    parts = [block((2.7, 0.12, 0.94), (0, 0.06, -0.02), "tile_cold_dark"), box((2.8, 0.92, 1.04), (0, 0.56, -0.02), "yellow_market", bevel=0.05),
             box((3.0, 0.12, 1.25), (0, 1.08, 0), "cream_light", bevel=0.045), box((3.04, 0.05, 1.29), (0, 1.0, 0), "red_promo", bevel=0.02)]
    for x in (-0.91, 0, 0.91):
        parts.append(box((0.8, 0.62, 0.04), (x, 0.54, 0.505), "mint", bevel=0.018))
        parts.append(block((0.5, 0.05, 0.02), (x, 0.72, 0.532), "cream_light"))
    # A screen older than the shop, its keys, the bell, the forms and the numbers of who waits.
    at = (-0.22, 1.14, 0.03)
    parts += [box((0.5, 0.06, 0.42), (at[0], at[1] + 0.03, at[2]), "cream_dark", bevel=0.02), box((0.54, 0.44, 0.34), (at[0], at[1] + 0.27, at[2] + 0.06), "cream", bevel=0.05),
              box((0.4, 0.34, 0.24), (at[0], at[1] + 0.26, at[2] - 0.18), "cream_dark", bevel=0.05), block((0.44, 0.33, 0.01), (at[0], at[1] + 0.29, at[2] + 0.232), "indigo_dark"),
              block((0.44, 0.03, 0.16), (at[0] + 0.02, 1.155, -0.42), "cream_dark")]
    screen = [sheet([(at[0] - 0.19, at[1] + 0.15, at[2] + 0.24), (at[0] + 0.19, at[1] + 0.15, at[2] + 0.24), (at[0] + 0.19, at[1] + 0.43, at[2] + 0.24),
                     (at[0] - 0.19, at[1] + 0.43, at[2] + 0.24)], "mint_light")]
    parts += [turned(((0.1, 0), (0.1, 0.025), (0.085, 0.03), (0.07, 0.085), (0.0, 0.11)), (0.36, 1.14, 0.38), "gold_sky", sides=10), drum(0.014, 0.04, (0.36, 1.24, 0.38), "tile_cold_dark", 5)]
    for i, tone in enumerate(("cream", "cream_light", "cream", "cream_light")):
        parts.append(block((0.3, 0.045, 0.4), (-0.84, 1.165 + 0.045 * i, 0.14), tone, turn=(0, (-7, 5, -2, 9)[i], 0)))
    parts += [rod(0.05, 0.34, (-1.3, 1.31, 0.3), "tile_cold_dark", sides=8, bevel=0.0), rod(0.17, 0.14, (-1.3, 1.6, 0.3), "red_promo", sides=14, bevel=0.025, turn=(90, 0, 0)),
              block((0.09, 0.16, 0.01), (-1.3, 1.45, 0.375), "cream_light", turn=(0, 0, 6))]
    save("market_service_desk", {"Desk": parts, "Screen": screen}, 1000)


def turnstiles():
    """Three posts 1.1 m apart and the rail over them."""
    fresh(242)
    parts = [box((2.6, 0.12, 0.13), (0, 0.97, 0), "red_promo", bevel=0.03)]
    for i, x in enumerate((-1.1, 0.0, 1.1)):
        parts += [box((0.2, 0.9, 0.3), (x, 0.47, 0), "tile_cold_light", bevel=0.04), block((0.26, 0.06, 0.36), (x, 0.03, 0), "tile_cold_dark"),
                  box((0.24, 0.08, 0.34), (x, 1.05, 0), "yellow_market", bevel=0.025), block((0.1, 0.1, 0.02), (x, 0.78, 0.155), ("acid_green", "red_promo", "acid_green")[i])]
    for gate, x in enumerate((-1.0, 0.1)):
        parts.append(rod(0.08, 0.1, (x + 0.02, 0.74, 0), "tile_cold_dark", sides=8, bevel=0.0, turn=(0, 0, 90)))
        for k in range(3):
            # One arm of the second gate is gone.
            if gate == 1 and k == 1:
                continue
            turn = math.tau * k / 3 + 0.5
            parts.append(tube([(x + 0.06, 0.74, 0), (x + 0.5, 0.74 + math.cos(turn) * 0.24, math.sin(turn) * 0.24)], 0.028, "cream", sides=6))
    save("market_turnstiles", {"Turnstiles": parts}, 900)


def basket_stack():
    fresh(243)
    parts = []
    for i in range(4):
        parts += basket((0.02 * (-1) ** i, 0.02 + i * 0.145, 0.0), 0.56, 0.27, 0.42, "red_promo" if i < 3 else "yellow_market")
    parts.append(tube([(-0.2, 0.72, 0.18), (-0.17, 0.82, 0.05), (0.13, 0.82, 0.05), (0.16, 0.72, 0.18)], 0.016, "tile_cold_dark", sides=5))
    save("market_basket_stack", {"Baskets": parts}, 900)


def pallet():
    fresh(244)
    parts = [block((1.4, 0.03, 0.19), (0, 0.125, -0.5 + i * 0.25), ("wood_honey", "wood_honey_light")[i % 2]) for i in range(5)]
    parts += [block((0.12, 0.11, 1.2), (x, 0.055, 0), "wood_honey_dark") for x in (-0.6, 0, 0.6)]
    save("market_pallet", {"Pallet": parts}, 120)


def promo_bin():
    """A tub 1.5 m wide, whose goods reach 1.1 m. The pole holds the signs of the scene."""
    rng = fresh(245)
    parts = [turned(((0.6, 0.06), (0.62, 0.1), (0.73, 0.84), (0.75, 0.9), (0.72, 0.92), (0.68, 0.9), (0.66, 0.72)), (0, 0, 0), "red_promo", sides=16),
             band(0.655, 0.28, 0.44, (0, 0, 0), "cream_light", 16, top=0.68), disc(0.67, (0, 0.74, 0), "red_promo_dark", 16),
             tube([(0, 0.7, 0), (0, 2.06, 0)], 0.035, "tile_cold_dark", sides=6)]
    for k in range(5):
        angle = math.tau * k / 5
        parts.append(ball(0.07, (math.cos(angle) * 0.5, 0.06, math.sin(angle) * 0.5), "tile_cold_dark", sides=6, rings=4))
    for k in range(13):
        angle, far = math.tau * k * 0.382, 0.16 + 0.38 * (k % 3) / 2
        at, tone = (math.cos(angle) * far, 0.84 + 0.12 * (1 - far) + 0.03 * (k % 2), math.sin(angle) * far), rng.choice(LOUD)
        turn = (rng.uniform(-40, 40), rng.uniform(0, 360), rng.uniform(-40, 40))
        if k % 3 == 0:
            parts.append(ball(0.15, at, tone, sides=8, rings=5))
        elif k % 3 == 1:
            parts.append(block((0.28, 0.34, 0.14), at, tone, turn=turn))
        else:
            parts.append(rod(0.1, 0.26, at, tone, sides=8, bevel=0.0, turn=turn))
            smooth_to(parts[-1], 50)
    save("market_promo_bin", {"Bin": parts}, 1000)


def broom_ride():
    """The coin ride by the door: a broom over the clouds, 1.9 m long, its box of coins in front at +x."""
    fresh(246)
    parts = [box((1.9, 0.3, 0.85), (0, 0.15, 0), "red_promo", bevel=0.06), box((1.92, 0.07, 0.87), (0, 0.22, 0), "yellow_market", bevel=0.02)]
    for x, y, z, r in ((-0.72, 0.38, 0.2, 0.27), (-0.68, 0.4, -0.18, 0.28), (-0.3, 0.42, 0.24, 0.26), (-0.28, 0.4, -0.24, 0.27), (0.12, 0.42, 0.22, 0.26),
                       (0.14, 0.42, -0.2, 0.27), (0.6, 0.42, 0.23, 0.26), (0.64, 0.4, -0.22, 0.27)):
        parts.append(ball(r, (x, y, z), "cream_light", sides=8, rings=5))
    y = 0.84
    parts += [rod(0.05, 1.0, (0.16, y, 0), "wood_honey", sides=8, bevel=0.0, turn=(0, 0, -90)),
              turned(((0.06, 0), (0.2, 0.1), (0.25, 0.3), (0.17, 0.62), (0.0, 0.6)), (-0.34, y, 0), "gold_sky", sides=10, turn=(0, 0, 90)),
              rod(0.12, 0.1, (-0.38, y, 0), "red_promo", sides=10, bevel=0.0, turn=(0, 0, 90)),
              ball(0.2, (-0.02, y + 0.09, 0), "indigo", sides=10, rings=6, scale=(1.15, 0.5, 0.9)),
              rod(0.035, 0.56, (0.34, y + 0.18, 0), "tile_cold_dark", sides=6, bevel=0.0, turn=(90, 0, 0)), tube([(0.3, y, 0), (0.34, y + 0.18, 0)], 0.035, "tile_cold_dark", sides=6)]
    for side in (-1, 1):
        parts.append(ball(0.055, (0.34, y + 0.18, side * 0.3), "coral", sides=7, rings=5))
    parts += [box((0.34, 0.74, 0.3), (0.62, 0.92, 0), "mint", bevel=0.05), box((0.38, 0.08, 0.34), (0.62, 1.27, 0), "yellow_market", bevel=0.03),
              block((0.14, 0.2, 0.02), (0.62, 1.04, 0.152), "tile_cold_light"), block((0.02, 0.09, 0.02), (0.62, 1.06, 0.164), "indigo_dark"),
              block((0.02, 0.22, 0.2), (0.794, 0.98, 0), "cream_light"), ball(0.08, (0.62, 1.36, 0), "red_promo", sides=8, rings=5)]
    star = [(0.13 * (1 if k % 2 == 0 else 0.48) * math.sin(math.tau * k / 10), 0.13 * (1 if k % 2 == 0 else 0.48) * math.cos(math.tau * k / 10)) for k in range(10)]
    parts.append(slab(star[::-1], 0.03, (0.815, 0.98, 0), "yellow_market", bevel=0.0, turn=(0, 90, 0)))
    save("market_broom_ride", {"Ride": parts}, 1300)


def door_leaf(name, broken):
    """1.45 m by 3.3 m, its middle at the origin."""
    fresh(247)
    parts = []
    for side in (-1, 1):
        parts += [box((0.16, 3.3, 0.12), (side * 0.645, 0, 0), "mint_dark", bevel=0.025), box((0.05, 0.7, 0.05), (0.46, -0.28, side * 0.1), "yellow_market", bevel=0.015)]
    for y, high in ((1.55, 0.2), (-1.5, 0.3), (-0.72, 0.1)):
        parts.append(box((1.18, high, 0.11), (0, y, 0), "mint_dark", bevel=0.02))
    whole = [(-0.57, -0.68), (0.57, -0.68), (0.57, 1.46), (-0.57, 1.46)]
    if broken:
        whole = [(-0.57, -0.68), (0.57, -0.68), (0.57, 0.34), (0.3, 0.02), (0.16, 0.3), (-0.06, -0.24), (-0.3, 0.16), (-0.36, 0.6), (-0.57, 0.74)]
    glass = []
    for outline in (whole, [(-0.57, -1.36), (0.57, -1.36), (0.57, -0.76), (-0.57, -0.76)]):
        glass += both_sides([(x, y, 0.0) for x, y in outline], "mint_light", "glass")
    save(name, {"Leaf": parts, "Glass": glass}, 480)


def door_header():
    """5.4 m wide, its middle at the origin. The eye still looks for customers."""
    fresh(248)
    parts = [box((5.4, 0.42, 0.42), (0, 0, 0), "mint_dark", bevel=0.05), box((5.3, 0.06, 0.46), (0, -0.16, 0), "yellow_market", bevel=0.02),
             ball(0.1, (-1.5, 0, 0.2), "tile_cold_dark", sides=8, rings=5), ball(0.055, (-1.5, 0, 0.28), "red_promo", sides=7, rings=4)]
    save("market_door_header", {"Header": parts}, 260)


def hat(at, tone, trim, size=1.0, turn=0.0, lean=0.1):
    x, y, z = at
    angle = math.radians(turn)
    tip = (x + math.cos(angle) * lean * 2.2 * size, y + 0.34 * size, z + math.sin(angle) * lean * size)
    return [turned(((0.2 * size, 0), (0.2 * size, 0.02 * size), (0.11 * size, 0.035 * size)), at, tone, sides=10),
            tube([(x, y + 0.02 * size, z), (x + math.cos(angle) * lean * 0.4 * size, y + 0.2 * size, z), tip], [0.115 * size, 0.07 * size, 0.008], tone, sides=8),
            band(0.12 * size, 0.035 * size, 0.085 * size, at, trim, 8, top=0.105 * size)]


def beard(at, tone, size=1.0):
    """Standing on its tip, with the moustache."""
    x, y, z = at
    parts = [turned(((0.0, 0), (0.05, 0.05), (0.13, 0.2), (0.14, 0.29), (0.1, 0.36), (0.0, 0.38)), at, tone, sides=9, scale=(size, size, 0.55 * size))]
    for side in (-1, 1):
        parts.append(ball(0.085 * size, (x + side * 0.085 * size, y + 0.31 * size, z + 0.07 * size), tone, sides=7, rings=4, scale=(1.35, 0.5, 0.6), turn=(0, 0, side * -22)))
    return parts


def lockers():
    """3 m by 1.9 m, 0.42 m deep, its back on the wall at z -0.21. Somebody left without the hat."""
    fresh(249)
    wide, rows, columns = 3.0, 3, 6
    parts = [block((wide - 0.02, 0.14, 0.38), (0, 0.07, -0.02), "tile_cold_dark"), box((wide, 0.08, 0.42), (0, 1.86, 0), "yellow_market", bevel=0.025),
             sheet([(-wide / 2, 0.14, -0.1), (wide / 2, 0.14, -0.1), (wide / 2, 1.82, -0.1), (-wide / 2, 1.82, -0.1)], "indigo_dark")]
    parts += [block((0.05, 1.7, 0.4), (-wide / 2 + 0.025 + k * (wide - 0.05) / columns, 0.98, 0), "cream_dark") for k in range(columns + 1)]
    parts += [block((wide, 0.05, 0.38), (0, 0.16 + k * 0.56, 0), "cream_dark") for k in range(rows)]
    each = (wide - 0.05) / columns
    for c in range(columns):
        for r in range(rows):
            x, y = -wide / 2 + 0.025 + each * (c + 0.5), 0.46 + 0.56 * r
            tone = ("mint", "yellow_market", "coral", "mint", "player_blue_light")[(c + 2 * r) % 5]
            if (c, r) in ((1, 2), (4, 1)):
                # Open, its door on the left hinge.
                parts.append(block((0.03, 0.5, each - 0.07), (x - each / 2 + 0.04, y, 0.2 + each / 2 - 0.05), tone))
                continue
            parts += [block((each - 0.06, 0.5, 0.03), (x, y, 0.19), tone), block((0.035, 0.09, 0.03), (x + each / 2 - 0.1, y, 0.215), "tile_cold_light")]
            for k in range(2):
                parts.append(block((0.2, 0.02, 0.01), (x - 0.03, y + 0.16 - 0.05 * k, 0.208), "indigo_dark"))
    x = -wide / 2 + 0.025 + each * 1.5
    parts += hat((x, 1.31, 0.03), "indigo", "gold_sky", 1.05, 20)
    x = -wide / 2 + 0.025 + each * 4.5
    parts += [ball(0.13, (x, 0.88, 0.04), "player_blue_light", sides=10, rings=7), drum(0.1, 0.05, (x, 0.75, 0.04), "gold_sky", 8)]
    # On top, what did not fit.
    parts += pack((-1.1, 1.9, 0), "terracotta", "cream_light", (0.5, 0.34, 0.3), 9) + [rod(0.13, 0.5, (0.75, 2.03, 0), "coral", sides=9, bevel=0.0, turn=(0, 14, 90))]
    smooth_to(parts[-1], 50)
    save("market_lockers", {"Lockers": parts}, 1300)


def wall_shelf(wide, tone, levels):
    """1.9 m high and 0.42 m deep, its back on the wall at z -0.21. Gives back the boards and the heights of them."""
    parts = [block((wide - 0.02, 0.12, 0.38), (0, 0.06, 0), "tile_cold_dark"), box((wide, 0.1, 0.42), (0, 1.85, 0), tone, bevel=0.03),
             sheet([(-wide / 2, 0.12, -0.19), (wide / 2, 0.12, -0.19), (wide / 2, 1.8, -0.19), (-wide / 2, 1.8, -0.19)], "cream")]
    parts += [box((0.07, 1.78, 0.42), (side * (wide / 2 - 0.035), 0.93, 0), tone, bevel=0.02) for side in (-1, 1)]
    heights = [0.14 + k * 1.68 / levels for k in range(levels)]
    for y in heights:
        parts += [block((wide - 0.1, 0.04, 0.38), (0, y, 0), "cream_dark"), block((wide - 0.1, 0.07, 0.025), (0, y, 0.2), "yellow_market")]
    return parts, [y + 0.02 for y in heights]


def offers():
    """3 m of goods."""
    rng = fresh(250)
    parts, heights = wall_shelf(3.0, "red_promo", 3)
    for y in heights:
        parts += row(rng, -1.4, 1.42, y, 0.04, 0.42, 0.03, 0.04)
    save("market_shelf_offers", {"Shelf": parts}, 1900)


def lost_and_found():
    """2.6 m of what wizards leave behind."""
    fresh(251)
    parts, heights = wall_shelf(2.6, "indigo", 3)
    low, middle, top = heights
    parts += hat((-0.95, top, 0.02), "coral", "gold_sky", 1.1, 200)
    parts += hat((-0.35, top, 0.02), "mint_dark", "cream_light", 1.15, 10) + beard((0.25, top, 0.06), "cream_light", 1.15) + beard((0.75, top, 0.06), "amber", 1.0)
    # A pair of boots and a ball that sees the future.
    for x, turn in ((-0.98, 8), (-0.72, -6)):
        parts += [rod(0.075, 0.24, (x, middle + 0.16, 0), "wood_honey_dark", sides=8, bevel=0.0), ball(0.085, (x, middle + 0.06, 0.07), "wood_honey_dark", sides=8, rings=5, scale=(0.95, 0.75, 1.5), turn=(0, turn, 0)),
                  rod(0.09, 0.05, (x, middle + 0.29, 0), "wood_honey_light", sides=8, bevel=0.0)]
    parts += [turned(((0.13, 0), (0.12, 0.05), (0.07, 0.08)), (-0.2, middle, 0.02), "gold_sky_dark", sides=10), ball(0.15, (-0.2, middle + 0.21, 0.02), "indigo_light", sides=10, rings=7)]
    parts += pack((0.3, middle, 0), "red_promo", "cream_light", (0.3, 0.4, 0.09), 6) + pack((0.42, middle, 0.03), "mint", "gold_sky_light", (0.28, 0.36, 0.09), -5)
    parts += hat((0.92, middle, 0.02), "player_blue_light", "red_promo", 1.0, 60)
    for x, tone in ((-0.8, "terracotta"), (0.0, "wood_honey_light"), (0.8, "terracotta_light")):
        parts += pack((x, low, 0), tone, "cream_light", (0.66, 0.36, 0.34), 3 - 4 * (x > 0))
    save("market_shelf_lost", {"Shelf": parts}, 1900)


def employee():
    """The frame of the employee of the month, 0.9 m by 1.1 m: the pigeon, with the tie of the house."""
    fresh(252)
    parts = [block((0.86, 1.06, 0.03), (0, 0, 0.0), "mint_light")]
    for side in (-1, 1):
        parts += [box((0.94, 0.1, 0.09), (0, side * 0.53, 0.02), "gold_sky", bevel=0.025), box((0.105, 1.1, 0.1), (side * 0.43, 0, 0.02), "gold_sky", bevel=0.025)]
    parts += [ball(0.27, (0, -0.26, 0.02), "tile_cold", sides=10, rings=7, scale=(1.05, 1.15, 0.45)), ball(0.17, (0, 0.13, 0.05), "tile_cold_light", sides=10, rings=7, scale=(1, 1.05, 0.6)),
              rod(0.045, 0.14, (0, 0.1, 0.17), "amber", sides=6, bevel=0.0, top=0.005, turn=(100, 0, 0)), block((0.36, 0.045, 0.16), (0, 0.27, 0.07), "red_promo"),
              ball(0.17, (0, 0.27, 0.04), "red_promo", sides=10, rings=6, scale=(0.95, 0.75, 0.6)),
              slab([(-0.05, 0.02), (-0.03, -0.05), (-0.07, -0.25), (0, -0.33), (0.07, -0.25), (0.03, -0.05), (0.05, 0.02)], 0.03, (0, -0.06, 0.15), "red_promo", bevel=0.0)]
    for side in (-1, 1):
        parts += [ball(0.045, (side * 0.075, 0.16, 0.14), "cream_light", sides=7, rings=5), ball(0.022, (side * 0.07, 0.155, 0.185), "indigo_dark", sides=6, rings=4)]
    save("market_employee_frame", {"Frame": parts}, 900)


def bunting():
    """12 m of flags hanging from 4.75 m, each seen from both sides."""
    fresh(253)
    path = sag((-6.0, 4.8, 0), (6.0, 4.8, 0), 0.5, 12)
    parts = [tube(path, 0.015, "cream_dark", sides=3)]
    for i, (a, b) in enumerate(zip(path, path[1:])):
        for half in (0.25, 0.75):
            x, y = a[0] + (b[0] - a[0]) * half, a[1] + (b[1] - a[1]) * half
            tone = ("red_promo", "yellow_market", "mint", "cream_light", "coral")[(2 * i + (half > 0.5)) % 5]
            parts += both_sides([(x - 0.19, y, 0), (x, y - 0.42, 0.03), (x + 0.19, y, 0)], tone)
    save("market_bunting", {"Bunting": parts}, 200)


def hanger():
    """Two rods, 1.7 m apart, from 3.2 m to the roof."""
    fresh(254)
    save("market_sign_hanger", {"Rods": [tube([(x, 3.1, 0), (x, 5.06, 0)], 0.025, "tile_cold_dark", sides=5) for x in (-0.85, 0.85)]}, 60)


def build():
    tiles()
    landmark()
    desk()
    turnstiles()
    basket_stack()
    pallet()
    promo_bin()
    broom_ride()
    door_leaf("market_door_leaf", False)
    door_leaf("market_door_leaf_broken", True)
    door_header()
    fresh(255)
    save("market_awning_inside", {"Awning": awning(4.6, 0.56, 6, 23.0)}, 480)
    lockers()
    offers()
    lost_and_found()
    employee()
    bunting()
    hanger()


build()
