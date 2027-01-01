"""The boards and the papers of sign_board.tscn, their posts, and the wall under the dock's ropes.

sign_board.gd stretches a board to any size: it moves each corner whole, so a rail keeps its
thickness. So nothing but a rail or the field may cross the middle of a board.
"""

import math

from kit import ball, box, fresh, rounded, save, shape, slab, tube, turned

## The boards as they are here, before sign_board.gd stretches them.
WIDE, HIGH = 2.0, 1.0


def board(name, field, rail, corner):
    """The back is at z -0.05 and the words go in front of the field, which is at 0.03."""
    fresh(100)
    parts = [box((WIDE - 0.08, HIGH - 0.08, 0.06), (0, 0, 0), field, bevel=0.006)]
    for side in (-1, 1):
        parts.append(box((WIDE - 0.02, 0.085, 0.11), (0, side * (HIGH - 0.085) / 2, 0.005), rail, bevel=0.024, rounds=2))
        parts.append(box((0.085, HIGH - 0.02, 0.105), (side * (WIDE - 0.085) / 2, 0, 0.005), rail, bevel=0.024, rounds=2))
        for up in (-1, 1):
            x, y = side * (WIDE / 2 - 0.06), up * (HIGH / 2 - 0.06)
            parts.append(box((0.15, 0.15, 0.125), (x, y, 0.005), corner, bevel=0.03, rounds=2))
            parts.append(ball(0.026, (x, y, 0.068), "gold_sky_light", sides=8, rings=4, scale=(1, 1, 0.6)))
    save(name, {"Board": parts}, 1100)


def paper(name, tone, pin):
    """Nailed at the top, its lower corners curled towards whoever reads."""
    fresh(101)
    points, faces = [], []
    across, down = 8, 6
    for j in range(down + 1):
        for i in range(across + 1):
            # Cells near the edges only, where the stretch leaves them their size.
            u = (-1, -0.93, -0.84, -0.7, 0, 0.7, 0.84, 0.93, 1)[i]
            v = (1, 0.6, 0, -0.4, -0.66, -0.85, -1)[j]
            curl = max(0.0, abs(u) - 0.7) / 0.3 * max(0.0, -v - 0.4) / 0.6
            points.append((u * WIDE / 2, v * HIGH / 2 + 0.05 * curl ** 2, 0.004 + 0.085 * curl ** 2))
    row = across + 1
    for j in range(down):
        for i in range(across):
            a, b = j * row + i, (j + 1) * row + i
            faces.append([a, b, b + 1, a + 1])
    back = len(points)
    points += [(x, y, z - 0.008) for x, y, z in points]
    faces += [[back + k for k in reversed(f)] for f in faces]
    parts = [shape(points, faces, tone)]
    for side in (-1, 1):
        parts.append(ball(0.026, (side * (WIDE / 2 - 0.07), HIGH / 2 - 0.065, 0.014), pin, sides=8, rings=4, scale=(1, 1, 0.7)))
    save(name, {"Paper": parts}, 400)


def post():
    """Stands on the ground at its origin and goes up 2.6 m; a board hangs in front of it."""
    fresh(102)
    parts = [turned(((0.16, -0.05), (0.17, 0.06), (0.15, 0.16), (0.11, 0.2)), (0, 0, 0), "tile_cold_dark", sides=10),
             turned(((0.085, 0.15), (0.075, 0.6), (0.078, 1.6), (0.07, 2.46)), (0, 0, 0), "wood_honey_dark", sides=10),
             turned(((0.1, 0), (0.11, 0.025), (0.1, 0.06), (0.06, 0.1), (0.07, 0.13), (0.045, 0.18), (0.01, 0.195)), (0, 2.44, 0),
                    "gold_sky_dark", sides=12)]
    save("hub_sign_post", {"Post": parts}, 500)


def pivot():
    """A short post whose cup, 1.1 m over the ground, holds a board that turns (flight_sign.tscn)."""
    fresh(105)
    parts = [turned(((0.19, -0.05), (0.2, 0.06), (0.17, 0.15), (0.12, 0.19)), (0, 0, 0), "tile_cold_dark", sides=12),
             turned(((0.1, 0.15), (0.088, 0.45), (0.09, 0.96)), (0, 0, 0), "wood_honey_dark", sides=10),
             turned(((0.1, 0.9), (0.125, 0.93), (0.125, 0.97), (0.1, 1.0), (0.105, 1.03), (0.17, 1.075), (0.175, 1.11), (0.16, 1.12)), (0, 0, 0),
                    "gold_sky_dark", sides=12)]
    save("hub_sign_pivot", {"Post": parts}, 500)


def crest():
    """The winged star of the Guild, for the top of a board that matters."""
    fresh(103)
    points = [((0.24 if k % 2 == 0 else 0.11) * math.cos(math.pi / 2 + math.tau * k / 10),
               (0.24 if k % 2 == 0 else 0.11) * math.sin(math.pi / 2 + math.tau * k / 10)) for k in range(10)]
    parts = [slab(points, 0.09, (0, 0.2, 0), "gold_sky", bevel=0.026)]
    for side in (-1, 1):
        for i in range(3):
            long, rise = 0.62 - i * 0.14, 0.3 - i * 0.1
            parts.append(tube([(side * 0.13, 0.16 - i * 0.03, 0), (side * (0.13 + long * 0.55), 0.16 + rise * 0.35, 0),
                               (side * (0.13 + long), 0.14 + rise, 0)], [0.05, 0.05, 0.012], "cream", sides=7))
    save("hub_sign_crest", {"Crest": parts}, 700)


def yard_wall(name, long):
    """Round on top and with a foot, in the paint of the other walls of the yard: arena_wall works
    its stripes out from the height. Its origin is the middle of its collider."""
    fresh(104)
    parts = []
    profile = [(-0.44, -0.8), (-0.44, -0.64), (-0.4, -0.6), (-0.4, 0.66), (-0.46, 0.7), (-0.46, 0.76), (-0.4, 0.81),
               (0.4, 0.81), (0.46, 0.76), (0.46, 0.7), (0.4, 0.66), (0.4, -0.6), (0.44, -0.64), (0.44, -0.8)]
    count = len(profile)
    points = [(-long / 2, y, z) for z, y in profile] + [(long / 2, y, z) for z, y in profile]
    faces = [[k, (k + 1) % count, count + (k + 1) % count, count + k] for k in range(count)]
    faces += [list(range(count - 1, -1, -1)), list(range(count, 2 * count))]
    wall = shape(points, faces, "mint", bevel=0.014)
    parts.append(wall)
    save(name, {"Wall": parts}, 400)


def build():
    board("hub_sign_board", "indigo", "wood_honey_dark", "gold_sky_dark")
    board("hub_sign_promo", "red_promo", "yellow_market", "yellow_market_dark")
    paper("hub_paper_cream", "cream_light", "red_promo")
    paper("hub_paper_red", "red_promo", "yellow_market")
    paper("hub_paper_yellow", "yellow_market", "red_promo")
    post()
    pivot()
    crest()
    yard_wall("hub_yard_wall", 14.9)
    yard_wall("hub_yard_wall_long", 40.8)
