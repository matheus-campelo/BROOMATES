"""What the two first rooms of the market sell, each thing standing on its own point, and the shapes
both rooms are built with. Nothing here has more sides than it shows from two metres away."""

import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "hub_final"))

from kit import ball, box, shape, slab, smooth_to, tube, turned  # noqa: E402

LOUD = ("red_promo", "yellow_market", "mint", "coral", "indigo_light", "acid_green", "amber", "player_blue_light")
PALE = ("cream_light", "cream", "gold_sky_light", "mint_light")


def block(size, at, tone, turn=(0, 0, 0), mat="matte"):
    """A box with sharp edges, for what is flush with something else or too small to be rounded."""
    made = box(size, at, tone, bevel=0.0, turn=turn, mat=mat)
    smooth_to(made, 30)
    return made


def sheet(points, tone, mat="matte"):
    """A flat face seen from one side only: its points go counterclockwise for whoever sees it."""
    return shape(points, [list(range(len(points)))], tone, mat=mat)


def drum(radius, height, at, tone, sides=8, top=None, turn=(0, 0, 0), mat="matte"):
    """A cylinder standing on at."""
    return turned(((radius, 0), (radius if top is None else top, height)), at, tone, sides, mat, turn)


def band(radius, low, high, at, tone, sides=8, top=None):
    """Goes round something, from low to high over at, and has no ends."""
    x, y, z = at
    points = [(x + r * math.cos(math.tau * k / sides), y + h, z - r * math.sin(math.tau * k / sides))
              for r, h in ((radius, low), (radius if top is None else top, high)) for k in range(sides)]
    made = shape(points, [[k, (k + 1) % sides, sides + (k + 1) % sides, sides + k] for k in range(sides)], tone)
    smooth_to(made, 60)
    return made


def disc(radius, at, tone, sides=8):
    """Faces up."""
    x, y, z = at
    return sheet([(x + radius * math.cos(math.tau * k / sides), y, z - radius * math.sin(math.tau * k / sides)) for k in range(sides)], tone)


def can(at, tone, label, radius=0.09, height=0.24, sides=7):
    x, y, z = at
    return [band(radius, 0, height, at, label, sides), disc(radius, (x, y + height, z), tone, sides),
            sheet([(x - radius * 0.55, y + height * 0.3, z + radius * 1.02), (x + radius * 0.55, y + height * 0.3, z + radius * 1.02),
                   (x + radius * 0.55, y + height * 0.72, z + radius * 1.02), (x - radius * 0.55, y + height * 0.72, z + radius * 1.02)], "cream_light")]


def pack(at, tone, label, size=(0.24, 0.34, 0.12), turn=0.0):
    x, y, z = at
    w, h, d = size
    angle = math.radians(turn)
    front = (x + math.sin(angle) * (d / 2 + 0.004), y + h * 0.56, z + math.cos(angle) * (d / 2 + 0.004))
    across, up = Across(angle, w * 0.36), h * 0.24
    return [block(size, (x, y + h / 2, z), tone, turn=(0, turn, 0)),
            sheet([(front[0] - across.x, front[1] - up, front[2] - across.z), (front[0] + across.x, front[1] - up, front[2] + across.z),
                   (front[0] + across.x, front[1] + up, front[2] + across.z), (front[0] - across.x, front[1] + up, front[2] - across.z)],
                  label)]


class Across:
    """Half the width of something turned by angle."""

    def __init__(self, angle, half):
        self.x, self.z = math.cos(angle) * half, -math.sin(angle) * half


def bottle(at, tone, cap, radius=0.07, height=0.34, sides=6):
    x, y, z = at
    return [band(radius, 0, height * 0.55, at, tone, sides), band(radius, height * 0.55, height * 0.88, at, tone, sides, top=radius * 0.34),
            drum(radius * 0.46, height * 0.12, (x, y + height * 0.86, z), cap, 5)]


def carton(at, tone, size=(0.17, 0.3, 0.17)):
    """Milk: the roof folds to a ridge."""
    x, y, z = at
    w, h, d = (size[0] / 2, size[1], size[2] / 2)
    low = [(x + a * w, y + b, z + c * d) for b in (0, h * 0.68) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    ridge = [(x - w, y + h, z), (x + w, y + h, z)]
    faces = [[0, 1, 2, 3], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0], [7, 6, 9, 8], [5, 4, 8, 9], [4, 7, 8], [6, 5, 9]]
    made = shape(low + ridge, faces, "cream_light")
    smooth_to(made, 30)
    return [made, sheet([(x - w, y + h * 0.16, z + d + 0.004), (x + w, y + h * 0.16, z + d + 0.004),
                         (x + w, y + h * 0.46, z + d + 0.004), (x - w, y + h * 0.46, z + d + 0.004)], tone)]


def pineapple(at, size=1.0):
    x, y, z = at
    parts = [ball(0.13 * size, (x, y + 0.17 * size, z), "amber", sides=7, rings=5, scale=(1, 1.35, 1))]
    for k in range(5):
        angle = math.tau * k / 5
        lean = (math.cos(angle) * 0.1 * size, math.sin(angle) * 0.1 * size)
        foot = [(x + math.cos(angle + s) * 0.045 * size, y + 0.33 * size, z + math.sin(angle + s) * 0.045 * size) for s in (-0.7, 0.7)]
        tip = (x + lean[0], y + 0.56 * size, z + lean[1])
        parts.append(shape([foot[0], foot[1], tip, (x, y + 0.36 * size, z)], [[0, 1, 2], [1, 3, 2], [3, 0, 2]], "mint_dark"))
    return parts


def loaf(at, turn=0.0, size=1.0):
    x, y, z = at
    return [ball(0.1 * size, (x, y + 0.075 * size, z), "wood_honey_light", sides=7, rings=4, scale=(2.1, 0.8, 1.0), turn=(0, turn, 0))]


def crate(at, wide):
    """An open wooden box for fruit and bread."""
    x, y, z = at
    return [block((wide, 0.19, 0.03), (x, y + 0.1, z + 0.19), "wood_honey"), block((wide, 0.19, 0.03), (x, y + 0.1, z - 0.19), "wood_honey_dark"),
            block((0.03, 0.19, 0.4), (x - wide / 2, y + 0.1, z), "wood_honey_dark"), block((0.03, 0.19, 0.4), (x + wide / 2, y + 0.1, z), "wood_honey_dark"),
            block((wide, 0.08, 0.36), (x, y + 0.05, z), "wood_honey_dark")]


def awning(wide, deep, stripes, lean, torn=None):
    """Cloth with two scallops a stripe, in the axes of its collider, before it leans: the scallops
    hang straight down from the edge at +z. torn is the stripe that came loose at the front."""
    each, half = wide / stripes, deep / 2
    parts = []
    for i in range(stripes):
        x = -wide / 2 + each * (i + 0.5)
        tone = "cream_light" if i % 2 == 0 else "red_promo"
        tip, roll = (11, -6) if i == torn else (0, 0)
        front = (x, -half * math.sin(math.radians(tip)), half * math.cos(math.radians(tip)) - 0.02)
        outline = [(each / 2, 0.03), (-each / 2, 0.03)]
        for side in (-1, 1):
            outline += [(side * each / 4 - each / 4 * math.cos(math.pi * k / 5), -0.3 - 0.17 * math.sin(math.pi * k / 5)) for k in range(6)]
        edge = slab(outline[::-1], 0.05, front, tone, bevel=0.0, turn=(-lean, 0, roll))
        smooth_to(edge, 40)
        parts += [block((each, 0.06, deep), (x, 0, 0), tone, turn=(tip, 0, roll)), edge]
    arms = max(2, round(wide / 3.1) + 1)
    for i in range(arms):
        x = -wide / 2 + 0.25 + i * (wide - 0.5) / (arms - 1)
        parts.append(tube([(x, -0.06, half - 0.08), (x, -0.62 * half, -half + 0.14)], 0.03, "tile_cold_dark", sides=4))
    return parts


def row(rng, x0, x1, y, z, tall, deep=0.0, gap=0.05):
    """Goods side by side from x0 to x1 on a shelf at y, none higher than tall."""
    parts, x, last = [], x0, None
    while True:
        kind = rng.choice([k for k in ("can", "can", "pack", "pack", "bottle", "carton") if k != last])
        last = kind
        loud, pale = rng.choice(LOUD), rng.choice(PALE)
        at_z = z + rng.uniform(-deep, deep)
        if kind == "can":
            radius = rng.uniform(0.085, 0.11)
            wide, height = radius * 2, min(rng.uniform(0.2, 0.28), tall)
            made = lambda at: can(at, rng.choice(("tile_cold_light", "gold_sky")), loud, radius, height)  # noqa: E731
        elif kind == "pack":
            wide, height = rng.uniform(0.2, 0.3), min(rng.uniform(0.3, 0.44), tall)
            made = lambda at: pack(at, loud, pale, (wide, height, 0.13), rng.uniform(-9, 9))  # noqa: E731
        elif kind == "bottle":
            wide, height = 0.15, min(rng.uniform(0.34, 0.44), tall)
            made = lambda at: bottle(at, loud, pale, height=height)  # noqa: E731
        else:
            wide, height = 0.18, min(0.34, tall)
            made = lambda at: carton(at, loud, (0.17, height, 0.17))  # noqa: E731
        if x + wide > x1:
            return parts
        parts += made((x + wide / 2, y, at_z))
        x += wide + gap + (rng.uniform(0.1, 0.3) if rng.random() < 0.18 else 0.0)
