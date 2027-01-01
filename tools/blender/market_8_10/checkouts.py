"""Module 08: four checkouts under a torn skylight, and the counter of the A.R.C.A. (insurance)."""

import math
import random

from kit import ball, rod, rounded, slab, tube, turned
from toy_helpers import add_room_shell, add_striped_awning

import goods
from room import Room, box, crack, flat_shape, letters, pennants, place, sheets, square, tube_lamp, tuft, vine, window

WALL = 7.5
COUNTERS = ((-4.5, -4.0, 0, "1"), (-4.5, 4.0, 0, "2"), (4.5, -4.0, 180, "3"), (4.5, 4.0, 180, "4"))


def build():
    rng = random.Random(808)
    room = Room("module_08_checkouts")
    add_room_shell(room.solid, connectors={"South", "North", "East", "West"}, floor_color="cream_dark", wall_color="cream",
                   trim_color="mint", stripe_color="promo_red", roof_mode="skylight")
    _outside(room, rng)
    for x, z, yaw, number in COUNTERS:
        room.put("Checkouts", place(_checkout(number, rng, is_broken=number == "3"), (x, 0, z), (0, yaw, 0)))
    room.put("Insurance", place(_insurance(rng), (5.4, 0, 5.8), (0, 25, 0)))
    _floor(room, rng)
    _walls(room, rng)
    _ceiling(room, rng)
    room.save()


def _outside(room, rng):
    for yaw in (0, 90, 180, 270):
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        for side in (-5.95, -3.25, 3.25, 5.95):
            room.put("Exterior_Windows", window((side * c + 7.98 * s, 2.75, -side * s + 7.98 * c), 1.25, 1.1, (0, yaw, 0),
                                                "mint_dark", "yellow_market", "amber_light"))
    # Blender's axes: north is +y.
    for center, yaw, tone in (((0, -8.0, 3.84), 180, "promo_red"), ((0, 8.0, 3.84), 0, "promo_red"),
                              ((8.0, 0, 3.84), -90, "mint"), ((-8.0, 0, 3.84), 90, "mint")):
        add_striped_awning(room.solid, center, 4.5, 0.46, yaw, tone, "cream", "mint_dark")
    room.put("Roof_Sheets", sheets(7.5, 1.25, 4.866, ("mint", "mint", "mint_dark"), rng, hole=3.4))
    for at, size, tone in (((-5.2, 4.86, -5.2), (2.4, 0.94, 1.9), "tile_cold"), ((5.4, 4.86, 5.2), (2.2, 0.82, 1.8), "mint_dark")):
        room.put("Roof_Machines", place(_cooler(size, tone), at))


def _cooler(size, tone):
    wide, tall, deep = size
    parts = [box((wide, tall - 0.1, deep), (0, tall / 2 + 0.05, 0), tone, bevel=0.06)]
    for side in (-1, 1):
        parts.append(box((wide * 0.92, 0.12, 0.16), (0, 0.06, side * deep * 0.34), "tile_cold_dark", bevel=0.02))
        for i in range(5):
            parts.append(box((wide * 0.8, 0.05, 0.05), (0, tall * 0.28 + i * 0.11, side * (deep / 2 + 0.01)), "tile_cold_dark", bevel=0.012))
    parts.append(turned(((0.62, 0), (0.64, 0.03), (0.64, 0.1), (0.56, 0.12), (0.54, 0.05), (0, 0.05)), (0, tall, 0), "tile_cold_dark", sides=18))
    for i in range(4):
        parts.append(box((1.02, 0.02, 0.17), (0, tall + 0.075, 0), "tile_cold", bevel=0.006, turn=(14, 45 * i, 0)))
    parts.append(ball(0.1, (0, tall + 0.1, 0), "red_promo", sides=10, rings=6, scale=(1, 0.6, 1)))
    return parts


def _checkout(number, rng, is_broken):
    """As it stands on the west side: the belt runs to +x, the client walks along +z."""
    plan = rounded(2.72, 1.06, 0.2, 3)
    parts = [slab(rounded(2.58, 0.94, 0.16, 3), 0.1, (0, 0.05, 0), "tile_cold_dark", bevel=0, turn=(-90, 0, 0)),
             slab(plan, 0.84, (0, 0.52, 0), "mint", bevel=0.03, turn=(-90, 0, 0)),
             slab(rounded(2.78, 1.13, 0.22, 3), 0.1, (0, 0.98, 0), "cream_light", bevel=0.03, turn=(-90, 0, 0)),
             slab(rounded(2.745, 1.085, 0.21, 3), 0.14, (0, 0.74, 0), "red_promo", bevel=0.012, turn=(-90, 0, 0))]
    for x in (-0.85, -0.3, 0.25, 0.8):
        for side in (-1, 1):
            parts.append(box((0.42, 0.34, 0.03), (x, 0.36, side * 0.53), "mint_light", bevel=0.014))
    # The belt, between two rails of steel.
    parts.append(slab(rounded(1.72, 0.6, 0.08, 2), 0.05, (-0.42, 1.045, 0), "tile_cold_dark", bevel=0.012, turn=(-90, 0, 0)))
    for i in range(7):
        parts.append(box((0.03, 0.02, 0.56), (-1.14 + i * 0.24, 1.07, 0), "indigo_dark", bevel=0.006))
    for side in (-1, 1):
        parts.append(box((1.84, 0.06, 0.05), (-0.42, 1.05, side * 0.345), "tile_cold", bevel=0.016))
    # The scanner.
    parts.append(box((0.36, 0.035, 0.44), (0.66, 1.04, 0.16), "tile_cold", bevel=0.012))
    parts.append(box((0.26, 0.012, 0.3), (0.66, 1.062, 0.16), "indigo_dark", bevel=0))
    for turn in (0, 90):
        parts.append(box((0.24, 0.006, 0.016), (0.66, 1.07, 0.16), "red_promo_light", bevel=0, turn=(0, 45 + turn, 0), mat="emissive"))
    parts += place(_register(is_broken), (0.85, 1.03, -0.34), (0, 0, 0))
    parts += place(_number(number, is_broken), (1.18, 0, 0.38))
    parts += place(_sweets(rng), (0, 0, 1.15))
    # What the last client left behind.
    left = [goods.carton("yellow_market", "red_promo"), goods.can("red_promo"), goods.bottle("mint_dark"), goods.jar("coral"),
            goods.carton("indigo_light", "cream_light", 0.2, 0.2), goods.can("mint")]
    rng.shuffle(left)
    for i, thing in enumerate(left[:4]):
        parts += place(thing, (-1.02 + i * 0.3, 1.07, rng.uniform(-0.14, 0.14)), (0, rng.uniform(-40, 40), 0))
    parts += place(goods.can("coral"), (-0.02, 1.13, -0.16), (90, 35, 0))
    parts += place(goods.paper_bag(), (1.12, 1.03, -0.02), (0, rng.uniform(60, 110), 0))
    return parts


def _register(is_broken):
    """Inside 0.44 x 0.4 x 0.36 m, its face to the cashier at -z."""
    parts = [box((0.44, 0.1, 0.36), (0, 0.05, 0), "indigo", bevel=0.018),
             box((0.16, 0.022, 0.012), (0, 0.055, -0.182), "gold_sky", bevel=0.005),
             box((0.42, 0.15, 0.24), (0, 0.16, 0.05), "indigo", bevel=0.03, turn=(24, 0, 0)),
             box((0.3, 0.16, 0.08), (0.02, 0.32, 0.11), "indigo_dark", bevel=0.022, turn=(12, 0, 0)),
             box((0.25, 0.11, 0.012), (0.02, 0.325, 0.066), "mint_dark" if is_broken else "mint_light", bevel=0.004, turn=(12, 0, 0),
                 mat="matte" if is_broken else "emissive"),
             box((0.25, 0.1, 0.012), (0.02, 0.32, 0.154), "amber_light", bevel=0.004, turn=(12, 0, 0),
                 mat="matte" if is_broken else "emissive")]
    for across in range(4):
        for up in range(3):
            tone = "red_promo" if across == 3 else "cream_light"
            parts.append(box((0.055, 0.025, 0.045), (-0.135 + across * 0.075, 0.2 + up * 0.028, -0.055 + up * 0.055), tone, bevel=0.007,
                             turn=(24, 0, 0)))
    parts.append(slab([(0, 0), (0.016, 0), (0.03, 0.09), (0.07, 0.15), (0.058, 0.16), (0.014, 0.1)], 0.075, (-0.16, 0.24, 0.1),
                      "cream_light", bevel=0, turn=(0, 90, 0)))
    return parts


def _number(number, is_broken):
    """The pole and its lamp, lit when the checkout is open."""
    parts = [turned(((0.13, 1.03), (0.13, 1.06), (0.06, 1.09), (0.042, 1.14), (0.042, 2.55)), (0, 0, 0), "tile_cold", sides=10)]
    for height in (1.35, 2.42):
        parts.append(rod(0.056, 0.06, (0, height, 0), "red_promo", sides=10, bevel=0.01))
    lamp = [slab(rounded(0.62, 0.58, 0.14, 4), 0.2, (0, 0, 0), "red_promo", bevel=0.03),
            slab(rounded(0.5, 0.46, 0.1, 4), 0.226, (0, 0, 0), "cream_dark" if is_broken else "amber_light", bevel=0.008,
                 mat="matte" if is_broken else "emissive")]
    for side in (0, 180):
        lamp += place(letters(number, 0.44, (0, -0.005, 0.118), "indigo_dark", depth=0.02), (0, 0, 0), (0, side, 0))
    return parts + place(lamp, (0, 2.78, 0), (0, 90 if not is_broken else 76, -13 if is_broken else 0))


def _sweets(rng):
    """The rail of the lane, full of what nobody came to buy."""
    parts = [box((2.26, 0.14, 0.2), (0, 0.07, 0), "tile_cold_dark", bevel=0.02),
             box((2.2, 0.8, 0.05), (0, 0.5, 0), "red_promo", bevel=0.015),
             box((2.28, 0.07, 0.24), (0, 0.925, 0), "yellow_market", bevel=0.025)]
    for side in (-1, 1):
        parts.append(box((0.06, 0.84, 0.22), (side * 1.1, 0.5, 0), "red_promo_dark", bevel=0.018))
        for level in (0.2, 0.43, 0.66):
            parts.append(box((2.14, 0.025, 0.1), (0, level, side * 0.07), "cream", bevel=0.006))
            parts.append(box((2.14, 0.05, 0.012), (0, level + 0.012, side * 0.122), "yellow_market", bevel=0.003))
            last = ""
            for i in range(11):
                if rng.random() < 0.28:
                    continue
                last = rng.choice([tone for tone in goods.TONES if tone != last])
                parts.append(box((rng.uniform(0.11, 0.15), rng.uniform(0.09, 0.15), 0.045), (-0.95 + i * 0.19, level + 0.08, side * 0.065), last,
                                 bevel=0.012, turn=(-side * 10, rng.uniform(-8, 8), rng.uniform(-5, 5))))
    return parts


def _insurance(rng):
    """Its clerk stood at +z. The sign above it is a SignBoard of the scene, between these two posts."""
    parts = [slab(rounded(3.0, 1.1, 0.16, 3), 0.1, (0, 0.05, 0), "indigo_dark", bevel=0, turn=(-90, 0, 0)),
             slab(rounded(3.06, 1.16, 0.2, 3), 0.98, (0, 0.59, 0), "indigo", bevel=0.035, turn=(-90, 0, 0)),
             slab(rounded(3.14, 1.26, 0.24, 3), 0.11, (0, 1.135, 0), "wood_honey", bevel=0.035, turn=(-90, 0, 0)),
             slab(rounded(3.1, 1.2, 0.22, 3), 0.05, (0, 1.045, 0), "gold_sky", bevel=0.012, turn=(-90, 0, 0))]
    for x in (-1.06, -0.36, 0.36, 1.06):
        parts.append(slab(rounded(0.58, 0.62, 0.08, 3), 0.04, (x, 0.56, -0.585), "indigo_light", bevel=0.014))
    # A shield with a feather: what is insured here is whoever flies.
    shield = [(0, -0.3), (0.19, -0.16), (0.25, 0.06), (0.24, 0.26), (-0.24, 0.26), (-0.25, 0.06), (-0.19, -0.16)]
    parts.append(slab(shield, 0.06, (0, 0.6, -0.62), "gold_sky", bevel=0.02))
    parts.append(slab([(x * 0.74, y * 0.74 + 0.01) for x, y in shield], 0.08, (0, 0.6, -0.625), "red_promo", bevel=0.012))
    parts += [slab([(-0.03, -0.17), (0.03, -0.17), (0.08, 0.0), (0.06, 0.13), (0, 0.2), (-0.06, 0.13), (-0.08, 0)], 0.1, (0, 0.6, -0.63),
                   "cream_light", bevel=0.01, turn=(0, 0, -24))]
    # Local to the counter, whose models keep within the colliders of the register and the scale.
    parts += place(goods.old_computer(), (-0.66, 1.19, 0.14), (0, 180, 0))
    for side in (-1, 1):
        parts.append(rod(0.04, 1.62, (side * 1.32, 1.98, 0), "gold_sky", sides=8))
        parts.append(ball(0.065, (side * 1.32, 2.82, 0), "gold_sky_light", sides=8, rings=5))
        parts.append(box((0.16, 0.05, 0.05), (side * 1.24, 2.55, 0), "gold_sky"))
    parts += place(_bell(), (0.02, 1.19, -0.38))
    parts += place(goods.papers(7, rng), (0.98, 1.19, -0.16), (0, 20, 0))
    parts += place(_stamps(), (0.63, 1.19, 0.07))
    return parts


def _bell():
    return [turned(((0.085, 0), (0.09, 0.012), (0.078, 0.025)), (0, 0, 0), "indigo_dark", sides=14),
            turned(((0.075, 0.025), (0.07, 0.06), (0.045, 0.085), (0.012, 0.095)), (0, 0, 0), "gold_sky", sides=14),
            ball(0.016, (0, 0.105, 0), "gold_sky_light", sides=8, rings=5)]


def _stamps():
    """Inside 0.38 x 0.26 x 0.32 m: the rack of stamps, all of them for "denied"."""
    parts = [box((0.38, 0.03, 0.28), (0, 0.015, 0), "wood_honey_dark", bevel=0.01),
             box((0.38, 0.03, 0.1), (0, 0.13, 0.06), "wood_honey_dark", bevel=0.01)]
    for side in (-1, 1):
        parts.append(box((0.03, 0.14, 0.12), (side * 0.175, 0.08, 0.06), "wood_honey_dark", bevel=0.008))
    for i, tone in enumerate(("red_promo", "red_promo", "coral")):
        parts.append(turned(((0.032, 0), (0.034, 0.03), (0.016, 0.05), (0.014, 0.085), (0.028, 0.115), (0.016, 0.135)),
                            (-0.11 + i * 0.11, 0.145, 0.06), tone, sides=9))
    return parts


def _floor(room, rng):
    """A chessboard of tiles with the aisle to each door in yellow, and holes where tiles came off."""
    light, dark = [], []
    for column in range(15):
        for line in range(15):
            x, z = -7 + column, -7 + line
            if rng.random() < 0.05:
                continue
            (light if (column + line) % 2 else dark).append(square(x, z, 0.965, 0.965, rng.choice((0, 0, 0, 0, 1.6, -2.1))))
    room.put("Floor_Tiles", [flat_shape(light, 0.008, "cream_light"), flat_shape(dark, 0.008, "mint")])
    lines, marks = [], []
    for turn in (0, 90, 180, 270):
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))

        def at(x, z):
            return x * c + z * s, -x * s + z * c

        for side in (-1, 1):
            lines.append(square(*at(side * 1.72, 4.7), 0.12, 5.4, turn))
    for x, z, yaw, _number in COUNTERS:
        inward = -1 if x > 0 else 1
        # Where to wait, along the rail of each checkout.
        row = z + (1.75 if yaw == 0 else -1.75)
        for i in range(3):
            marks.append([(x - inward * (1.1 - i * 0.95) + 0.2 * math.cos(math.tau * k / 12), row + 0.2 * math.sin(math.tau * k / 12))
                          for k in range(12)])
    room.put("Floor_Paint", [flat_shape(lines, 0.014, "yellow_market"), flat_shape(marks, 0.014, "red_promo")])
    cracks = [piece for x, z, reach, way in ((2.9, 6.6, 1.4, 20), (-6.9, 0.8, 1.2, 250), (1.1, -6.2, 1.5, 130), (-2.6, 1.9, 1.1, 300))
              for arm in (0, 75, -60) for piece in crack(x, z, reach * (1 if arm == 0 else 0.6), way + arm, rng)]
    room.dress(flat_shape(cracks, 0.017, "indigo_dark"))
    # Receipts all over, each bent a little.
    slips = []
    for _ in range(34):
        x, z = rng.uniform(-7, 7), rng.uniform(-7, 7)
        slips.append(square(x, z, 0.1, rng.uniform(0.2, 0.42), rng.uniform(0, 180)))
    room.dress(flat_shape(slips, 0.02, "cream_light"))
    for x, z in ((2.9, 6.5), (-6.95, 0.9), (1.2, -6.4), (-7.2, 7.1), (7.1, -2.9), (-2.5, 2.0)):
        room.dress(tuft((x, 0, z), rng))


def _walls(room, rng):
    """Goods up high and a skirting of tiles; what is read is in the scene."""
    for at, yaw, length in (((-5.15, 2.62, WALL), 180, 3.6), ((5.0, 2.62, -WALL), 0, 3.6), ((-WALL, 2.62, 5.0), 90, 3.6),
                            ((WALL, 2.62, -5.0), 270, 3.6)):
        room.dress(place(goods.wall_shelf(length, 2, rng), at, (0, yaw, 0)))
        for side in (-1, 1):
            room.dress(place([box((0.06, 0.34, 0.06), (side * (length / 2 - 0.4), -0.2, 0.03), "wood_honey_dark", bevel=0.014),
                              box((0.05, 0.05, 0.3), (side * (length / 2 - 0.4), -0.12, 0.14), "wood_honey_dark", bevel=0.012, turn=(38, 0, 0))],
                             at, (0, yaw, 0)))
    for yaw in (0, 90, 180, 270):
        tiles = []
        for side in (-1, 1):
            for i in range(9):
                for up in range(2):
                    if rng.random() < 0.06:
                        continue
                    tone = "mint_light" if (i + up) % 2 else "cream_light"
                    tiles.append(box((0.5, 0.5, 0.025), (side * (2.6 + i * 0.53), 0.64 + up * 0.53, 0.006), tone, bevel=0.009))
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        room.put("Wall_Tiles", place(tiles, (-WALL * s, 0, -WALL * c), (0, yaw, 0)))


def _ceiling(room, rng):
    for x, z, turn in ((-5.4, 0, 90), (5.4, 0, 90), (0, 5.4, 0), (-5.4, 5.6, 0), (5.4, -5.6, 0)):
        room.dress(tube_lamp((x, 4.5, z), 2.2, (0, turn, 0)))
    # One lost a chain.
    room.dress(tube_lamp((-2.9, 4.16, -5.9), 2.2, (0, 0, 14), hangs_from=((-3.9, 3.92, -5.9), (-1.9, 4.42, -5.9))))
    tones = ("red_promo", "cream_light", "yellow_market", "mint")
    for start, end in (((-7.4, 4.3, 3.5), (-3.4, 4.45, 7.4)), ((7.4, 4.3, -3.5), (3.4, 4.45, -7.4)),
                       ((-7.4, 4.3, -3.4), (-3.3, 4.4, -3.3)), ((7.4, 4.3, 3.4), (3.3, 4.4, 3.3))):
        room.dress(pennants(start, end, 0.28, 12, tones))
    for x, z, length, yaw in ((-3.05, -2.3, 1.5, 90), (-3.05, 1.1, 1.0, 90), (3.05, -1.0, 1.3, 270), (1.9, 3.05, 1.1, 180), (-1.0, 3.05, 0.8, 180),
                              (3.05, 2.4, 1.7, 270)):
        room.dress(vine((x, 4.62, z), length, rng, (0, yaw, 0)))
    # What is left of the glass.
    shards = [square(rng.uniform(-2.8, 2.8), rng.uniform(-2.8, 2.8), rng.uniform(0.08, 0.2), rng.uniform(0.05, 0.12), rng.uniform(0, 180))[:3]
              for _ in range(26)]
    room.dress(flat_shape(shards, 0.019, "mint_light"))
    # The chain of the cart that fell through: the cart itself is prop_shopping_cart.glb, in the scene.
    room.dress([tube([(2.35, 4.9, 2.35), (2.3, 4.5, 2.3), (2.3, 3.72, 2.3)], 0.02, "tile_cold_dark", sides=5),
                turned(((0.1, 0), (0.12, 0.03), (0.1, 0.06)), (2.3, 3.68, 2.3), "red_promo", sides=10)])
