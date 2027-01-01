"""What fills the cold room (module 06): frozen goods for its shelves, three things caught in the
ice, the meat on its rail, snow on the floor and the coats nobody came back for.

Written with the kit of the home island, in Godot's axes: a model stands on y 0 with its front at
-z. The meat hangs from y 0, and what goes on a wall has its back at z 0."""

import math

from mathutils import Matrix, Vector

from kit import ball, box, face_out, fresh, rod, rounded, save, shape, slab, smooth_to, tube, turned

SNOW = "cream_light"
ICE = "tile_cold_light"


def capsule(start, end, radius, tone, sides=8):
    """A sausage: a tube that closes at both ends."""
    steps = ((0.0, 0.35), (0.06, 0.8), (0.16, 1.0), (0.84, 1.0), (0.94, 0.8), (1.0, 0.35))
    path = [tuple(a + (b - a) * t for a, b in zip(start, end)) for t, _ in steps]
    made = tube(path, [radius * wide for _, wide in steps], tone, sides=sides)
    smooth_to(made, 70)
    return made


def fish(at, length, tone, belly, turn=(0, 0, 0)):
    """Lies along x, head at -x, flat on its side like a fish of a market stall; turn is of the whole."""
    spin = Matrix.Rotation(math.radians(turn[1]), 3, "Y") @ Matrix.Rotation(math.radians(turn[0]), 3, "X") \
        @ Matrix.Rotation(math.radians(turn[2]), 3, "Z")

    def put(point):
        return tuple(Vector(at) + spin @ (Vector(point) * length))

    parts = []
    # The body: oval sections from the mouth to the root of the tail.
    sections = ((-0.5, 0.045, 0.03), (-0.46, 0.085, 0.055), (-0.36, 0.14, 0.085), (-0.2, 0.175, 0.1), (0.0, 0.165, 0.095),
                (0.18, 0.115, 0.065), (0.32, 0.055, 0.035), (0.38, 0.045, 0.028))
    sides = 8
    points, faces = [], []
    for x, tall, thick in sections:
        points += [put((x, tall * math.sin(math.tau * k / sides), thick * math.cos(math.tau * k / sides)))
                   for k in range(sides)]
    for r in range(len(sections) - 1):
        a, b = r * sides, (r + 1) * sides
        faces += [[a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k] for k in range(sides)]
    faces += [[sides - 1 - k for k in range(sides)], [len(points) - sides + k for k in range(sides)]]
    body = shape(points, faces, tone)
    face_out(body)
    smooth_to(body, 60)
    parts.append(body)

    for outline, thick in (([(0.34, 0.03), (0.34, -0.03), (0.5, -0.17), (0.46, 0.0), (0.5, 0.17)], 0.03),
                           ([(-0.2, 0.15), (0.14, 0.11), (0.1, 0.2), (-0.06, 0.25)], 0.025),
                           ([(-0.08, -0.15), (0.1, -0.21), (0.1, -0.13)], 0.025)):
        parts.append(slab([(x * length, y * length) for x, y in outline], thick * length, at, belly, bevel=0, turn=turn))
    for side in (-1, 1):
        parts.append(ball(0.034 * length, put((-0.38, 0.045, side * 0.07)), SNOW, sides=7, rings=5))
        parts.append(ball(0.019 * length, put((-0.388, 0.048, side * 0.098)), "indigo_dark", sides=5, rings=4))
        gill = [put((-0.27 + 0.03 * math.cos(a), 0.1 * math.sin(a), side * (0.088 + 0.012 * math.cos(a))))
                for a in (math.pi * (i / 3 - 0.5) for i in range(4))]
        parts.append(tube(gill, 0.01 * length, belly, sides=4))
    return parts


def tub(x, z, tone, lid, y=0.0, size=1.0):
    r, h = 0.15 * size, 0.24 * size
    return [turned(((r * 0.78, 0), (r * 0.9, h * 0.5), (r * 0.98, h * 0.95)), (x, y, z), tone, sides=10),
            turned(((r * 0.87, h * 0.26), (r * 0.975, h * 0.74)), (x, y, z), lid, sides=10),
            turned(((r * 1.06, h * 0.9), (r * 1.06, h * 1.04), (r * 0.9, h * 1.1)), (x, y, z), lid, sides=10)]


def goods_tubs():
    """Ice cream of five flavours, and peas that nobody wanted before the end of the world either."""
    fresh(60)
    parts = []
    for x, z, tone, lid in ((-0.42, -0.2, "cream", "red_promo"), (-0.1, -0.22, "cream_dark", "indigo_light"),
                            (-0.27, 0.13, "cream", "mint"), (0.08, 0.14, "cream_dark", "coral"), (-0.44, 0.24, "cream", "yellow_market")):
        parts += tub(x, z, tone, lid)
    parts += tub(-0.25, -0.06, "cream", "coral", y=0.27, size=0.96)
    for x, z, y, tilt, tone in ((0.37, -0.14, 0.0, 4, "mint_dark"), (0.37, 0.14, 0.0, -5, "mint"), (0.38, -0.0, 0.17, 2, "mint_dark")):
        parts.append(ball(0.2, (x, y + 0.095, z), tone, sides=10, rings=6, scale=(1.0, 0.5, 0.66), turn=(0, tilt * 3, tilt)))
        parts.append(box((0.19, 0.012, 0.13), (x, y + 0.196, z), SNOW, bevel=0, turn=(0, tilt * 3, tilt)))
        for side in (-1, 1):
            parts.append(box((0.03, 0.05, 0.19), (x + side * 0.205, y + 0.095, z), tone, bevel=0, turn=(0, tilt * 3, tilt)))
    save("cold_goods_tubs", {"Goods": parts}, 1400)


def goods_fish():
    """Two fish on crushed ice, in a white box."""
    chance = fresh(61)
    w, d, h, t = 1.06, 0.62, 0.24, 0.05
    parts = [box((w, 0.04, d), (0, 0.02, 0), SNOW, bevel=0.01)]
    for side in (-1, 1):
        parts.append(box((w, h, t), (0, h / 2, side * (d - t) / 2), SNOW, bevel=0.016))
        parts.append(box((t, h, d - 2 * t), (side * (w - t) / 2, h / 2, 0), SNOW, bevel=0.012))
    parts.append(box((w * 0.5, 0.1, 0.012), (0, h * 0.52, -d / 2 - 0.002), "player_blue", bevel=0))
    for i in range(3):
        parts.append(ball(0.03, (-0.14 + i * 0.14, h * 0.52, -d / 2 - 0.006), SNOW, sides=6, rings=4, scale=(1.3, 0.7, 0.3)))
    for i in range(22):
        x, z = chance.uniform(-0.45, 0.45), chance.uniform(-0.21, 0.21)
        parts.append(box((0.1, 0.08, 0.09), (x, 0.17 + chance.uniform(-0.01, 0.04), z), ICE if i % 3 else "mint_light", bevel=0,
                         turn=(chance.uniform(-40, 40), chance.uniform(0, 90), chance.uniform(-40, 40))))
    parts += fish((-0.1, 0.27, -0.12), 0.74, "player_blue", ICE, turn=(-82, 8, 0))
    parts += fish((0.12, 0.275, 0.13), 0.66, "coral", "cream", turn=(-95, 186, 0))
    save("cold_goods_fish", {"Goods": parts}, 1500)


def goods_poultry():
    """Two turkeys for a dinner of many years ago, each on its tray."""
    fresh(62)
    parts = []
    for x, yaw, size in ((-0.28, 18, 1.0), (0.29, -24, 0.88)):
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))

        def at(px, py, pz, x=x, c=c, s=s, size=size):
            return (x + (px * c + pz * s) * size, py * size, (-px * s + pz * c) * size)

        parts.append(slab(rounded(0.52 * size, 0.62 * size, 0.1, 2), 0.045, (x, 0.024, 0), "red_promo_dark", bevel=0.012, turn=(-90, yaw, 0)))
        parts.append(ball(0.21 * size, at(0, 0.2, 0.02), "wood_honey_light", sides=10, rings=7, scale=(0.98, 0.82, 1.2), turn=(0, yaw, 0)))
        parts.append(ball(0.14 * size, at(0, 0.28, -0.08), "wood_honey_light", sides=8, rings=6, scale=(1.05, 0.7, 1.0), turn=(0, yaw, 0)))
        for side in (-1, 1):
            parts.append(ball(0.1 * size, at(side * 0.17, 0.17, 0.1), "wood_honey", sides=7, rings=5, scale=(0.78, 0.9, 1.35), turn=(18, yaw + side * 14, 0)))
            parts.append(tube([at(side * 0.15, 0.2, 0.2), at(side * 0.11, 0.25, 0.32)], [0.045 * size, 0.022 * size], "cream", sides=6))
            parts.append(ball(0.032 * size, at(side * 0.105, 0.258, 0.335), SNOW, sides=6, rings=4))
            parts.append(ball(0.07 * size, at(side * 0.2, 0.2, -0.1), "wood_honey", sides=6, rings=5, scale=(0.6, 0.7, 1.3), turn=(0, yaw - side * 20, 0)))
    save("cold_goods_poultry", {"Goods": parts}, 1400)


def goods_boxes():
    """Lasagna by the dozen, one box fallen on its side, and a bag of ice in a room full of it."""
    fresh(63)
    parts = []

    def dinner(x, y, z, yaw, tone, band, size=(0.42, 0.09, 0.3)):
        c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        w, h, d = size
        parts.append(box(size, (x, y + h / 2, z), tone, bevel=0.012, turn=(0, yaw, 0)))
        parts.append(box((w * 0.62, h * 0.62, 0.008), (x - s * (d / 2 + 0.001), y + h / 2, z - c * (d / 2 + 0.001)), band, bevel=0, turn=(0, yaw, 0)))
        parts.append(box((w * 0.7, 0.008, d * 0.6), (x, y + h + 0.001, z), band, bevel=0, turn=(0, yaw, 0)))

    for i, (yaw, tone, band) in enumerate(((2, "red_promo", "cream_light"), (-3, "player_blue", "yellow_market"), (5, "red_promo", "cream_light"),
                                          (-1, "mint_dark", "cream_light"), (7, "player_blue", "yellow_market"))):
        dinner(-0.34, i * 0.092, -0.04, yaw, tone, band)
    for i, (yaw, tone, band) in enumerate(((-4, "mint_dark", "cream_light"), (6, "red_promo", "cream_light"), (-2, "player_blue", "yellow_market"))):
        dinner(0.1, i * 0.092, 0.06, yaw, tone, band)
    parts.append(box((0.42, 0.3, 0.09), (0.12, 0.155, -0.27), "red_promo", bevel=0.012, turn=(-12, -14, 0)))
    parts.append(box((0.27, 0.16, 0.01), (0.108, 0.162, -0.322), "cream_light", bevel=0, turn=(-12, -14, 0)))
    parts.append(ball(0.21, (0.45, 0.16, 0.06), ICE, sides=10, rings=7, scale=(0.62, 0.78, 0.9), turn=(0, 10, 4)))
    parts.append(turned(((0.05, 0), (0.028, 0.03), (0.06, 0.09), (0.075, 0.11)), (0.44, 0.31, 0.06), ICE, sides=9))
    parts.append(tube([(0.44 + 0.034 * math.cos(a), 0.342, 0.06 + 0.034 * math.sin(a)) for a in (math.tau * i / 8 for i in range(8))],
                      0.011, "player_blue", sides=5, closed=True))
    parts.append(box((0.13, 0.13, 0.014), (0.435, 0.17, -0.12), "player_blue", bevel=0, turn=(0, 8, 4)))
    save("cold_goods_boxes", {"Goods": parts}, 1000)


def meat_rail():
    """Two hams, ribs, salamis and a string of sausages on hooks, 4.2 m of them along x."""
    fresh(64)
    parts = [box((4.2, 0.14, 0.1), (0, -0.2, 0), "tile_cold", bevel=0.02), box((4.2, 0.035, 0.2), (0, -0.13, 0), "tile_cold_light", bevel=0.01),
             box((4.2, 0.035, 0.2), (0, -0.27, 0), "tile_cold_light", bevel=0.01)]
    for x in (-1.7, 0, 1.7):
        parts.append(box((0.1, 0.13, 0.24), (x, -0.06, 0), "tile_cold_dark", bevel=0.015))

    def hook(x):
        parts.append(rod(0.075, 0.05, (x, -0.31, 0.0), "tile_cold_dark", sides=8, bevel=0, turn=(90, 0, 0)))
        loop = [(x, -0.32, 0), (x, -0.45, 0), (x + 0.045, -0.5, 0), (x + 0.045, -0.56, 0), (x, -0.6, 0), (x - 0.045, -0.57, 0)]
        parts.append(tube(loop, 0.018, ICE, sides=5))

    def ham(x, size, yaw):
        """A leg in its net, hung by the bone."""
        hook(x)
        wide = ((-0.64, 0.05), (-0.76, 0.085), (-0.92, 0.155), (-1.1, 0.235), (-1.27, 0.27), (-1.42, 0.235), (-1.52, 0.13))
        parts.append(turned([(r, y) for y, r in reversed(wide)], (x, 0, 0), "terracotta", sides=12, turn=(0, yaw, 0), scale=(size, 1, size * 0.8)))
        parts.append(tube([(x, -0.53, 0), (x, -0.66, 0)], [0.05, 0.034], SNOW, sides=8))
        for side in (-1, 1):
            parts.append(ball(0.045, (x + side * 0.03, -0.53, 0), SNOW, sides=7, rings=5))
        for y, r in wide[2:6:2]:
            parts.append(tube([(x + (r + 0.004) * size * math.cos(a), y, (r + 0.004) * size * 0.8 * math.sin(a)) for a in
                               (math.tau * i / 12 for i in range(12))], 0.013, "cream_light", sides=4, closed=True))
        for i in range(4):
            a = math.tau * (i + 0.5) / 4
            parts.append(tube([(x + (r + 0.006) * size * math.cos(a), y, (r + 0.006) * size * 0.8 * math.sin(a)) for y, r in wide[1:]],
                              0.013, "cream_light", sides=4))

    ham(-1.65, 1.1, 0)
    ham(1.0, 1.0, 30)
    # Ribs: a slab of meat, bones across it.
    hook(-0.8)
    outline = [(-0.25, -1.5), (0.17, -1.55), (0.29, -1.2), (0.27, -0.78), (0.1, -0.6), (-0.12, -0.6), (-0.27, -0.8), (-0.3, -1.2)]
    parts.append(slab(outline, 0.13, (-0.8, 0, 0), "red_promo_dark", bevel=0.045, rounds=2))
    for i in range(6):
        y = -0.78 - i * 0.125
        for side in (-1, 1):
            parts.append(tube([(-1.04, y + 0.02, side * 0.066), (-0.8, y - 0.03, side * 0.084), (-0.56, y + 0.02, side * 0.066)],
                              0.026, "cream", sides=5))
    hook(0.1)
    for dx, low, tone in ((-0.1, -1.32, "red_promo_dark"), (0.1, -1.18, "terracotta_dark")):
        parts.append(tube([(0.1 + dx * 0.3, -0.58, 0), (0.1 + dx, -0.72, 0)], 0.01, "wood_honey_light", sides=4))
        parts.append(capsule((0.1 + dx, -0.7, 0), (0.1 + dx, low, 0), 0.085, tone, sides=9))
        for i in range(3):
            y = -0.82 - i * 0.14
            parts.append(tube([(0.1 + dx + 0.088 * math.cos(a), y, 0.088 * math.sin(a)) for a in (math.tau * k / 10 for k in range(10))],
                              0.008, SNOW, sides=4, closed=True))
    hook(1.72)
    points = [(1.72 + 0.19 * math.cos(a) * (0.75 + 0.25 * math.sin(a)), -1.04 + 0.46 * math.sin(a), 0.03 * math.cos(2 * a))
              for a in (math.pi / 2 + math.tau * i / 9 for i in range(9))]
    for i, start in enumerate(points):
        parts.append(capsule(start, points[(i + 1) % 9], 0.055, "coral_dark" if i % 2 else "coral", sides=6))
    save("cold_meat_rail", {"Meat": parts}, 4000)


def penguin():
    """The mascot of the freezers, caught at the worst moment: what one remembers of this room."""
    fresh(65)
    parts = [turned(((0.2, 0.05), (0.31, 0.1), (0.37, 0.24), (0.37, 0.4), (0.31, 0.58), (0.23, 0.7), (0.21, 0.76)), (0, 0, 0), "indigo_dark", sides=18,
                    scale=(1, 1, 0.92)),
             ball(0.27, (0, 0.9, 0), "indigo_dark", sides=16, rings=10, scale=(1, 0.92, 0.95)),
             ball(0.3, (0, 0.37, -0.15), SNOW, sides=16, rings=10, scale=(0.9, 1.02, 0.86))]
    for side in (-1, 1):
        parts.append(ball(0.125, (side * 0.105, 0.92, -0.165), SNOW, sides=12, rings=9, scale=(0.95, 1.1, 0.75)))
        parts.append(ball(0.042, (side * 0.085, 0.935, -0.257), "indigo_dark", sides=9, rings=7, scale=(1, 1.1, 0.5)))
        parts.append(ball(0.014, (side * 0.085 + 0.016, 0.955, -0.279), SNOW, sides=6, rings=4))
        # The wings are thrown up.
        parts.append(ball(0.2, (side * 0.43, 0.68, 0.0), "indigo_dark", sides=10, rings=8, scale=(0.3, 1.0, 0.62), turn=(0, 0, -side * 48)))
        parts.append(ball(0.15, (side * 0.15, 0.055, -0.13), "yellow_market", sides=10, rings=6, scale=(0.85, 0.36, 1.2), turn=(0, side * -16, 0)))
        for toe in (-1, 0, 1):
            parts.append(ball(0.05, (side * 0.16 + toe * 0.07, 0.04, -0.3), "yellow_market", sides=6, rings=4, scale=(0.8, 0.7, 1.2)))
    parts.append(turned(((0.075, 0), (0.07, 0.05), (0.045, 0.12), (0.012, 0.17)), (0, 0.85, -0.21), "yellow_market", sides=10, turn=(-90, 0, 0), scale=(1.2, 1, 0.75)))
    parts.append(ball(0.06, (0, 0.795, -0.265), "red_promo_dark", sides=9, rings=6, scale=(1, 0.8, 0.5)))
    scarf = [(0.245 * math.cos(a), 0.715 + 0.012 * math.sin(3 * a), 0.235 * math.sin(a)) for a in (math.tau * i / 18 for i in range(18))]
    parts.append(tube(scarf, 0.058, "red_promo", sides=8, closed=True))
    parts.append(box((0.13, 0.3, 0.05), (0.15, 0.55, -0.385), "red_promo", bevel=0.018, turn=(12, -14, 8)))
    for i in range(2):
        parts.append(box((0.136, 0.035, 0.056), (0.139 + 0.014 * i, 0.46 + i * 0.09, -0.404 + 0.019 * i), "cream_light", bevel=0.01, turn=(12, -14, 8)))
    # The paper cap of who works at the counter.
    parts.append(turned(((0.2, 0), (0.215, 0.02), (0.2, 0.1), (0.17, 0.11)), (0, 1.07, 0.02), "cream_light", sides=14, turn=(8, 0, -7)))
    parts.append(turned(((0.214, 0.03), (0.22, 0.035), (0.212, 0.065), (0.2, 0.07)), (0, 1.07, 0.02), "red_promo", sides=14, turn=(8, 0, -7)))
    save("cold_penguin", {"Penguin": parts}, 3200)


def big_fish():
    """The one that did not get away. On its tail, with its mouth to the ceiling."""
    fresh(66)
    parts = fish((0, 0.64, 0), 1.24, "player_blue", "mint_light", turn=(0, 0, -90))
    parts.append(turned(((0.055, 0), (0.07, 0.02), (0.052, 0.045), (0.03, 0.03)), (0, 1.245, 0), "coral", sides=10))
    save("cold_big_fish", {"Fish": parts}, 600)


def popsicle():
    """As tall as a wizard without the hat, with one bite."""
    fresh(67)
    body = [(x, y + 0.66) for x, y in rounded(0.56, 0.78, 0.2, 5)]
    bitten = []
    for x, y in body:
        if x > 0.02 and y > 0.84:
            continue
        bitten.append((x, y))
    bite = [(0.28, 0.82), (0.2, 0.79), (0.14, 0.84), (0.15, 0.91), (0.07, 0.93), (0.03, 0.99), (0.02, 1.05)]
    first = next(i for i, (x, y) in enumerate(bitten) if x < 0 and y > 0.84)
    outline = bitten[:first] + bite + bitten[first:]
    parts = [slab(outline, 0.22, (0, 0, 0), "red_promo", bevel=0.05, rounds=2)]
    low = [(x, y) for x, y in outline if y < 0.66]
    parts.append(slab([(x * 1.025, y if y > 0.3 else y - 0.008) for x, y in low], 0.235, (0, 0, 0), "cream_light", bevel=0.05, rounds=2))
    parts.append(slab(rounded(0.13, 0.5, 0.06, 4), 0.055, (0, 0.27, 0), "wood_honey_light", bevel=0.012))
    for x in (-0.13, 0.13):
        for face in (-1, 1):
            parts.append(box((0.07, 0.56, 0.02), (x, 0.63, face * 0.118), "cream", bevel=0.008))
    save("cold_popsicle", {"Popsicle": parts}, 1000)


def snowflake():
    """Six arms of light around the name of the sector, back at z 0."""
    fresh(68)
    parts = [slab([(0.1 * math.cos(math.tau * i / 6), 0.1 * math.sin(math.tau * i / 6)) for i in range(6)], 0.05, (0, 0, -0.03), ICE, bevel=0, mat="emissive")]
    for i in range(6):
        turn = i * 60.0
        a = math.radians(turn)

        def out(along, aside, a=a):
            return (along * math.cos(a) - aside * math.sin(a), along * math.sin(a) + aside * math.cos(a), -0.03)

        parts.append(box((0.4, 0.05, 0.04), out(0.25, 0), ICE, bevel=0, turn=(0, 0, turn), mat="emissive"))
        for along, reach in ((0.24, 0.13), (0.35, 0.1)):
            for side in (-1, 1):
                parts.append(box((reach, 0.04, 0.036), out(along + reach * 0.34, side * reach * 0.36), ICE, bevel=0,
                                 turn=(0, 0, turn + side * 48), mat="emissive"))
    save("cold_snowflake", {"Flake": parts}, 500)


def snow(seed, wide, deep, tall, share_of_top):
    """A heap with a wavy rim, as high as tall in the middle and nothing at the edge."""
    chance = fresh(seed)
    count, rings = 22, (0.3, 0.58, 0.82, 1.0)
    rim = []
    for i in range(count):
        a = math.tau * i / count
        far = 1.0 + 0.14 * math.sin(3 * a + seed) + 0.09 * math.sin(5 * a) + chance.uniform(-0.05, 0.05)
        rim.append((wide / 2 * far * math.cos(a), deep / 2 * far * math.sin(a)))
    points, faces = [(0, tall, 0)], []
    for share in rings:
        flat = max(0.0, (share - share_of_top) / (1 - share_of_top))
        points += [(x * share, tall * (1 - flat ** 2) * (1 + 0.16 * math.sin(4 * k / count * math.tau + seed) * (share < 1)), z * share)
                   for k, (x, z) in enumerate(rim)]
    for k in range(count):
        n = (k + 1) % count
        faces.append([0, 1 + n, 1 + k])
        for r in range(len(rings) - 1):
            a, b = 1 + r * count, 1 + (r + 1) * count
            faces.append([a + k, a + n, b + n, b + k])
    return [shape(points, faces, SNOW)]


def snow_drift():
    """Snow blown into a corner, or around the foot of a block of ice."""
    save("cold_snow_drift", {"Snow": snow(70, 1.9, 1.1, 0.26, 0.0)}, 200)


def ice_cap():
    """What settled on a block of ice, as wide as its top."""
    save("cold_ice_cap", {"Snow": snow(71, 1.24, 1.24, 0.29, 0.1)}, 200)


def coats():
    """Three pegs on a board, two coats and a cap: who came in without them is still here."""
    fresh(72)
    parts = [box((1.5, 0.18, 0.05), (0, 1.9, -0.025), "wood_honey", bevel=0.015)]
    for x in (-0.5, 0.0, 0.5):
        parts.append(tube([(x, 1.9, -0.04), (x, 1.89, -0.12), (x, 1.94, -0.155)], 0.02, "tile_cold_dark", sides=7))

    def coat(x, tone, trim, tilt):
        body = slab([(0.25, 0.9), (0.27, 1.25), (0.2, 1.66), (0.08, 1.77), (-0.08, 1.77), (-0.2, 1.66), (-0.27, 1.25), (-0.25, 0.9)], 0.17,
                    (x, 0, -0.12), tone, bevel=0.05, rounds=2, turn=(0, 0, tilt))
        parts.append(body)
        for side in (-1, 1):
            parts.append(tube([(x + side * 0.19, 1.63, -0.12), (x + side * 0.31, 1.35, -0.13), (x + side * 0.33, 1.06, -0.15)], [0.08, 0.085, 0.075], tone, sides=9))
            parts.append(tube([(x + side * 0.33, 1.07, -0.149), (x + side * 0.332, 1.0, -0.153)], 0.088, trim, sides=9))
            parts.append(box((0.15, 0.13, 0.03), (x + side * 0.125, 1.08, -0.212), trim, bevel=0.012))
        collar = [(x + 0.135 * math.cos(a), 1.74 + 0.035 * math.sin(a), -0.13 + 0.1 * math.sin(a)) for a in (math.tau * i / 12 for i in range(12))]
        parts.append(tube(collar, 0.062, trim, sides=7, closed=True))
        parts.append(box((0.03, 0.72, 0.02), (x, 1.28, -0.21), trim, bevel=0.006))
        for i in range(3):
            parts.append(ball(0.02, (x + 0.035, 1.5 - i * 0.2, -0.212), "cream_light", sides=6, rings=4))

    coat(-0.5, "yellow_market", "cream_light", 2)
    coat(0.5, "player_blue", "cream_light", -2)
    parts.append(ball(0.16, (0, 1.84, -0.15), "red_promo", sides=12, rings=8, scale=(1, 0.8, 0.85)))
    parts.append(turned(((0.16, 0), (0.172, 0.02), (0.165, 0.06), (0.15, 0.065)), (0, 1.74, -0.15), "cream_light", sides=12, scale=(1, 1, 0.85)))
    parts.append(ball(0.05, (0, 1.985, -0.15), "cream_light", sides=8, rings=6))
    save("cold_coats", {"Coats": parts}, 2200)


def build():
    for make in (goods_tubs, goods_fish, goods_poultry, goods_boxes, meat_rail, penguin, big_fish, popsicle, snowflake,
                 snow_drift, ice_cap, coats):
        make()
