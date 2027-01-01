"""What fills the stockroom (module 07): loads for its racks and its floor, the forklift, and what
leans on its walls.

Written with the kit of the home island, in Godot's axes: a model stands on y 0 with its front at
-z, and what goes on a wall has its back at z 0."""

import math

from kit import ball, box, fresh, rod, rounded, save, shape, slab, tube, turned

CARTON = "wood_honey_light"
TAPE = "cream_light"


def placed(x, z, yaw):
    """Gives the place in the model of a point of something that stands at x, z turned by yaw."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    return lambda px, py, pz: (x + px * c + pz * s, py, z - px * s + pz * c)


def pallet(wide, deep, tall=0.13, x=0.0, z=0.0, yaw=0.0, slats=5):
    at = placed(x, z, yaw)
    parts = []
    board = (wide - 0.02 * (slats - 1)) / slats * 0.94
    for i in range(slats):
        px = -wide / 2 + board / 2 + i * (wide - board) / (slats - 1)
        parts.append(box((board, tall * 0.24, deep), at(px, tall * 0.88, 0), "wood_honey" if i % 2 else "wood_honey_light", bevel=0.008, turn=(0, yaw, 0)))
    for pz in (-deep / 2 + 0.06, 0, deep / 2 - 0.06):
        parts.append(box((wide * 0.98, tall * 0.74, 0.09), at(0, tall * 0.38, pz), "wood_honey_dark", bevel=0.01, turn=(0, yaw, 0)))
    return parts


def carton(size, at, yaw, label="red_promo", tone=CARTON, is_open=False):
    w, h, d = size
    x, y, z = at
    put = placed(x, z, yaw)
    turn = (0, yaw, 0)
    parts = [box(size, (x, y + h / 2, z), tone, bevel=0.014, turn=turn)]
    if is_open:
        parts.append(box((w * 0.88, 0.012, d * 0.88), (x, y + h + 0.001, z), "wood_honey_dark", bevel=0, turn=turn))
        for side in (-1, 1):
            parts.append(box((w * 0.42, 0.014, d * 0.96), put(side * w * 0.66, y + h + 0.04, 0), tone, bevel=0.004, turn=(0, yaw, side * 24)))
            parts.append(box((w * 0.96, 0.014, d * 0.34), put(0, y + h + 0.05, side * d * 0.6), tone, bevel=0.004, turn=(side * -34, yaw, 0)))
    else:
        parts.append(box((0.07, h + 0.008, d + 0.008), (x, y + h / 2, z), TAPE, bevel=0.003, turn=turn))
    parts.append(box((w * 0.3, h * 0.36, 0.008), put(-w * 0.26, y + h * 0.42, -d / 2 - 0.002), label, bevel=0, turn=turn))
    # Which way is up.
    for i in range(2):
        mark = put(w * (0.24 + 0.14 * i), y + h * 0.66, -d / 2 - 0.004)
        parts.append(slab([(-0.03, 0), (0.03, 0), (0, 0.05)], 0.006, mark, "red_promo_dark", bevel=0, turn=turn))
        parts.append(box((0.016, h * 0.22, 0.006), put(w * (0.24 + 0.14 * i), y + h * 0.56, -d / 2 - 0.004), "red_promo_dark", bevel=0, turn=turn))
    return parts


def goods_cartons():
    """The load of a pallet as the racks carry it."""
    fresh(90)
    parts = pallet(0.98, 0.8, 0.11)
    parts += carton((0.46, 0.4, 0.52), (-0.23, 0.11, 0.02), 3, "red_promo")
    parts += carton((0.38, 0.34, 0.44), (0.25, 0.11, 0.05), -5, "player_blue", tone="wood_honey")
    parts += carton((0.36, 0.25, 0.36), (-0.12, 0.51, 0.02), -9, "yellow_market")
    save("stock_goods_cartons", {"Goods": parts}, 900)


def goods_sacks():
    """Flour, five of them, and the dust they leave."""
    fresh(91)
    parts = []
    for x, y, z, yaw, tone, band in ((-0.27, 0.0, 0.02, 4, "cream", "red_promo"), (0.27, 0.0, 0.0, -6, "cream_light", "player_blue"),
                                     (0.0, 0.19, 0.0, 86, "cream", "red_promo"), (-0.02, 0.37, 0.02, 8, "cream_light", "player_blue")):
        put = placed(x, z, yaw)
        parts.append(ball(0.3, (x, y + 0.105, z), tone, sides=12, rings=8, scale=(0.86, 0.38, 1.12), turn=(0, yaw, 0)))
        parts.append(box((0.2, 0.012, 0.22), (x, y + 0.214, z), band, bevel=0.005, turn=(0, yaw, 0)))
        for side in (-1, 1):
            parts.append(box((0.2, 0.07, 0.07), put(0, y + 0.1, side * 0.34), tone, bevel=0.02, turn=(0, yaw, 0)))
    save("stock_goods_sacks", {"Goods": parts}, 1300)


def goods_bottles():
    """Three crates of soda, each bottle with the colour of a flavour that no longer exists."""
    fresh(92)
    parts = []
    flavours = ("acid_green", "coral", "player_blue", "yellow_market")
    for x, y, yaw, tone in ((-0.27, 0.0, 3, "red_promo"), (0.28, 0.0, -4, "mint_dark"), (-0.25, 0.235, -6, "yellow_market_dark")):
        put = placed(x, 0, yaw)
        w, h, d = 0.5, 0.22, 0.42
        parts.append(box((w, 0.03, d), put(0, y + 0.015, 0), tone, bevel=0.005, turn=(0, yaw, 0)))
        for side in (-1, 1):
            parts.append(box((w, h * 0.34, 0.025), put(0, y + h * 0.84, side * d / 2), tone, bevel=0.006, turn=(0, yaw, 0)))
            parts.append(box((w, h * 0.34, 0.025), put(0, y + h * 0.3, side * d / 2), tone, bevel=0.006, turn=(0, yaw, 0)))
            parts.append(box((0.025, h, d), put(side * w / 2, y + h / 2, 0), tone, bevel=0.006, turn=(0, yaw, 0)))
        if y == 0.0 and x < 0:
            continue
        for i in range(6):
            bx, bz = -0.155 + 0.155 * (i % 3), -0.1 + 0.2 * (i // 3)
            paint = flavours[(i + int(x > 0)) % 4]
            parts.append(turned(((0.05, 0.03), (0.055, 0.17), (0.024, 0.25), (0.022, 0.3)), put(bx, y, bz), paint, sides=7))
            parts.append(turned(((0.03, 0.295), (0.026, 0.325)), put(bx, y, bz), TAPE, sides=6))
    save("stock_goods_bottles", {"Goods": parts}, 1900)


def goods_tins():
    """Paint for a store that will not open again, piled up as in its window."""
    fresh(93)
    parts = []
    for x, y, z, tone in ((-0.3, 0, 0.1, "red_promo"), (0.0, 0, 0.12, "mint"), (0.3, 0, 0.08, "player_blue"), (-0.15, 0, -0.17, "yellow_market"),
                          (0.16, 0, -0.16, "coral"), (-0.14, 0.27, 0.0, "player_blue"), (0.15, 0.27, 0.0, "red_promo"), (0.01, 0.54, 0.02, "mint")):
        parts.append(turned(((0.13, 0), (0.137, 0.012), (0.137, 0.235), (0.128, 0.25)), (x, y, z), "tile_cold_light", sides=12))
        parts.append(turned(((0.14, 0.05), (0.14, 0.2)), (x, y, z), tone, sides=12))
        parts.append(turned(((0.11, 0.245), (0.105, 0.262)), (x, y, z), "tile_cold", sides=10))
    save("stock_goods_tins", {"Goods": parts}, 1500)


def goods_bins():
    """Plastic bins with everything that had no place."""
    fresh(94)
    parts = []

    def bin_of(x, y, z, yaw, tone, size=1.0):
        w, h, d = 0.5 * size, 0.27 * size, 0.56 * size
        parts.append(box((w, h, d), (x, y + h / 2, z), tone, bevel=0.03, turn=(0, yaw, 0)))
        parts.append(box((w * 1.08, h * 0.16, d * 1.06), (x, y + h * 0.94, z), tone, bevel=0.014, turn=(0, yaw, 0)))
        put = placed(x, z, yaw)
        parts.append(box((w * 0.4, h * 0.34, 0.02), put(0, y + h * 0.46, -d / 2 - 0.004), TAPE, bevel=0.005, turn=(0, yaw, 0)))

    bin_of(-0.28, 0, 0, 3, "player_blue")
    bin_of(0.28, 0, 0.02, -4, "coral")
    bin_of(-0.26, 0.285, 0, -5, "mint", 0.94)
    # A coil of rope and a roll of tape on the lower one.
    for i in range(3):
        parts.append(tube([(0.28 + (0.15 - 0.012 * i) * math.cos(a), 0.305 + 0.04 * i, 0.03 + (0.15 - 0.012 * i) * math.sin(a))
                           for a in (math.tau * k / 14 for k in range(14))], 0.026, "gold_sky_dark", sides=5, closed=True))
    save("stock_goods_bins", {"Goods": parts}, 900)


def floor_load():
    """A pallet that somebody was still unpacking: 1.15 by 0.95 m."""
    fresh(95)
    parts = pallet(1.15, 0.95, 0.14, slats=6)
    parts += carton((0.52, 0.46, 0.56), (-0.25, 0.14, 0.03), 4, "red_promo")
    parts += carton((0.44, 0.38, 0.5), (0.28, 0.14, 0.05), -5, "mint_dark", tone="wood_honey", is_open=True)
    for i in range(5):
        a = math.tau * i / 5
        parts.append(ball(0.05, (0.28 + 0.1 * math.cos(a), 0.54, 0.05 + 0.1 * math.sin(a)), ("coral", "yellow_market")[i % 2], sides=7, rings=5))
    parts += carton((0.4, 0.27, 0.42), (-0.24, 0.6, 0.02), -8, "player_blue")
    save("stock_floor_load", {"Goods": parts}, 1400)


def wheel(x, z, radius, wide):
    parts = [rod(radius, wide, (x, radius, z), "indigo_dark", sides=16, bevel=0.035, turn=(0, 0, 90))]
    parts.append(rod(radius * 0.56, wide + 0.02, (x, radius, z), "yellow_market", sides=12, bevel=0.012, turn=(0, 0, 90)))
    parts.append(rod(radius * 0.22, wide + 0.06, (x, radius, z), "tile_cold_light", sides=8, bevel=0.01, turn=(0, 0, 90)))
    return parts


def forklift():
    """The forklift that holds up the nest: what one remembers of this room. It is as big as its
    colliders, which are the scene's, and the nest stands on its roof at y 2.11."""
    fresh(96)
    yellow, dark, steel = "yellow_market", "tile_cold_dark", "tile_cold_light"
    # Seen from the side, the front at -z: in slab's x and y, turned to lie along z.
    side_view = [(-0.62, 0.24), (0.55, 0.24), (0.6, 0.42), (0.6, 0.72), (0.46, 0.9), (0.02, 0.9), (-0.08, 0.66), (-0.38, 0.66), (-0.46, 0.92), (-0.58, 0.92)]
    parts = [slab(side_view, 1.06, (0, 0, 0), yellow, bevel=0.045, rounds=2, turn=(0, -90, 0))]
    # The counterweight, rounder than the rest.
    tail = [(0.4, 0.2), (0.86, 0.24), (0.98, 0.36), (1.0, 0.72), (0.9, 0.93), (0.4, 0.96)]
    parts.append(slab(tail, 1.14, (0, 0, 0), "red_promo", bevel=0.07, rounds=2, turn=(0, -90, 0)))
    for i in range(4):
        parts.append(box((0.62, 0.035, 0.03), (0, 0.48 + i * 0.085, 0.995), "red_promo_dark", bevel=0.008))
    for x in (-0.42, 0.42):
        parts.append(rod(0.062, 0.03, (x, 0.62, 1.0), "amber_light", sides=10, bevel=0.008, turn=(90, 0, 0), mat="emissive"))
        parts.append(box((0.13, 0.11, 0.05), (x * 0.98, 0.79, -0.6), dark, bevel=0.014))
        parts.append(rod(0.058, 0.04, (x * 0.98, 0.79, -0.63), "cream_light", sides=10, bevel=0.008, turn=(90, 0, 0), mat="emissive"))
    # Hazard stripes on the flanks.
    for side in (-1, 1):
        for i in range(4):
            z = -0.28 + i * 0.2
            parts.append(shape([(side * 0.536, 0.3, z), (side * 0.536, 0.3, z + 0.09), (side * 0.536, 0.44, z + 0.17), (side * 0.536, 0.44, z + 0.08)],
                               [[0, 1, 2, 3] if side < 0 else [3, 2, 1, 0]], dark))
    for x in (-0.53, 0.53):
        parts += wheel(x, -0.42, 0.29, 0.22) + wheel(x, 0.62, 0.26, 0.2)
    # Seat, wheel, levers.
    parts.append(box((0.5, 0.13, 0.46), (0, 0.97, 0.2), "indigo", bevel=0.045, rounds=2))
    parts.append(box((0.48, 0.52, 0.13), (0, 1.21, 0.43), "indigo", bevel=0.05, rounds=2, turn=(-9, 0, 0)))
    parts.append(tube([(0, 0.9, -0.44), (0, 1.16, -0.27)], 0.032, dark, sides=8))
    ring = [(0.16 * math.cos(a), 1.18 + 0.085 * math.sin(a), -0.255 + 0.135 * math.sin(a)) for a in (math.tau * i / 14 for i in range(14))]
    parts.append(tube(ring, 0.024, dark, sides=6, closed=True))
    for x in (0.2, 0.28):
        parts.append(tube([(x, 0.9, -0.42), (x, 1.07, -0.37)], 0.014, steel, sides=5))
        parts.append(ball(0.032, (x, 1.09, -0.364), "red_promo", sides=7, rings=5))
    # The cage over the driver, and the light on it.
    for x in (-0.47, 0.47):
        parts.append(tube([(x, 0.88, -0.5), (x, 1.5, -0.43), (x, 2.04, -0.36)], 0.038, dark, sides=7))
        parts.append(tube([(x, 0.9, 0.62), (x, 1.5, 0.62), (x, 2.04, 0.58)], 0.038, dark, sides=7))
        parts.append(box((0.09, 0.09, 1.1), (x, 2.06, 0.11), dark, bevel=0.02))
    for i in range(6):
        parts.append(box((0.94, 0.06, 0.07), (0, 2.07, -0.38 + i * 0.195), dark, bevel=0.014))
    parts.append(turned(((0.075, 0), (0.07, 0.02), (0.062, 0.1), (0.03, 0.135)), (0.47, 1.52, 0.69), "amber", sides=10, mat="emissive"))
    parts.append(box((0.14, 0.03, 0.14), (0.47, 1.5, 0.69), dark, bevel=0.008))
    # The mast, its chain and the forks with what they carry.
    for x in (-0.34, 0.34):
        parts.append(box((0.11, 2.34, 0.13), (x, 1.35, -0.72), dark, bevel=0.018))
        parts.append(box((0.05, 2.2, 0.03), (x * 0.78, 1.3, -0.77), steel, bevel=0.006))
        parts.append(box((0.13, 0.075, 1.0), (x * 0.92, 0.42, -1.3), steel, bevel=0.018))
        parts.append(box((0.13, 0.62, 0.07), (x * 0.92, 0.7, -0.84), steel, bevel=0.016))
    for y in (0.56, 0.94, 2.44):
        parts.append(box((0.84 if y < 2 else 0.79, 0.1, 0.06), (0, y, -0.8 if y < 2 else -0.72), dark, bevel=0.014))
    for i in range(11):
        parts.append(box((0.05, 0.075, 0.03), (0, 1.06 + i * 0.125, -0.74), steel, bevel=0))
    carried = pallet(0.92, 0.86, 0.12, 0, -1.3, slats=4)
    for part in carried:
        # In Blender's axes, where up is z.
        part.location.z += 0.46
    parts += carried
    parts += carton((0.62, 0.46, 0.62), (0.02, 0.58, -1.3), 4, "red_promo")
    save("stock_forklift", {"Forklift": parts}, 4800)


def leaning_pallets():
    """Two empty ones against the wall, 1.2 m wide."""
    fresh(97)
    parts = []
    for i, (x, tilt) in enumerate(((0.0, 6), (0.06, 8))):
        foot = -0.16 - i * 0.11
        t = math.radians(tilt)

        def up(px, along, out, x=x, foot=foot, t=t):
            return (x + px, along * math.cos(t), foot + along * math.sin(t) - out)

        for k in range(5):
            parts.append(box((1.16, 0.16, 0.025), up(0, 0.1 + k * 0.22, 0.05), ("wood_honey", "wood_honey_light")[(i + k) % 2], bevel=0.007, turn=(tilt, 0, 0)))
        for px in (-0.52, 0, 0.52):
            parts.append(box((0.08, 1.06, 0.07), up(px, 0.54, 0.0), "wood_honey_dark", bevel=0.01, turn=(tilt, 0, 0)))
    save("stock_leaning_pallets", {"Pallets": parts}, 800)


def hand_truck():
    """A two wheeled cart on its foot, its back at z 0."""
    fresh(98)
    red, dark = "player_blue", "tile_cold_dark"
    parts = [box((0.46, 0.03, 0.26), (0, 0.03, -0.3), red, bevel=0.008)]
    for x in (-0.18, 0.18):
        parts.append(tube([(x, 0.04, -0.2), (x, 0.9, -0.14), (x, 1.2, -0.1), (x * 0.8, 1.3, -0.06)], 0.022, red, sides=7))
        parts.append(rod(0.12, 0.07, (x * 1.5, 0.12, -0.12), "indigo_dark", sides=14, bevel=0.02, turn=(0, 0, 90)))
        parts.append(rod(0.06, 0.085, (x * 1.5, 0.12, -0.12), "cream", sides=10, bevel=0.008, turn=(0, 0, 90)))
    parts.append(tube([(-0.144, 1.3, -0.06), (0.144, 1.3, -0.06)], 0.026, dark, sides=7))
    parts.append(rod(0.018, 0.5, (0, 0.12, -0.12), dark, sides=6, bevel=0, turn=(0, 0, 90)))
    for y in (0.3, 0.55, 0.8, 1.02):
        parts.append(box((0.36, 0.05, 0.022), (0, y, -0.2 + y * 0.07), red, bevel=0.006))
    save("stock_hand_truck", {"Truck": parts}, 900)


def extinguisher():
    """On its plate, 0.3 m wide, back at z 0."""
    fresh(99)
    parts = [slab(rounded(0.34, 0.66, 0.05, 2), 0.02, (0, 0.33, -0.01), "cream_light", bevel=0.006),
             turned(((0.085, 0), (0.1, 0.02), (0.1, 0.36), (0.07, 0.43), (0.032, 0.455), (0.032, 0.49)), (0, 0.06, -0.125), "red_promo", sides=14),
             turned(((0.103, 0.13), (0.103, 0.27)), (0, 0.06, -0.125), "cream", sides=14),
             box((0.06, 0.05, 0.07), (0, 0.56, -0.125), "tile_cold_dark", bevel=0.012), box((0.03, 0.024, 0.16), (0, 0.595, -0.16), "tile_cold_dark", bevel=0.006, turn=(-10, 0, 0)),
             tube([(0.03, 0.56, -0.125), (0.13, 0.52, -0.125), (0.145, 0.36, -0.125), (0.13, 0.22, -0.13)], 0.016, "indigo_dark", sides=6),
             turned(((0.018, 0), (0.034, 0.11)), (0.13, 0.23, -0.13), "indigo_dark", sides=8, turn=(180, 0, 0))]
    save("stock_extinguisher", {"Extinguisher": parts}, 600)


def build():
    for make in (goods_cartons, goods_sacks, goods_bottles, goods_tins, goods_bins, floor_load, forklift, leaning_pallets, hand_truck,
                 extinguisher):
        make()
