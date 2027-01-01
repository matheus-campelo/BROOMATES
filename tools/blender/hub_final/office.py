"""The counter of the Guild and the broom workshop (hub_island.tscn). Both keep the place and the
size of their colliders; their front is -z."""

import math

from kit import ball, box, fresh, rod, rounded, save, shape, slab, tube, turned

WOOD = ("wood_honey", "wood_honey_dark", "wood_honey")
## The eaves over the counter and the ridge, as high as the sign on the roof leaves free.
EAVE = (3.42, -2.62)
RIDGE = (4.1, 0.1)
BACK = (3.42, 2.2)
TILE_ROWS = 6


def office():
    rng = fresh(60)
    walls = [box((11.0, 3.3, 3.4), (0, 1.65, 0), "cream", bevel=0.06, rounds=2)]
    for side in (-1, 1):
        # The end wall goes up to the ridge.
        walls.append(shape([(side * 5.5, 3.28, -1.7), (side * 5.5, 3.28, 1.7), (side * 5.5, 3.98, 0.1),
                            (side * 5.2, 3.28, -1.7), (side * 5.2, 3.28, 1.7), (side * 5.2, 3.98, 0.1)],
                           [[0, 1, 2], [5, 4, 3], [0, 2, 5, 3], [1, 4, 5, 2]][::1], "cream"))
    save("hub_office_walls", {"Walls": walls}, 400)

    parts, plinth, counter = [], [], []
    _plinth(rng, plinth)
    for x in (-5.44, 5.44):
        for z in (-1.66, 1.66):
            parts.append(box((0.24, 3.3, 0.24), (x, 1.65, z), "wood_honey_dark", bevel=0.035))
    for z in (-1.72, 1.72):
        parts.append(box((11.1, 0.2, 0.12), (0, 3.16, z), "wood_honey_dark", bevel=0.03))
    for x in (-5.52, 5.52):
        parts.append(box((0.12, 0.2, 3.4), (x, 3.16, 0), "wood_honey_dark", bevel=0.03))
        parts.append(box((0.1, 0.16, 3.4), (x, 1.7, 0), "wood_honey_dark", bevel=0.03))
        for side in (-1, 1):
            parts.append(box((0.1, 1.85, 0.16), (x, 2.42, side * 0.8), "wood_honey_dark", bevel=0.03, turn=(side * 48, 0, 0)))
    for x in (-2.75, 0, 2.75):
        parts.append(box((0.18, 3.1, 0.1), (x, 1.65, 1.73), "wood_honey_dark", bevel=0.03))
    _porch(rng, parts)
    _counter(rng, counter)
    # What holds the sign over the eaves.
    for x in (-2.6, 2.6):
        parts.append(box((0.14, 1.5, 0.14), (x, 4.2, -2.2), "wood_honey_dark", bevel=0.03))
        parts.append(box((0.1, 0.1, 1.15), (x, 4.2, -1.72), "wood_honey_dark", bevel=0.02, turn=(28, 0, 0)))
    save("hub_office", {"Frame": parts, "Plinth": plinth, "Counter": counter}, 9000)

    save("hub_office_roof", {"Roof": _roof(rng)}, 9000)


def _plinth(rng, parts):
    """Stones of the same hill, two courses, each a little different."""
    for z, turn in ((-1.78, 0), (1.78, 180)):
        for course in range(2):
            x = -5.66
            while x < 5.5:
                wide = min(rng.uniform(0.6, 1.05), 5.66 - x)
                if 5.66 - x - wide < 0.35:
                    wide = 5.66 - x
                parts.append(box((wide - 0.03, 0.25, 0.22 + rng.uniform(0, 0.05)), (x + wide / 2, 0.11 + course * 0.25, z),
                                 rng.choice(("terracotta_dark", "wood_honey_dark", "terracotta_dark", "cream_dark")),
                                 bevel=0.05))
                x += wide
    for x in (-5.6, 5.6):
        for course in range(2):
            for k in range(4):
                parts.append(box((0.22 + rng.uniform(0, 0.05), 0.25, 0.84), (x, 0.11 + course * 0.25, -1.29 + k * 0.86),
                                 rng.choice(("terracotta_dark", "wood_honey_dark", "cream_dark")), bevel=0.05))


def _porch(rng, parts):
    parts.append(box((12.1, 0.22, 0.24), (0, 3.25, -2.45), "wood_honey_dark", bevel=0.045, rounds=2))
    for side in (-1, 1):
        x = side * 5.8
        parts.append(turned(((0.13, 0.2), (0.11, 0.4), (0.1, 1.6), (0.115, 2.9), (0.15, 3.05), (0.15, 3.15)), (x, 0, -2.45),
                            "wood_honey_dark", sides=10))
        parts.append(box((0.38, 0.24, 0.38), (x, 0.11, -2.45), "cream_dark", bevel=0.05, rounds=2))
        parts.append(tube([(x - side * (0.05 + 0.75 * (1 - math.cos(a))), 2.35 + 0.78 * math.sin(a), -2.45)
                           for a in (math.pi / 2 * i / 6 for i in range(7))], 0.055, "wood_honey_dark", sides=6))
        parts.append(box((0.16, 0.2, 0.85), (x, 3.25, -2.02), "wood_honey_dark", bevel=0.03))
    # The ends of the rafters, under the tiles.
    for i in range(13):
        parts.append(box((0.13, 0.14, 1.0), (-5.7 + i * 0.95, 3.45, -2.28), "wood_honey_dark", bevel=0.025, turn=(-14, 0, 0)))


def _counter(rng, parts):
    """Round at the edges, with a skirt of indigo panels framed in gold, as the Guild does."""
    x = -4.8
    while x < 4.79:
        wide = min(rng.uniform(1.5, 2.2), 4.8 - x)
        if 4.8 - x - wide < 0.9:
            wide = 4.8 - x
        for z in (-2.12, -1.78):
            parts.append(box((wide - 0.015, 0.13, 0.33), (x + wide / 2, 1.035, z), rng.choice(WOOD), bevel=0.035, rounds=2))
        x += wide
    parts.append(box((9.4, 0.9, 0.34), (0, 0.49, -1.77), "indigo_dark", bevel=0.03))
    parts.append(box((9.5, 0.14, 0.46), (0, 0.07, -1.8), "gold_sky_dark", bevel=0.03))
    parts.append(box((9.5, 0.07, 0.44), (0, 0.94, -1.8), "gold_sky_dark", bevel=0.025))
    for i in range(7):
        x = -3.96 + i * 1.32
        parts.append(slab(rounded(1.14, 0.66, 0.1, 2), 0.07, (x, 0.53, -1.965), "indigo", bevel=0.02))
        if i % 2 == 0:
            _star(parts, x, 0.53, -2.015, 0.17)
        else:
            parts.append(slab(rounded(0.72, 0.07, 0.03, 2), 0.03, (x, 0.53, -2.005), "gold_sky_dark", bevel=0.008))


def _star(parts, x, y, z, radius):
    points = []
    for k in range(10):
        reach = radius if k % 2 == 0 else radius * 0.45
        angle = math.pi / 2 + math.tau * k / 10
        points.append((reach * math.cos(angle), reach * math.sin(angle)))
    parts.append(slab(points, 0.035, (x, y, z), "gold_sky", bevel=0.01))


def _roof(rng):
    """Courses of round tiles, each course over the one below, and a ridge of bigger ones."""
    parts = []
    for (low_y, low_z), deep in ((EAVE, RIDGE[1] - EAVE[1]), (BACK, RIDGE[1] - BACK[1])):
        rise = RIDGE[0] - low_y
        slope = math.degrees(math.atan2(rise, abs(deep)))
        parts.append(box((12.1, 0.07, math.hypot(rise, deep) - 0.05), (0, low_y + rise / 2 - 0.05, low_z + deep / 2),
                         "terracotta_dark", bevel=0.02, turn=(-slope if deep > 0 else slope, 0, 0)))
        rows = TILE_ROWS if deep > 0 else 2
        long = math.hypot(rise, deep) / rows
        for row in range(rows):
            parts.append(_course(rng, low_y + rise * row / rows, low_z + deep * row / rows, long * 1.16,
                                 slope, 1 if deep > 0 else -1))
    for i in range(12):
        parts.append(_tile(1.06, 0.17, (-5.56 + i * 1.011, RIDGE[0] - 0.02, RIDGE[1]), rng.choice(
            ("terracotta", "terracotta_light", "terracotta")), (0, 90, 0), 6))
    return parts


def _course(rng, y, z, long, slope, way):
    """One row of tiles along x as one wavy strip with a thick front edge."""
    count, steps = 27, 4
    wide = 12.2 / count
    lift, points, faces = 0.075, [], []
    for i in range(count * steps + 1):
        x = -6.1 + wide * i / steps
        wave = abs(math.sin(math.pi * i / steps)) * 0.075
        points += [(x, wave - 0.05, 0), (x, wave + 0.012, 0), (x, wave + 0.012, -long), (x, wave - 0.05, -long)]
    for i in range(count * steps):
        a, b = i * 4, i * 4 + 4
        faces += [[a, b, b + 1, a + 1], [a + 1, b + 1, b + 2, a + 2]]
    made = shape(points, faces, rng.choice(("terracotta", "terracotta", "terracotta_light")),
                 at=(0, y + lift * 0.35, z), turn=(slope, 180 if way > 0 else 0, 0))
    return made


def _tile(long, radius, at, tone, turn, steps):
    """Half a pipe along z."""
    points, faces = [], []
    for z, grow in ((-long / 2, 1.0), (long / 2, 1.14)):
        for k in range(steps + 1):
            angle = math.pi * k / steps
            points.append((radius * grow * math.cos(angle), radius * grow * math.sin(angle) * 0.8, z))
    for k in range(steps):
        faces.append([k, k + 1, steps + 2 + k, steps + 1 + k])
    faces += [list(range(steps + 1)), list(range(2 * steps + 1, steps, -1))]
    return shape(points, faces, tone, at=at, turn=turn)


def workshop():
    """Four posts with their bark off, a patched canvas and a floor of old planks."""
    rng = fresh(61)
    parts, floor = [], []
    for x in (-3.0, 3.0):
        for z, high in ((-2.4, 2.72), (2.4, 2.5)):
            parts.append(turned(((0.15, 0), (0.125, 0.12), (0.11, 0.9), (0.118, 1.7), (0.105, high), (0.08, high + 0.06)),
                                (x, 0, z), "wood_honey_dark", sides=9))
            parts.append(tube([(x + 0.128 * math.cos(a), high - 0.2 + 0.02 * a / math.tau, z + 0.128 * math.sin(a)) for a in
                               (math.tau * i / 9 for i in range(28))], 0.022, "cream_dark", sides=4))
            inward = -1 if x > 0 else 1
            parts.append(tube([(x + inward * 0.06, high - 0.75, z), (x + inward * 0.72, high - 0.08, z)], 0.05,
                              "wood_honey", sides=6))
    for z, y in ((-2.4, 2.72), (2.4, 2.5)):
        parts.append(tube([(-3.35, y, z), (0, y + 0.03, z), (3.35, y, z)], 0.085, "wood_honey_dark", sides=8))
    for x in (-3.0, 0.0, 3.0):
        parts.append(tube([(x, 2.84, -2.75), (x, 2.58, 2.75)], 0.06, "wood_honey_dark", sides=7))
    for x in (-1.9, 1.9):
        parts.append(box((0.12, 1.25, 0.12), (x, 3.3, -2.72), "wood_honey_dark", bevel=0.025))
    # Tools where a broom maker keeps them, along the beam at the back.
    for i, x in enumerate((-2.3, -1.9, -1.5, 1.6, 2.0, 2.4)):
        parts.append(rod(0.022, 0.5, (x, 2.12, 2.34), "wood_honey", sides=6, bevel=0))
        if i % 3 == 0:
            parts.append(box((0.26, 0.1, 0.09), (x, 1.86, 2.34), "tile_cold_dark", bevel=0.02, mat="metal"))
        elif i % 3 == 1:
            parts.append(turned(((0.02, 0.16), (0.1, 0.0), (0.12, -0.14)), (x, 1.76, 2.34), "gold_sky", sides=8))
        else:
            parts.append(box((0.07, 0.3, 0.03), (x, 1.74, 2.34), "tile_cold_light", bevel=0.01, mat="metal"))
    save("hub_workshop", {"Frame": parts, "Canvas": _canvas(rng)}, 5000)

    for row in range(11):
        z = -2.2 + 0.4 * (row + 0.5)
        cut = rng.uniform(-1.4, 1.4)
        for left, right in ((-2.85 + rng.uniform(-0.1, 0.1), cut), (cut, 2.85 + rng.uniform(-0.1, 0.1))):
            floor.append(box((right - left - 0.03, 0.07, 0.37), ((left + right) / 2, 0.022 + rng.uniform(-0.006, 0.006), z),
                             rng.choice(("wood_honey", "wood_honey_light", "wood_honey_dark")), bevel=0.02,
                             turn=(0, rng.uniform(-0.5, 0.5), 0)))
    save("hub_workshop_floor", {"Floor": floor}, 2000)


def _canvas(rng):
    """Striped like the awnings of the market. It sags between the beams and its hem hangs in scallops."""
    stripes, along, around = 12, 8, []
    half_x, low, high = 3.55, -2.95, 2.95

    def high_at(x, z):
        over = (z - low) / (high - low)
        beam = abs(math.sin(math.pi * (x / 3.0)))
        return 2.95 - 0.26 * over - 0.11 * beam * math.sin(math.pi * over)

    parts = []
    wide = 2 * half_x / stripes
    for i in range(stripes):
        points, faces = [], []
        xs = [-half_x + wide * (i + k / 2) for k in range(3)]
        rows = []
        for j, z in enumerate([low - 0.01] + [low + (high - low) * j / along for j in range(along + 1)] + [high + 0.01]):
            row = []
            for k, x in enumerate(xs):
                hem = j in (0, along + 2)
                y = high_at(x, max(low, min(high, z))) - (0.24 + (0.1 if k == 1 else 0.0) if hem else 0.0)
                row.append((x, y, z))
            rows.append(row)
        for thick in (0.0, -0.03):
            for row in rows:
                points += [(x, y + thick, z) for x, y, z in row]
        count = len(rows)
        for j in range(count - 1):
            for k in range(2):
                a, b = j * 3 + k, (j + 1) * 3 + k
                faces.append([a, b, b + 1, a + 1])
                faces.append([count * 3 + v for v in (a + 1, b + 1, b, a)])
        parts.append(shape(points, faces, "terracotta" if i % 2 == 0 else "cream"))
    for side in (-1, 1):
        for j in range(8):
            z0, z1 = low + (high - low) * j / 8, low + (high - low) * (j + 1) / 8
            x = side * (half_x + 0.005)
            a, b = high_at(half_x, z0), high_at(half_x, z1)
            outline = [(x, a, z0), (x, b, z1), (x, b - 0.24, z1), (x, (a + b) / 2 - 0.34, (z0 + z1) / 2), (x, a - 0.24, z0)]
            back = [(px - side * 0.03, y, z) for px, y, z in outline]
            parts.append(shape(outline + back, [[0, 1, 2, 3, 4][::side], [9, 8, 7, 6, 5][::side]],
                               "terracotta" if j % 2 == 0 else "cream"))
    parts.append(box((0.62, 0.02, 0.5), (1.45, 2.79, 0.7), "player_blue", bevel=0.005, turn=(3, 12, -2)))
    return parts


def notice_board():
    """Cork between two posts with a little roof of its own. The papers are scenes."""
    rng = fresh(62)
    parts = []
    for x in (-1.9, 1.9):
        parts.append(turned(((0.14, 0), (0.115, 0.1), (0.095, 0.5), (0.095, 2.6), (0.12, 2.64), (0.12, 2.74)), (x, 0, 0),
                            "wood_honey_dark", sides=9))
        inward = -1 if x > 0 else 1
        parts.append(tube([(x + inward * 0.05, 0.4, 0), (x + inward * 0.55, 0.78, 0)], 0.045, "wood_honey", sides=6))
    parts.append(box((3.62, 1.68, 0.07), (0, 1.7, 0.01), "wood_honey_light", bevel=0.015))
    for y in (0.82, 2.58):
        parts.append(box((3.9, 0.13, 0.15), (0, y, 0), "wood_honey_dark", bevel=0.035, rounds=2))
    for x in (-1.78, 1.78):
        parts.append(box((0.12, 1.7, 0.14), (x, 1.7, 0), "wood_honey_dark", bevel=0.03))
    # Shingles on both sides of a low ridge, over the boards they are nailed to.
    for side in (-1, 1):
        parts.append(box((4.36, 0.035, 0.5), (0, 2.85, side * 0.24), "wood_honey_dark", bevel=0.01, turn=(side * 24, 0, 0)))
        for row in range(2):
            x = -2.25
            while x < 2.2:
                wide = min(rng.uniform(0.3, 0.44), 2.25 - x)
                parts.append(box((wide - 0.015, 0.045, 0.34), (x + wide / 2, 2.83 + row * 0.1, side * (0.37 - row * 0.22)),
                                 rng.choice(("terracotta", "terracotta_light", "terracotta", "terracotta_dark")), bevel=0.014,
                                 turn=(side * 24 + rng.uniform(-1.5, 1.5), 0, 0)))
                x += wide
    parts.append(tube([(-2.3, 3.0, 0), (2.3, 3.0, 0)], 0.055, "wood_honey_dark", sides=7))
    for x in (-2.3, 2.3):
        parts.append(ball(0.085, (x, 3.0, 0), "gold_sky_dark", sides=8, rings=6))
    save("hub_notice_board", {"Board": parts}, 3300)


def build():
    office()
    workshop()
    notice_board()
