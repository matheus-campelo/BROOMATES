"""The dock: its deck, the posts and ropes on the walls of the yard, the masts and the string of
lights that goes from them to the lanterns and to the hat house (dock.tscn)."""

import math

from mathutils import Vector

from kit import ball, box, fresh, rod, sag, save, shape, tube, turned

ROWS = 24
ROW_M = 0.5375
START_Z = 7.385
HALF_M = 5.385
WOOD = ("wood_honey", "wood_honey", "wood_honey_light", "wood_honey_dark")
MAST_TOP = 5.4
## From where to where each string of lights hangs, and how far it sags in the middle.
STRINGS = (
    ((-5.8, MAST_TOP, 20.0), (5.8, MAST_TOP, 20.0), 0.9, 12),
    ((5.8, MAST_TOP, 20.0), (-3.6, 4.1, 22.6), 0.92, 11),
    ((-3.6, 4.1, 22.6), (3.6, 4.1, 28.6), 0.35, 9),
    ((-3.6, 4.1, 22.6), (-3.6, 4.1, 34.6), 0.5, 9),
    ((-5.8, MAST_TOP, 20.0), (-13.6, 4.9, 33.0), 1.2, 14),
)


def nail(rng, x, y, z):
    return shape([(-0.03, 0, -0.03), (0.03, 0, -0.03), (0.03, 0, 0.03), (-0.03, 0, 0.03),
                  (-0.017, 0.014, -0.017), (0.017, 0.014, -0.017), (0.017, 0.014, 0.017), (-0.017, 0.014, 0.017)],
                 [[7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]],
                 "terracotta_dark", turn=(0, rng.uniform(0, 90), 0), at=(x, y, z + rng.uniform(-0.1, 0.1)))


def planks(rng, rows, row_m, start_z, half):
    """Rows of three planks with round edges, a little crooked, and the nails that hold them."""
    boards, nails = [], []
    for row in range(rows):
        z = start_z + row_m * (row + 0.5)
        cuts = [-half, rng.uniform(-2.9, -0.9), rng.uniform(0.9, 2.9), half]
        for left, right in zip(cuts, cuts[1:]):
            high = rng.uniform(-0.028, -0.014)
            boards.append(box((right - left - 0.03, 0.1, row_m - 0.035), ((left + right) / 2, high, z), rng.choice(WOOD),
                              bevel=0.026, turn=(rng.uniform(-0.5, 0.5), rng.uniform(-0.25, 0.25), 0)))
            nails += [nail(rng, x, high + 0.048, z) for x in (left + 0.16, right - 0.16)]
    return boards, nails


def deck():
    """Its planks, and the two beams that close the sides."""
    boards, nails = planks(fresh(20), ROWS, ROW_M, START_Z, HALF_M)
    long = ROWS * ROW_M + 0.1
    for side in (-1, 1):
        boards.append(box((0.24, 0.16, long), (side * (HALF_M + 0.12), -0.02, START_Z + long / 2 - 0.05),
                          "wood_honey_dark", bevel=0.04, rounds=2))
    save("hub_dock_deck", {"Planks": boards, "Nails": nails}, 5000)


def post():
    """A stout post with its rope around it. It stands on the wall of the yard."""
    fresh(21)
    parts = [turned(((0.175, 0), (0.185, 0.05), (0.16, 0.1), (0.145, 0.45), (0.15, 0.78), (0.17, 0.82)), (0, 0, 0),
                    "wood_honey_dark"),
             turned(((0.19, 0), (0.205, 0.03), (0.2, 0.07), (0.13, 0.13), (0.05, 0.16)), (0, 0.81, 0), "gold_sky_dark")]
    coil = [(0.165 * math.cos(a), 0.5 + 0.055 * a / math.tau, 0.165 * math.sin(a))
            for a in (math.tau * i / 12 for i in range(37))]
    parts.append(tube(coil, 0.034, "cream_dark", sides=5))
    save("hub_dock_post", {"Post": parts}, 900)


def rope():
    """From one post to the next, 2.25 m along x."""
    fresh(22)
    parts = [tube(sag((0, 0, 0), (2.25, 0, 0), 0.27, 22), 0.042, "cream_dark", sides=9, lobes=3, twist=1.3)]
    save("hub_dock_rope", {"Rope": parts}, 600)


def mast():
    fresh(23)
    parts = [turned(((0.16, 0), (0.17, 0.08), (0.13, 0.2), (0.115, 2.0), (0.095, 3.8), (0.12, 3.84), (0.12, 3.92),
                     (0.08, 3.95)), (0, 0, 0), "wood_honey_dark"),
             ball(0.13, (0, 4.05, 0), "gold_sky_dark", sides=12, rings=8)]
    for y in (0.55, 3.55):
        parts.append(turned(((0.15, 0), (0.16, 0.03), (0.16, 0.09), (0.15, 0.12)), (0, y, 0), "gold_sky_dark"))
    # The hook that the strings of lights hang from.
    parts.append(tube([(0.1 + 0.07 * math.sin(a), 3.72 + 0.07 * math.cos(a), 0) for a in
                       (math.pi * i / 6 for i in range(-1, 9))], 0.018, "gold_sky_dark", sides=5))
    # A pennant of the Guild, blown to the south.
    parts.append(shape([(0.03, 3.62, 0.02), (0.03, 3.0, 0.02), (0.12, 3.22, 0.5), (-0.02, 3.32, 1.05),
                        (0.07, 3.62, 0.02), (0.07, 3.0, 0.02), (0.16, 3.22, 0.5), (0.02, 3.32, 1.05)],
                       [[0, 1, 2], [0, 2, 3], [6, 5, 4], [7, 6, 4], [0, 3, 7, 4], [1, 5, 6, 2], [2, 6, 7, 3],
                        [0, 4, 5, 1]], "coral"))
    save("hub_dock_mast", {"Mast": parts}, 1400)


def lights(name="hub_string_lights", strings=STRINGS, seed=24):
    """In the place where they hang in the island: the strings end at other models."""
    rng = fresh(seed)
    cords, bulbs = [], []
    for start, end, drop, count in strings:
        path = sag(start, end, drop, count)
        cords.append(tube(path, 0.016, "indigo_dark", sides=4, ends=False))
        for i in range(count):
            at = Vector(path[i]).lerp(Vector(path[i + 1]), 0.5)
            tilt = (rng.uniform(-9, 9), 0, rng.uniform(-9, 9))
            bulbs.append(rod(0.034, 0.075, (at.x, at.y - 0.035, at.z), "wood_honey_dark", sides=5, bevel=0, turn=tilt))
            bulbs.append(turned(((0.03, 0), (0.078, -0.06), (0.084, -0.12), (0.045, -0.185), (0.005, -0.2)),
                                (at.x, at.y - 0.065, at.z), "amber_light", sides=6, mat="emissive_warm", turn=tilt))
    save(name, {"Cords": cords, "Bulbs": bulbs}, 5000)


def build():
    deck()
    post()
    rope()
    mast()
    lights()
