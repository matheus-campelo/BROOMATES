"""hub_ground.glb: the lawn of the home island around the training yard, and the rock it floats on.

The lawn is flat where the colliders of hub_island.tscn are, and their outline is its own."""

import math

from kit import face_out, fresh, save, shape, smooth_to

TOP = -0.02
YARD = 20.0
CORNER = 14.0
## Of the whole island: west, east, north and south.
WEST, EAST, NORTH, SOUTH = -34.0, 34.0, -34.0, 48.0
STEP_M = 0.62
## The ring of the lawn from which its fringe goes back under it.
TURNS_IN = 5


def outline(inset, step=STEP_M):
    """Around the island, clockwise from above, inset metres inside its edge."""
    corner = max(CORNER - inset, 3.0)
    west, east, north, south = WEST + inset, EAST - inset, NORTH + inset, SOUTH - inset
    points = []
    for cx, cz, start in ((east - corner, north + corner, -90), (east - corner, south - corner, 0),
                          (west + corner, south - corner, 90), (west + corner, north + corner, 180)):
        for i in range(19):
            angle = math.radians(start + 5 * i)
            points.append((cx + corner * math.cos(angle), cz + corner * math.sin(angle)))
    lengths = [math.dist(points[i], points[(i + 1) % len(points)]) for i in range(len(points))]
    around = sum(lengths)
    count = round((2 * (EAST - WEST + SOUTH - NORTH) - 1.7 * CORNER) / step)
    even, i, gone = [], 0, 0.0
    for k in range(count):
        want = around * k / count
        while gone + lengths[i] < want:
            gone += lengths[i]
            i += 1
        t = (want - gone) / lengths[i]
        a, b = points[i], points[(i + 1) % len(points)]
        even.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return even


def loft(rings):
    """Skin between rings of the same number of points."""
    count = len(rings[0])
    faces = []
    for r in range(len(rings) - 1):
        for k in range(count):
            n = (k + 1) % count
            faces.append([r * count + k, r * count + n, (r + 1) * count + n, (r + 1) * count + k])
    return [p for ring in rings for p in ring], faces


def waves(k, count, seeds):
    return sum(math.sin(math.tau * k / count * turns + phase) for turns, phase in seeds) / len(seeds)


def lawn(rng):
    edge = outline(0.0)
    count = len(edge)
    folds = [(rng.randrange(17, 47), rng.uniform(0, 6.3)) for _ in range(4)]
    # Tongues of turf, each as wide as four to eight points and with a length of its own.
    drips, k = [], 0
    while k < count:
        wide = min(rng.randrange(4, 9), count - k)
        long = rng.uniform(0.55, 1.5)
        drips += [0.75 + long * math.sin(math.pi * (i + 0.5) / wide) for i in range(wide)]
        k += wide
    swell = [0.12 * waves(k, count, folds) + 0.05 * (drips[k] - 1.3) for k in range(count)]
    rings = []
    # Out past the edge, and how far down the fringe of turf: it bulges over the rock and tucks in.
    for out, down, hangs in ((-0.75, 0.0, 0), (-0.28, 0.02, 0), (0.0, 0.1, 0), (0.2, 0.3, 0),
                             (0.3, 0.5, 0.5), (0.22, 0.7, 1), (0.0, 0.74, 1), (-0.9, 0.5, 0.5)):
        points = []
        for k in range(count):
            a, b = edge[k - 1], edge[(k + 1) % count]
            length = math.dist(a, b)
            away = ((b[1] - a[1]) / length, -(b[0] - a[0]) / length)
            push = out + (swell[k] if out > 0 else 0.0)
            points.append((edge[k][0] + away[0] * push, TOP - down * (1 if hangs == 0 else drips[k] ** hangs),
                           edge[k][1] + away[1] * push))
        rings.append(points)
    # No mesh of the game has over 5000 triangles: the fringe is cut where it turns in, unseen.
    vertices, faces = loft(rings[TURNS_IN:])
    hem = shape(vertices, faces, "mint")
    vertices, faces = loft(rings[:TURNS_IN + 1])
    yard = len(vertices)
    half = [(-YARD, -YARD), (YARD, -YARD), (YARD, YARD), (-YARD, YARD)]
    vertices += [(x, y, z) for y in (TOP, TOP - 1.4) for x, z in half]
    faces += [[yard + i, yard + (i + 1) % 4, yard + 4 + (i + 1) % 4, yard + 4 + i] for i in range(4)]
    # The flat top: from each side of the yard, a fan to the points of the edge in front of it.
    sides = [[], [], [], []]
    for k in range(count):
        x, _, z = rings[0][k]
        sides[max(range(4), key=lambda s: (-z, x, z - 14, -x)[s])].append(k)
    owner = {k: s for s, group in enumerate(sides) for k in group}
    for k in range(count):
        n = (k + 1) % count
        here, there = owner[k], owner[n]
        near = min((here, (here + 1) % 4), key=lambda c: math.dist(half[c], (rings[0][k][0], rings[0][k][2])))
        last = min((there, (there + 1) % 4), key=lambda c: math.dist(half[c], (rings[0][n][0], rings[0][n][2])))
        faces.append([k, n, yard + near])
        if near != last:
            faces.append([n, yard + last, yard + near])
    made = shape(vertices, faces, "mint")
    for part in (made, hem):
        face_out(part)
        smooth_to(part, 75)
    return made, hem


def strata(rng, levels, count, rough, tone):
    """Levels of (inset, y): each is a broken ring, and the next one starts from it."""
    phases = [(rng.randrange(3, 29), rng.uniform(0, 6.3)) for _ in range(6)]
    # Columns of rock keep their place from one level to the next, so the cliff reads as blocks.
    blocks, k = [], 0
    while k < count:
        wide = min(rng.randrange(2, 7), count - k)
        blocks += [rng.uniform(-1, 1)] * wide
        k += wide
    rings = []
    for depth, (inset, y) in enumerate(levels):
        ring = outline(inset, STEP_M)
        ring = [ring[int(i * len(ring) / count)] for i in range(count)]
        points = []
        for i, (x, z) in enumerate(ring):
            cx, cz = 0.0, 7.0
            push = rough[depth] * (0.62 * blocks[i] + 0.38 * waves(i, count, phases) + 0.12 * rng.uniform(-1, 1))
            reach = math.hypot(x - cx, z - cz)
            points.append((x + (x - cx) / reach * push, y + 0.22 * rough[depth] * blocks[(i + 7 * depth) % count],
                           z + (z - cz) / reach * push))
        rings.append(points)
    vertices, faces = loft(rings)
    faces.append([(len(rings) - 1) * count + k for k in range(count)])
    made = shape(vertices, faces, tone)
    face_out(made)
    smooth_to(made, 32)
    return made


def spike(rng, at, radius, height, tone, sides=11):
    rings = []
    for share, wide in ((0, 1.25), (0.16, 1.0), (0.2, 0.8), (0.48, 0.62), (0.52, 0.46), (0.8, 0.26), (1, 0.05)):
        rings.append([(at[0] + math.cos(math.tau * k / sides) * radius * wide * rng.uniform(0.84, 1.14),
                       at[1] - height * share, at[2] + math.sin(math.tau * k / sides) * radius * wide
                       * rng.uniform(0.84, 1.14)) for k in range(sides)])
    vertices, faces = loft(rings)
    faces.append([(len(rings) - 1) * sides + k for k in range(sides)])
    made = shape(vertices, faces, tone)
    face_out(made)
    smooth_to(made, 32)
    return made


def build():
    rng = fresh(79)
    grass, hem = lawn(rng)
    cliff = [strata(rng, ((0.9, -0.4), (0.7, -1.5), (0.6, -2.9), (1.3, -3.7), (2.6, -4.0)), 150,
                    (0.3, 0.75, 1.0, 1.0, 0.5), "terracotta_dark")]
    deep = [strata(rng, ((2.2, -3.4), (2.4, -5.6), (3.2, -7.0), (5.6, -7.6), (6.2, -10.2), (7.8, -11.4),
                         (11.4, -12.0), (12.2, -14.8), (14.0, -16.2), (18.4, -17.0)), 110,
                   (0.4, 1.3, 1.7, 1.3, 1.9, 2.1, 1.7, 2.1, 2.0, 1.0), "terracotta_dark")]
    for x, z, y, radius, height in ((0, 7, -15.4, 9.5, 17), (-9, -2, -13.6, 5.6, 10), (8, 17, -14.0, 6.2, 12),
                                    (10, -4, -12.6, 4.6, 7.5), (-11, 18, -12.8, 5.0, 8.5)):
        cliff.append(spike(rng, (x, y, z), radius, height, "terracotta_dark"))
    save("hub_ground", {"Lawn": [grass], "Hem": [hem], "Cliff": cliff, "Deep": deep}, 20000)
