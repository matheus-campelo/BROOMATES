"""What is built on the rock of menu_backdrop.tscn, in the axes of its Home: the lawn, the deck with
its pier, and the string of lights between the two lanterns."""

import math

from dock import WOOD, lights, nail, planks
from ground import loft, waves
from kit import box, face_out, fresh, save, shape, smooth_to, turned

## The lawn: its middle, how far it reaches to the sides and to the front, and what stands on it.
MIDDLE, REACH, EDGE_Y = (0.0, -1.2), (8.6, 6.8), -0.5
## The top of prop_sky_rock.glb under it: middle, reach, and how high it is from there to its edge.
ROCK_MIDDLE, ROCK_REACH = (-0.11, -0.89), (7.36, 4.73)
ROCK_TOP = (0.49, 0.49, 0.48, 0.465, 0.435, 0.39, 0.34, 0.28, 0.2, 0.1, -0.06, -0.25)
OVER_ROCK = 0.035
## The pier goes from the deck to the east: where from, and its turn.
PIER, PIER_TURN = (5.9, 2.2), -16.0


def lawn(rng):
    """Over the top of the rock and out past it, with the fringe of turf of hub_ground.glb."""
    around = 72
    folds = [(rng.randrange(3, 13), rng.uniform(0, 6.3)) for _ in range(4)]
    drips, k = [], 0
    while k < around:
        wide = min(rng.randrange(3, 7), around - k)
        long = rng.uniform(0.2, 0.5)
        drips += [0.24 + long * math.sin(math.pi * (i + 0.5) / wide) for i in range(wide)]
        k += wide
    rings = []
    # How far out, and how far down the fringe.
    for out, down in ((0.12, 0), (0.26, 0), (0.4, 0), (0.53, 0), (0.65, 0), (0.76, 0), (0.86, 0), (0.94, 0), (1.0, 0), (1.02, 0.35),
                      (1.012, 1.0), (0.985, 1.08), (0.87, 0.7)):
        ring = []
        for k in range(around):
            angle = math.tau * k / around
            far = out * (1 + 0.035 * out * waves(k, around, folds))
            x, z = MIDDLE[0] + REACH[0] * far * math.cos(angle), MIDDLE[1] + REACH[1] * far * math.sin(angle)
            ring.append((x, height(x, z, far) - down * drips[k], z))
        rings.append(ring)
    vertices, faces = loft(rings)
    faces.append(list(range(around)))
    made = shape(vertices, faces, "mint")
    face_out(made)
    smooth_to(made, 60)
    return made


def height(x, z, out):
    away = math.hypot((x - ROCK_MIDDLE[0]) / ROCK_REACH[0], (z - ROCK_MIDDLE[1]) / ROCK_REACH[1]) * 10
    step = min(int(away), len(ROCK_TOP) - 2)
    rock = ROCK_TOP[step] + (ROCK_TOP[step + 1] - ROCK_TOP[step]) * min(away - step, 1.0) + OVER_ROCK
    return max(rock, EDGE_Y) if away < len(ROCK_TOP) - 1 else max(EDGE_Y, rock - 0.25 * max(out - 0.8, 0.0))


def pile(x, z, low):
    """Goes down from the boards; the post that stands on them is hub_dock_post.glb."""
    return turned(((0.1, low), (0.13, low + 0.08), (0.14, -0.1)), (x, 0, z), "wood_honey_dark", sides=10)


def deck(rng):
    boards, nails = planks(rng, 13, 0.4, -2.6, 5.0)
    for made in boards + nails:
        made.location.y -= 1.9
        made.location.z += 0.03
    for x in (-4.4, 0, 4.4):
        boards.append(box((0.3, 0.24, 5.3), (x, -0.17, 1.9), "wood_honey_dark", bevel=0.035, rounds=2))
    boards.append(box((10.0, 0.2, 0.1), (0, -0.11, 4.43), "wood_honey_dark", bevel=0.025))
    for x in (-4.7, 4.7):
        boards.append(pile(x, 4.15, -1.3))
    return boards + nails


def pier(rng):
    turn = math.radians(PIER_TURN)

    def at(x, z):
        return PIER[0] + x * math.cos(turn) + z * math.sin(turn), PIER[1] - x * math.sin(turn) + z * math.cos(turn)

    parts = []
    for row in range(12):
        off, high = rng.uniform(-0.045, 0.045), rng.uniform(0.012, 0.024)
        x, z = at(-1.0 + 0.4 * row, off)
        parts.append(box((0.365, 0.1, rng.uniform(1.94, 2.04)), (x, high, z), rng.choice(WOOD), bevel=0.026,
                         turn=(0, PIER_TURN + rng.uniform(-1.1, 1.1), 0)))
        for side in (-0.84, 0.84):
            x, z = at(-1.0 + 0.4 * row, off + side)
            parts.append(nail(rng, x, high + 0.048, z))
    for side in (-0.7, 0.7):
        x, z = at(1.2, side)
        parts.append(box((4.7, 0.22, 0.2), (x, -0.14, z), "wood_honey_dark", bevel=0.03, rounds=2, turn=(0, PIER_TURN, 0)))
    for x in (0.4, 3.35):
        for side in (-0.78, 0.78):
            parts.append(pile(*at(x, side), -1.95))
    return parts


def build():
    rng = fresh(130)
    save("menu_home", {"Lawn": [lawn(rng)], "Wood": deck(rng) + pier(rng)}, 7000)
    lights("menu_string_lights", (((-4.7, 4.13, -0.6), (4.7, 4.13, -0.6), 1.05, 14),), 131)
