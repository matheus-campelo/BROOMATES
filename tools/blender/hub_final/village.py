"""What grows on the lawn and the stones that cross it (village_green.tscn, hub_island.tscn).

Meshes named Dark and Light are leaves: their scene gives them island_leaf and island_leaf_light,
the greens of the lawn, which the atlas does not have.
"""

import math

from kit import ball, box, cluster, face_out, fresh, leaf, rod, save, shape, tube, turned

## Where the lawn lies. The stones have no collider, so they barely rise above it.
LAWN_Y = -0.02
PETALS = {"cream": "cream_light", "yellow": "yellow_market", "red": "red_promo"}


def stones():
    """From the dock to the counter of the Guild, in the place where they lie in the island."""
    rng = fresh(40)
    parts = []
    z = 20.95
    while z < 38.4:
        x = 0.42 * math.sin(z * 0.9) + rng.uniform(-0.12, 0.12)
        parts.append(_stone(rng, (x, z), rng.uniform(0.86, 1.08), rng.uniform(0.56, 0.68)))
        for side in (-1, 1):
            if rng.random() < 0.75:
                parts.append(_stone(rng, (x + side * rng.uniform(1.15, 1.45), z + rng.uniform(0.45, 0.8)),
                                    rng.uniform(0.17, 0.3), rng.uniform(0.15, 0.24)))
        z += rng.uniform(1.3, 1.42)
    save("hub_path_stones", {"Stones": parts}, 3500)


def _stone(rng, at, wide, deep):
    sides = rng.choice((7, 8, 9)) if wide > 0.5 else 6
    top = LAWN_Y + (rng.uniform(0.045, 0.06) if wide > 0.5 else 0.035)
    start = rng.uniform(0, math.tau)
    rim = []
    for k in range(sides):
        angle = start + math.tau * (k + rng.uniform(-0.2, 0.2)) / sides
        rim.append((math.cos(angle) * wide * rng.uniform(0.9, 1.06), math.sin(angle) * deep * rng.uniform(0.9, 1.06)))
    rings = [(1.05, LAWN_Y - 0.08), (1.0, top - 0.03), (0.95, top - 0.008), (0.86, top)]
    points = [(x * s, y, z * s) for s, y in rings for x, z in rim]
    faces = [[(r + 1) * sides + k, (r + 1) * sides + (k + 1) % sides, r * sides + (k + 1) % sides, r * sides + k]
             for r in range(len(rings) - 1) for k in range(sides)]
    faces.append([3 * sides + k for k in reversed(range(sides))])
    made = shape(points, faces, rng.choice(("cream_dark", "cream_dark", "cream", "tile_cold_light")),
                 at=(at[0], 0, at[1]), turn=(0, rng.uniform(-18, 18), 0))
    face_out(made)
    return made


def bush():
    """Round clumps of leaves, lighter where the sun falls, with sprigs that break the outline."""
    rng = fresh(41)
    dark = [cluster([(0.0, 0.25, 0.0, 0.95), (-0.75, 0.16, -0.1, 0.7), (0.72, 0.16, 0.12, 0.74), (0.1, 0.14, 0.62, 0.62),
                     (-0.25, 0.14, -0.62, 0.62)], 190, "player_green_dark", 0.0)]
    light = [cluster([(-0.18, 0.72, -0.05, 0.66), (0.42, 0.56, 0.1, 0.56), (-0.62, 0.46, 0.1, 0.46),
                      (0.1, 0.52, -0.4, 0.46)], 190, "player_green", 0.4)]
    for i in range(22):
        angle = math.tau * i / 22 * 3 + rng.uniform(-0.15, 0.15)
        up = rng.uniform(0.3, 1.05)
        out = 0.9 * math.sqrt(max(0.05, 1 - (up / 1.2) ** 2))
        at = (math.cos(angle) * out, up, math.sin(angle) * out * 0.86)
        sprig = leaf(at, rng.uniform(0.26, 0.36), 0.22, "player_green",
                     (rng.uniform(120, 165), 90 - math.degrees(angle), 0))
        (light if up > 0.6 else dark).append(sprig)
    save("hub_bush", {"Dark": dark, "Light": light}, 900)


def tuft():
    rng = fresh(42)
    dark, light = [], []
    for i in range(5):
        angle = math.tau * i / 5 + rng.uniform(-0.3, 0.3)
        tall = (0.4, 0.27, 0.34, 0.25, 0.32)[i]
        lean = rng.uniform(0.09, 0.17)
        (dark if i % 2 == 0 else light).append(_blade(angle, tall, lean))
    save("hub_grass_tuft", {"Dark": dark, "Light": light}, 50)


def _blade(angle, tall, lean):
    """Three sides, bent once, so it is seen from everywhere with nine triangles."""
    out = (math.cos(angle), math.sin(angle))
    across = (-out[1], out[0])
    points = []
    for height, away, wide in ((0, 0.02, 0.038), (tall * 0.6, 0.02 + lean * 0.35, 0.03)):
        for side, back in ((-1, 0.0), (1, 0.0), (0, -0.03)):
            points.append((out[0] * (away + back) + across[0] * side * wide, height,
                           out[1] * (away + back) + across[1] * side * wide))
    points.append((out[0] * (0.02 + lean), tall, out[1] * (0.02 + lean)))
    faces = [[0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5], [3, 4, 6], [4, 5, 6], [5, 3, 6]]
    made = shape(points, faces, "player_green")
    face_out(made)
    return made


def flower(name, tone):
    fresh(43)
    stem = tube([(0, 0, 0), (0.012, 0.09, 0), (0, 0.175, 0.006)], 0.008, "player_green_dark", sides=3, ends=False)
    head = []
    for i in range(5):
        angle = math.tau * i / 5
        x, z = math.cos(angle), math.sin(angle)
        tip, mid = 0.088, 0.055
        across = (-z * 0.034, x * 0.034)
        points = [(0, 0.176, 0.006), (x * mid + across[0], 0.19, z * mid + across[1]), (x * tip, 0.182, z * tip),
                  (x * mid - across[0], 0.19, z * mid - across[1]), (x * mid * 0.6, 0.166, z * mid * 0.6)]
        petal = shape(points, [[0, 1, 2, 3], [4, 1, 0], [4, 2, 1], [4, 3, 2], [4, 0, 3]], tone)
        face_out(petal)
        head.append(petal)
    head.append(ball(0.03, (0, 0.19, 0.003), "amber_dark" if name == "yellow" else "amber", sides=6, rings=3,
                     scale=(1, 0.6, 1)))
    save("hub_flower_" + name, {"Flower": [stem] + head}, 90)


def tub():
    """Half a barrel of the market with its staves, its hoops and too many flowers."""
    rng = fresh(44)
    parts = []
    for i in range(12):
        angle = math.tau * (i + 0.5) / 12
        tone = ("wood_honey_dark", "wood_honey", "wood_honey_dark")[i % 3]
        parts.append(box((0.19, 0.42, 0.045), (0.345 * math.cos(angle), 0.21, 0.345 * math.sin(angle)), tone, bevel=0.012,
                         turn=(-7, 90 - math.degrees(angle) + 180, 0)))
    for y, radius in ((0.07, 0.376), (0.3, 0.406)):
        parts.append(turned(((radius - 0.03, 0), (radius, 0.005), (radius + 0.004, 0.045), (radius - 0.03, 0.05)), (0, y, 0),
                            "tile_cold_dark", sides=18, mat="metal"))
    parts.append(rod(0.335, 0.04, (0, 0.36, 0), "wood_honey_dark", sides=14, bevel=0))
    leaves = []
    for i in range(18):
        angle = i * 2.399
        out = 0.1 + 0.24 * (i / 18)
        leaves.append(leaf((math.cos(angle) * out, 0.37, math.sin(angle) * out), rng.uniform(0.2, 0.3), 0.14,
                           "player_green", (180 - 20 - 60 * i / 18, 90 - math.degrees(angle), 0)))
    for i in range(9):
        angle = i * 2.399 + 0.6
        out = 0.05 + 0.24 * math.sqrt(i / 9)
        x, z = math.cos(angle) * out, math.sin(angle) * out
        high = 0.66 - out * 0.45 + rng.uniform(-0.03, 0.03)
        tone = ("cream_light", "red_promo", "yellow_market")[i % 3]
        for k in range(5):
            turn = math.tau * k / 5
            parts.append(ball(0.042, (x + math.cos(turn) * 0.05, high, z + math.sin(turn) * 0.05), tone, sides=6, rings=4,
                              scale=(1, 0.5, 1)))
        parts.append(ball(0.032, (x, high + 0.014, z), "amber", sides=6, rings=4, scale=(1, 0.8, 1)))
        parts.append(tube([(x * 0.7, 0.36, z * 0.7), (x, high, z)], 0.01, "player_green_dark", sides=3, ends=False))
    save("hub_flower_tub", {"Tub": parts, "Leaves": leaves}, 3600)


def ivy():
    """Hangs from y 0 to -1.6 on a wall behind it, at z 0: three strands that thin out downwards."""
    rng = fresh(45)
    dark, light = [], []
    for x0, long, count in ((-0.32, 1.05, 11), (0.02, 1.6, 16), (0.26, 0.75, 8)):
        for i in range(count):
            down = long * (i / (count - 1)) ** 0.9
            wide = 0.2 * (1 - 0.55 * i / count)
            at = (x0 + 0.1 * math.sin(down * 5 + x0 * 9) + rng.uniform(-wide, wide), -down, 0.05 + rng.uniform(0, 0.07))
            size = rng.uniform(0.27, 0.36) * (1 - 0.35 * i / count)
            (dark if rng.random() < 0.5 else light).append(
                leaf(at, size, size * 0.92, "player_green", (rng.uniform(-24, -8), rng.uniform(-28, 28),
                                                             rng.uniform(-34, 34)), bend=0.16))
    save("hub_ivy", {"Dark": dark, "Light": light}, 440)


def build():
    stones()
    bush()
    tuft()
    for name, tone in PETALS.items():
        flower(name, tone)
    tub()
    ivy()
