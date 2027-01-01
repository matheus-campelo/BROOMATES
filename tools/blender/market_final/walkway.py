"""The way from the lot around the shop to the door of the market (walkway.tscn), in the axes of the
island. Who walks on it stands at y 0, on colliders that the scene has.

  blender --background --factory-startup --python tools/blender/market_final/walkway.py
"""

import os
import sys

sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "hub_final")]

from ground import spike  # noqa: E402
from kit import box, fresh, rod, save  # noqa: E402
from lot import crack, flat, worn  # noqa: E402

## The bridge goes north, and the apron from its end to the west along the front of the market.
WEST, EAST, SOUTH, NORTH = 24.0, 28.0, -12.0, -40.0
APRON_SOUTH, APRON_WEST = -36.0, -2.5
JOINT = 0.035
THICK = 0.3


def slab(x0, x1, z0, z1):
    return box((x1 - x0 - JOINT, THICK, z0 - z1 - JOINT), ((x0 + x1) / 2, -THICK / 2, (z0 + z1) / 2), "tile_cold", bevel=0.035)


def deck():
    """Plates with a joint between them: island_asphalt.tres paints them."""
    plates = [slab(WEST, EAST, SOUTH - 3 * i, SOUTH - 3 * (i + 1)) for i in range(8)] + [slab(WEST, EAST, APRON_SOUTH, NORTH)]
    long = (WEST - APRON_WEST) / 9
    return plates + [slab(APRON_WEST + long * i, APRON_WEST + long * (i + 1), APRON_SOUTH, NORTH) for i in range(9)]


def kerb():
    """Painted stones along the two sides that no wall nor lawn closes; none before the door."""
    stones = []
    for i in range(28):
        stones.append(stone((0.3, 0.97), (27.85, SOUTH - 0.5 - i), i))
    for i in range(25):
        stones.append(stone((0.97, 0.3), (27.2 - i - 0.02, -39.85), i + 1))
    stones.append(stone((0.68, 0.3), (2.36, -39.85), 26))
    return stones


def stone(size, at, turn):
    return box((size[0], 0.34, size[1]), (at[0], 0.11, at[1]), "yellow_market" if turn % 2 else "cream_light", bevel=0.05)


def frame(rng):
    """What holds the plates up, and the paint and the cracks on them."""
    parts = []
    for x in (WEST + 0.35, EAST - 0.35):
        parts.append(box((0.26, 0.42, SOUTH - NORTH - 0.2), (x, -0.5, (SOUTH + NORTH) / 2), "tile_cold_dark", bevel=0.03))
    for z in (APRON_SOUTH - 0.35, NORTH + 0.35):
        parts.append(box((WEST - APRON_WEST, 0.42, 0.26), ((WEST + APRON_WEST) / 2, -0.5, z), "tile_cold_dark", bevel=0.03))
    # Under each joint, a beam whose ends carry the edge of the plates.
    for i in range(10):
        z = min(SOUTH - 0.12, max(SOUTH - 3 * i, NORTH + 0.12))
        parts.append(box((4.1, 0.2, 0.24), ((WEST + EAST) / 2, -0.4, z), "terracotta_dark", bevel=0.03))
        parts.append(box((3.9, 0.1, 0.16), ((WEST + EAST) / 2, -0.26, z), "indigo_dark", bevel=0))
        parts.append(rod(0.075, 0.05, (EAST + 0.05, -0.4, z), "yellow_market_dark", sides=8, bevel=0.012, turn=(0, 0, 90)))
    for i in range(9):
        x = APRON_WEST + 0.12 + (WEST - APRON_WEST) / 9 * i
        parts.append(box((0.24, 0.2, 4.1), (x, -0.4, -38.0), "terracotta_dark", bevel=0.03))
        parts.append(box((0.16, 0.1, 3.9), (x, -0.26, -38.0), "indigo_dark", bevel=0))
        parts.append(rod(0.075, 0.05, (x, -0.4, APRON_SOUTH + 0.05), "yellow_market_dark", sides=8, bevel=0.012, turn=(90, 0, 0)))
    # The rock that came along with it when the street broke.
    for x, z, radius, high in ((26.2, -14.6, 1.35, 2.3), (25.6, -19.5, 1.1, 1.5), (26.3, -26.4, 1.45, 2.7), (25.9, -32.2, 1.15, 1.7), (26.1, -38.0, 1.4, 2.5),
                               (19.6, -38.1, 1.2, 1.8), (13.4, -37.9, 1.4, 2.4), (7.6, -38.1, 1.1, 1.5), (1.6, -38.0, 1.35, 2.2)):
        parts.append(spike(rng, (x, -0.44, z), radius, high, "terracotta_dark" if radius > 1.2 else "terracotta", sides=8))
    # Worn lines where the side is open, dashes down the middle, and an arrow before each turn.
    parts += worn(rng, WEST + 0.22, -28.6, WEST + 0.22, APRON_SOUTH, 0.13, 3)
    parts += worn(rng, WEST + 0.2, APRON_SOUTH - 0.22, APRON_WEST + 0.3, APRON_SOUTH - 0.22, 0.13, 9)
    for i in range(6):
        parts += worn(rng, 25.85, -18.6 - 2.6 * i, 25.85, -20.0 - 2.6 * i, 0.15, i % 2)
    for i in range(7):
        parts += worn(rng, 20.9 - 2.6 * i, -37.9, 19.5 - 2.6 * i, -37.9, 0.15, (i + 1) % 2)
    parts += [arrow(25.85, -15.2, 0, -1), arrow(23.0, -37.9, -1, 0)]
    for path in (((24.1, -21.6), (24.9, -22.3), (25.3, -23.5)), ((27.6, -30.2), (26.8, -30.7), (26.5, -31.8)), ((16.2, -36.1), (15.7, -37.0), (16.1, -37.6)),
                 ((6.3, -39.6), (5.6, -38.9), (5.0, -38.8))):
        parts += crack(rng, path)
    return parts


def arrow(x, z, ahead_x, ahead_z):
    """Painted there, and it points to ahead."""
    points = [(-0.13, 1.1), (-0.13, -0.15), (-0.45, -0.15), (0.0, -0.95), (0.45, -0.15), (0.13, -0.15), (0.13, 1.1)]
    # Along is how far back from the tip: clockwise from above, as flat wants.
    return flat([(x - ahead_x * along - ahead_z * side, z - ahead_z * along + ahead_x * side) for side, along in points], 0.02, "yellow_market")


def build():
    rng = fresh(178)
    save("market_walkway", {"Deck": deck(), "Kerb": kerb(), "Frame": frame(rng)}, 8000)


if __name__ == "__main__":
    build()
