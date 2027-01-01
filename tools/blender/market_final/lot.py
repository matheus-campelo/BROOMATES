"""The ground of module_01_parking_lot.tscn, what is painted on it and what fell off it, its totem and
the little things that stand there. Its points are the ones of the module: the crossing comes from +z.

  blender --background --factory-startup --python tools/blender/market_final/lot.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

from stock import block, drum, sheet  # noqa: E402
from kit import ball, box, face_out, fresh, save, shape, smooth_to, tube, turned  # noqa: E402

## Paint goes over the cracks, and both over the asphalt.
PAINT_Y, CRACK_Y = 0.02, 0.008
## The slabs that broke off the edge are solid: middle, size and the turned axes of each box of the scene.
SLABS = (
    ((-9.83859, -0.51317, 14.70482), (3.1396, 0.6, 2.5117), (0.85764, 0.13791, 0.49541), (-0.48179, -0.12134, 0.86785)),
    ((-10.46169, -0.67957, 14.45313), (2.6270, 0.6, 2.1016), (0.99566, 0.09161, 0.01623), (-0.00609, -0.10985, 0.99393)),
    ((-14.77564, -0.46, 14.26677), (1.9747, 0.6, 1.5797), (0.99405, -0.03264, 0.10393), (-0.10882, -0.25586, 0.96057)),
    ((-13.90569, -0.9458, 14.06309), (2.0134, 0.6, 1.6107), (0.98922, 0.0444, -0.13955), (0.14467, -0.14826, 0.97831)),
    ((-5.81621, -0.69879, 14.64972), (2.7061, 0.6, 2.1649), (0.86881, -0.09794, -0.48537), (0.46233, -0.19044, 0.86601)),
    ((-15.68255, -0.69433, 14.19385), (3.1137, 0.6, 2.4910), (0.8597, 0.06273, -0.50694), (0.50894, -0.18991, 0.83959)),
    ((13.71455, -0.62835, 14.87808), (2.0571, 0.6, 1.6457), (0.90753, -0.10918, 0.40555), (-0.41998, -0.22787, 0.87846)),
    ((6.84653, -0.925, 14.84349), (2.7234, 0.6, 2.1787), (0.99517, -0.09694, -0.01523), (0.0044, -0.11098, 0.99381)),
    ((1.03393, -0.48571, 14.90322), (2.4157, 0.6, 1.9325), (0.99675, -0.0763, -0.02583), (0.00885, -0.215, 0.97657)),
    ((-9.22009, -0.62162, 14.26684), (1.6191, 0.6, 1.2953), (0.99, 0.0922, 0.1068), (-0.09241, -0.14821, 0.98463)),
    ((14.09284, -0.64813, 14.16618), (1.8804, 0.6, 1.5043), (0.97234, -0.08007, -0.21941), (0.19064, -0.27057, 0.94364)),
    ((9.59309, -0.45661, 14.7643), (2.0801, 0.6, 1.6641), (0.98159, -0.01788, 0.19017), (-0.19099, -0.10525, 0.97593)),
)


def flat(outline, y, tone):
    """Painted on the ground: (x, z), clockwise from above."""
    return sheet([(x, y, z) for x, z in outline], tone)


def chunk(rng, at, axes, size, tone, rough=0.16):
    """A broken slab: a box whose corners went their own way."""
    points = []
    for y in (-0.5, 0.5):
        for x, z in ((-0.5, -0.5), (0.0, -0.5), (0.5, -0.5), (0.5, 0.5), (0.0, 0.5), (-0.5, 0.5)):
            out = [x * (1 - rng.uniform(0, rough)), y, z * (1 - rng.uniform(0, rough) * (2.0 if x == 0.0 else 1.0))]
            points.append(tuple(at[i] + sum(out[k] * size[k] * axes[k][i] for k in range(3)) for i in range(3)))
    faces = [[0, 1, 2, 3, 4, 5], [6, 11, 10, 9, 8, 7]] + [[k, 6 + k, 6 + (k + 1) % 6, (k + 1) % 6] for k in range(6)]
    made = shape(points, faces, tone)
    face_out(made)
    smooth_to(made, 30)
    return made


def turned_axes(rng, tilt):
    """Across, up and along, after a turn of its own."""
    yaw, pitch, roll = rng.uniform(0, math.tau), rng.uniform(-tilt, tilt), rng.uniform(-tilt, tilt)
    cy, sy, cp, sp, cr, sr = (f(a) for a in (yaw, pitch, roll) for f in (math.cos, math.sin))
    return ((cy * cr + sy * sp * sr, cp * sr, -sy * cr + cy * sp * sr), (-cy * sr + sy * sp * cr, cp * cr, sy * sr + cy * sp * cr),
            (sy * cp, -sp, cy * cp))


def ground():
    rng = fresh(230)
    asphalt = [block((40, 1.4, 40), (0, -0.7, -6), "tile_cold_dark")]
    for at, size, across, along in SLABS:
        up = tuple(along[(i + 1) % 3] * across[(i + 2) % 3] - along[(i + 2) % 3] * across[(i + 1) % 3] for i in range(3))
        asphalt.append(chunk(rng, at, (across, up, along), size, "tile_cold_dark"))
    for _ in range(22):
        # What crumbled off the edge, in heaps.
        x = rng.choice((6.0, -1.5, -8.0, 11.0, -13.0)) + rng.gauss(0, 0.9)
        size = rng.uniform(0.16, 0.42)
        asphalt.append(chunk(rng, (x, size * 0.12, 13.1 + rng.uniform(-0.5, 0.6)), turned_axes(rng, 0.5), (size, size * 0.5, size * 0.75),
                             "tile_cold_dark", 0.3))
    grass = [block((42, 1.4, 9), (0, -0.71, -29), "mint")]
    for side in (-1, 1):
        # A strip with a round end, and its turf a little over the edge.
        end = [(side * 22.4 + 2.5 * math.cos(math.pi * k / 10), 8 + 2.5 * math.sin(math.pi * k / 10)) for k in range(11)]
        outline = [(side * 22.4 + 2.5, -22)] + end + [(side * 22.4 - 2.5, -22)]
        rings = [[(x, 0.03, z) for x, z in outline], [(x + (x - side * 22.4) * 0.05, -0.1, z + (0.12 if z > 8 else 0)) for x, z in outline],
                 [(x + (x - side * 22.4) * 0.05, -0.34 - 0.24 * rng.random(), z + (0.12 if z > 8 else 0)) for x, z in outline],
                 [(x, -1.47, z) for x, z in outline]]
        count = len(outline)
        faces = [list(range(count))] + [[r * count + k, r * count + (k + 1) % count, (r + 1) * count + (k + 1) % count, (r + 1) * count + k]
                                        for r in range(3) for k in range(count)]
        turf = shape([p for ring in rings for p in ring], faces, "mint")
        face_out(turf)
        smooth_to(turf, 40)
        grass.append(turf)
    save("market_lot_ground", {"Asphalt": asphalt, "Grass": grass}, 1300)


def cliff():
    """Under the lot: a broken cone with ledges, and the slabs that the rift keeps in the air."""
    rng = fresh(231)
    count, rings = 22, []
    push = [rng.uniform(-1, 1) for _ in range(count)]
    for radius, y, rough in ((21.6, -4.2, 0.4), (21.0, -6.2, 1.1), (17.6, -8.4, 1.3), (16.6, -11.0, 1.4), (11.8, -14.0, 1.3), (10.6, -17.5, 1.1),
                             (5.4, -22.0, 0.8), (3.2, -26.0, 0.5), (0.6, -30.0, 0.1)):
        rings.append([((radius + rough * push[(k + int(y)) % count]) * math.cos(math.tau * k / count), y + 0.5 * rough * push[(k * 5) % count],
                       -9.5 + (radius + rough * push[(k + int(y)) % count]) * 0.97 * math.sin(math.tau * k / count)) for k in range(count)])
    faces = [[r * count + k, r * count + (k + 1) % count, (r + 1) * count + (k + 1) % count, (r + 1) * count + k]
             for r in range(len(rings) - 1) for k in range(count)]
    faces.append([(len(rings) - 1) * count + k for k in range(count)])
    rock = shape([p for ring in rings for p in ring], faces, "terracotta")
    face_out(rock)
    smooth_to(rock, 30)
    adrift = []
    for i in range(14):
        angle = -0.55 + (i + rng.uniform(-0.3, 0.3)) * (math.pi + 1.1) / 13
        size, far = rng.uniform(0.8, 2.6), rng.uniform(26, 31)
        adrift.append(chunk(rng, (math.cos(angle) * far, rng.uniform(-8, -2.6), -7 + math.sin(angle) * far), turned_axes(rng, 0.6),
                            (size, size * 0.34, size * 0.72), "terracotta", 0.35))
    save("market_lot_rock", {"Cliff": [rock], "Rim": [block((39, 3, 39), (0, -2.9, -6), "terracotta_dark")]}, 500)
    save("market_lot_adrift", {"Adrift": adrift}, 300)


def strip(x0, z0, x1, z1, wide, tone="cream"):
    """A line from one point to another."""
    length = math.hypot(x1 - x0, z1 - z0)
    ax, az = (x1 - x0) / length * wide / 2, (z1 - z0) / length * wide / 2
    return flat([(x0 + az, z0 - ax), (x1 + az, z1 - ax), (x1 - az, z1 + ax), (x0 - az, z0 + ax)], PAINT_Y, tone)


def worn(rng, x0, z0, x1, z1, wide, gaps):
    """The same line where the wheels took pieces of it."""
    cuts = sorted(rng.uniform(0.12, 0.88) for _ in range(gaps))
    parts, t = [], 0.0
    for cut in cuts + [1.04]:
        end = cut - 0.04
        if end - t > 0.05:
            parts.append(strip(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t, x0 + (x1 - x0) * end, z0 + (z1 - z0) * end, wide))
        t = cut + 0.03
    return parts


def crack(rng, path):
    """Thinner and thinner, and never straight: each length of the path breaks in three."""
    points = [path[0]]
    for a, b in zip(path, path[1:]):
        for t in (1 / 3, 2 / 3):
            points.append((a[0] + (b[0] - a[0]) * t + rng.uniform(-0.17, 0.17), a[1] + (b[1] - a[1]) * t + rng.uniform(-0.17, 0.17)))
        points.append(b)
    sides = []
    for i, (x, z) in enumerate(points):
        before, after = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
        length, wide = math.dist(before, after), 0.055 * (1 - i / (len(points) - 1)) * rng.uniform(0.7, 1.3) + 0.006
        sides.append(((after[1] - before[1]) / length * wide, -(after[0] - before[0]) / length * wide))
    return [flat([(a[0] + m[0], a[1] + m[1]), (b[0] + n[0], b[1] + n[1]), (b[0] - n[0], b[1] - n[1]), (a[0] - m[0], a[1] - m[1])], CRACK_Y, "indigo_dark")
            for a, b, m, n in zip(points, points[1:], sides, sides[1:])]


def paint():
    rng = fresh(232)
    parts = []
    for side in (-1, 1):
        for z in range(-14, 7, 4):
            parts += worn(rng, side * 12.0, z, side * 17.2, z, 0.2, rng.choice((1, 2)))
        parts += worn(rng, side * 17.2, -14.1, side * 17.2, 6.1, 0.2, 4)
    for i in range(7):
        x = -4.8 + i * 1.6
        for z0, z1 in ((-18.7, -17.0 + rng.uniform(-0.5, 0.3)), (-16.8 + rng.uniform(0.0, 0.35), -15.3)):
            lean = rng.uniform(-0.05, 0.05)
            parts.append(flat([(x - 0.45, z0), (x + 0.45, z0), (x + 0.45 + lean, z1), (x - 0.45 + lean, z1)], PAINT_Y, "cream"))
    # Where the carts go back to, and the way round the shop.
    parts += [strip(-10.9, -21.6, -10.9, -19.4, 0.14, "yellow_market"), strip(-7.4, -21.6, -7.4, -19.4, 0.14, "yellow_market"),
              strip(-10.9, -19.4, -7.4, -19.4, 0.14, "yellow_market")]
    parts += [strip(11.6, -16.4, 16.2, -16.4, 0.5, "yellow_market"),
              flat([(16.2, -17.4), (18.4, -16.4), (16.2, -15.4)], PAINT_Y, "yellow_market")]
    # A curb by each strip of grass.
    for side in (-1, 1):
        for i in range(7):
            z = -20.5 + i * 4.3
            if side == 1 and -17.5 < z < -10.5:
                continue
            parts.append(block((0.22, 0.1, 3.9), (side * 19.85, 0.02, z), "cream" if i % 2 == 0 else "yellow_market"))
    cracks = []
    for path in (((-6.0, 13.0), (-6.5, 10.8), (-6.7, 9.4), (-5.4, 8.1)), ((-6.6, 10.4), (-8.3, 9.9), (-9.0, 8.6)),
                 ((7.6, 13.2), (7.2, 11.4), (5.9, 10.3), (6.3, 8.7)), ((7.0, 11.2), (8.6, 10.5), (9.0, 9.4)),
                 ((-10.4, -5.2), (-8.9, -6.4), (-7.6, -6.1), (-6.1, -7.5), (-3.9, -7.1)), ((-7.6, -6.2), (-7.2, -4.6), (-5.9, -3.9)),
                 ((9.6, -3.2), (11.0, -3.9), (12.6, -3.5)), ((1.8, -10.2), (3.1, -11.5), (2.8, -13.0), (4.2, -14.2)),
                 ((3.0, -11.6), (4.6, -11.2), (5.4, -12.0)), ((-14.6, -17.0), (-13.1, -18.3), (-11.4, -18.1))):
        cracks += crack(rng, path)
    save("market_lot_paint", {"Paint": parts + cracks}, 600)


def totem():
    """Only what holds the boards: they are signs, whose words the scene writes."""
    fresh(233)
    parts = [turned(((0.62, -0.05), (0.62, 0.16), (0.36, 0.3), (0.34, 0.62)), (0, 0, 0), "tile_cold_dark", sides=12),
             turned(((0.27, 0.6), (0.25, 5.4)), (0, 0, 0), "mint_dark", sides=10),
             turned(((0.31, 2.3), (0.31, 2.75)), (0, 0, 0), "yellow_market", sides=10),
             turned(((0.34, 5.35), (0.34, 5.6), (0.27, 5.75), (0.25, 7.05)), (0, 0, 0), "mint_dark", sides=10)]
    for side in (-1, 1):
        parts.append(tube([(side * 0.15, 6.1, 0), (side * 1.5, 7.1, 0)], 0.09, "mint_dark", sides=6))
    save("market_totem", {"Totem": parts}, 420)


def plank():
    """4.8 m long, the nails on its face."""
    fresh(234)
    parts = [box((4.8, 0.3, 0.08), (0, 0, 0), "wood_honey", bevel=0.02)]
    for x in (-2.0, 2.05):
        for y in (-0.07, 0.07):
            parts.append(ball(0.03, (x, y, 0.04), "tile_cold_dark", sides=5, rings=3))
    save("market_plank", {"Plank": parts}, 130)


def bottle_crate():
    """Three crates of soda, one on the other: 1.1 m wide and 1.24 m high."""
    fresh(235)
    parts = [box((1.1, 0.39, 1.1), (0, 0.2, 0), "red_promo", bevel=0.02), box((1.1, 0.39, 1.1), (0, 0.613, 0), "yellow_market", bevel=0.02),
             sheet([(-0.5, 1.02, 0.5), (0.5, 1.02, 0.5), (0.5, 1.02, -0.5), (-0.5, 1.02, -0.5)], "red_promo_dark")]
    for side in (-0.52, 0.52):
        parts += [box((1.1, 0.39, 0.06), (0, 1.026, side), "red_promo", bevel=0.015), box((0.06, 0.39, 1.1), (side, 1.026, 0), "red_promo", bevel=0.015)]
    for x in (-0.3, 0, 0.3):
        for z in (-0.3, 0, 0.3):
            parts.append(drum(0.085, 0.1, (x, 1.02, z), "mint_dark", 5))
    save("market_bottle_crate", {"Crate": parts}, 480)


def carton():
    """A closed box of goods, 0.65 m wide, with its tape and a label."""
    fresh(236)
    parts = [box((0.65, 0.64, 0.65), (0, 0.32, 0), "wood_honey_light", bevel=0.02), block((0.12, 0.012, 0.66), (0, 0.642, 0), "cream"),
             block((0.12, 0.16, 0.012), (0, 0.56, 0.326), "cream"), block((0.12, 0.16, 0.012), (0, 0.56, -0.326), "cream"),
             block((0.2, 0.15, 0.01), (0.16, 0.2, 0.327), "cream_light")]
    save("market_carton", {"Carton": parts}, 110)


def acid():
    """A puddle 1 m wide, which the scene stretches: low in the middle of its height, with swells on top.
    Its points of the texture are places on it, because acid_puddle.gdshader cuts the outline and paints it."""
    rng = fresh(237)
    sides, rings = 32, 11
    swells = [(0.3 * math.cos(math.tau * k / 7 + 0.4) * rng.uniform(0.5, 1), 0.3 * math.sin(math.tau * k / 7 + 0.4) * rng.uniform(0.5, 1),
               rng.uniform(0.045, 0.075), rng.uniform(0.018, 0.032)) for k in range(7)]
    points = []
    for ring in range(rings + 1):
        for k in range(sides if ring else 1):
            out, angle = 0.5 * ring / rings, math.tau * k / sides
            x, z = out * math.cos(angle), out * math.sin(angle)
            # Flat from where the outline may pass: its edge stays as low as the floor lets it.
            calm = max(0.0, 1 - (out / 0.35) ** 2)
            points.append((x, calm * 0.016 + sum(high * math.exp(-((x - a) ** 2 + (z - b) ** 2) / wide ** 2) for a, b, wide, high in swells)
                           * min(1.0, calm * 3), z))
    faces = [[0, 1 + (k + 1) % sides, 1 + k] for k in range(sides)]
    for ring in range(rings - 1):
        a, b = 1 + ring * sides, 1 + (ring + 1) * sides
        faces += [[a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k] for k in range(sides)]
    puddle = shape(points, faces, "acid_green")
    spots = puddle.data.uv_layers.active.data
    for loop in puddle.data.loops:
        x, y, _ = puddle.data.vertices[loop.vertex_index].co
        spots[loop.index].uv = (x + 0.5, y + 0.5)
    save("market_acid_puddle", {"Puddle": [puddle]}, 700)


def build():
    ground()
    cliff()
    paint()
    totem()
    plank()
    bottle_crate()
    carton()
    acid()


if __name__ == "__main__":
    build()
