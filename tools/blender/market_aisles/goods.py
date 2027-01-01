"""What the shelves of the market sell, and how it stands on them.

Each good is made once, on y 0 with its label to +z, and all the others are copies of its points:
a bevel for each of a thousand boxes would take Blender minutes.
"""

import math

import bpy
from mathutils import Matrix

from kit import TO_BLENDER, ball, box, mesh_kit, rounded, shape, slab, smooth_to, turned
from palette_materials import PALETTE

LABEL_GAP = 0.005
SPACE_BETWEEN = 0.02


def frame(at=(0, 0, 0), turn=(0, 0, 0)):
    """Where something goes, in Godot's axes and in its order of turns: z, then x, then y."""
    x, y, z = (math.radians(degrees) for degrees in turn)
    return (Matrix.Translation(at) @ Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X")
            @ Matrix.Rotation(z, 4, "Z"))


def moved(parts, where):
    """The same parts, taken by where from the origin they were built around."""
    axes = TO_BLENDER.to_4x4()
    for part in parts:
        part.data.transform(axes @ where @ axes.transposed() @ part.matrix_basis)
        part.matrix_basis = Matrix.Identity(4)
    return parts


def retone(obj, tone, chosen):
    """Repaints the faces whose middle, in Godot's axes and around the origin of obj, is chosen."""
    u, v = PALETTE[tone]
    for face in obj.data.polygons:
        x, y, z = face.center
        if chosen(x, z, -y):
            for loop in face.loop_indices:
                obj.data.uv_layers.active.data[loop].uv = (u, v)
    return obj


def decal(size, at, tone, turn=(0, 0, 0), mat="matte"):
    """One face, seen from +z: what is printed on a thing."""
    x, y = size[0] / 2, size[1] / 2
    return shape([(-x, -y, 0), (x, -y, 0), (x, y, 0), (-x, y, 0)], [[0, 1, 2, 3]], tone, at=at, turn=turn, mat=mat)


def cereal(size, tone, label, spot):
    w, h, d = size
    return [box(size, (0, h / 2, 0), tone, bevel=0.01),
            decal((w * 0.76, h * 0.42), (0, h * 0.62, d / 2 + LABEL_GAP), label),
            decal((w * 0.36, h * 0.24), (w * 0.08, h * 0.3, d / 2 + LABEL_GAP), spot)]


def can(size, label, rim="tile_cold_light"):
    w, h, _ = size
    r = w / 2
    made = turned(((r, 0), (r, h * 0.14), (r, h * 0.86), (r, h)), (0, 0, 0), rim, sides=8)
    return [retone(made, label, lambda x, y, z: h * 0.2 < y < h * 0.8)]


def bottle(size, tone, label, cap):
    w, h, _ = size
    r = w / 2
    made = turned(((r, 0), (r, h * 0.14), (r, h * 0.5), (r * 0.4, h * 0.76), (r * 0.44, h * 0.9), (r * 0.44, h)),
                  (0, 0, 0), tone, sides=7)
    retone(made, label, lambda x, y, z: h * 0.2 < y < h * 0.45)
    return [retone(made, cap, lambda x, y, z: y > h * 0.92)]


def jar(size, tone, label, lid):
    w, h, _ = size
    r = w / 2
    made = turned(((r, 0), (r, h * 0.2), (r, h * 0.58), (r * 0.84, h * 0.78), (r * 0.9, h * 0.8), (r * 0.9, h)),
                  (0, 0, 0), tone, sides=8)
    retone(made, label, lambda x, y, z: h * 0.25 < y < h * 0.5)
    return [retone(made, lid, lambda x, y, z: y > h * 0.79)]


def milk(size, tone, label):
    w, h, d = size
    half = w / 2
    made = slab([(-half, 0), (half, 0), (half, h * 0.72), (0.02, h), (-0.02, h), (-half, h * 0.72)], d, (0, 0, 0), tone)
    smooth_to(made, 30)
    return [made, decal((w * 0.8, h * 0.34), (0, h * 0.34, d / 2 + LABEL_GAP), label)]


def sack(size, tone, label):
    w, h, d = size
    made = turned(((0.84, 0), (1, 0.1), (1, 0.62), (0.9, 0.84), (0.66, 0.9), (0.76, 1)), (0, 0, 0), tone, sides=10,
                  scale=(w / 2, h, d / 2))
    return [made, decal((w * 0.5, h * 0.36), (0, h * 0.42, d / 2 + LABEL_GAP), label)]


def roll(size, tone):
    w, h, _ = size
    r = w / 2
    made = turned(((r, 0), (r, h), (r * 0.36, h), (r * 0.36, h * 0.5)), (0, 0, 0), tone, sides=10)
    return [retone(made, "wood_honey", lambda x, y, z: abs(x) + abs(z) < r * 0.5 and y > 0)]


def case(size, tone, tape, mark):
    w, h, d = size
    return [box(size, (0, h / 2, 0), tone, bevel=0.016),
            decal((w * 0.16, d), (0, h + LABEL_GAP, 0), tape, turn=(-90, 0, 0)),
            decal((w * 0.16, h * 0.3), (0, h * 0.85, d / 2 + LABEL_GAP), tape),
            decal((w * 0.34, h * 0.24), (w * 0.24, h * 0.3, d / 2 + LABEL_GAP), mark)]


def fruit(size, tone, top):
    w, h, _ = size
    made = ball(0.5, (0, 0, 0), tone, sides=8, rings=5)
    retone(made, top, lambda x, y, z: y > 0.4)
    return moved([made], frame((0, h / 2, 0)) @ Matrix.Diagonal((w, h, w, 1)))


def melon(size):
    w, h, _ = size
    made = ball(0.5, (0, 0, 0), "player_green", sides=12, rings=6)
    retone(made, "player_green_dark", lambda x, y, z: int(math.atan2(z, x) / math.tau * 12 + 12) % 2 == 0)
    return moved([made], frame((0, h / 2, 0), (0, 0, 70)) @ Matrix.Diagonal((h, w, h, 1)))


def gift(size, tone, ribbon):
    w, h, d = size
    band = w * 0.17
    parts = [box(size, (0, h / 2, 0), tone, bevel=0.012),
             box((band, h + 0.014, d + 0.014), (0, h / 2, 0), ribbon, bevel=0.0),
             box((w + 0.014, h + 0.014, band), (0, h / 2, 0), ribbon, bevel=0.0)]
    smooth_to(parts[1], 30)
    smooth_to(parts[2], 30)
    for side in (-1, 1):
        parts.append(ball(w * 0.16, (side * w * 0.14, h + w * 0.1, 0), ribbon, sides=6, rings=4, scale=(1.1, 0.75, 0.6),
                          turn=(0, 0, side * 28)))
    return parts


def potion(size, tone, cork="wood_honey"):
    w, h, _ = size
    r = w / 2
    made = turned(((r * 0.55, 0), (r, h * 0.2), (r * 0.94, h * 0.44), (r * 0.36, h * 0.66), (r * 0.36, h * 0.84),
                   (r * 0.5, h * 0.86), (r * 0.42, h)), (0, 0, 0), tone, sides=8)
    return [retone(made, cork, lambda x, y, z: y > h * 0.85)]


def candle(size, tone):
    w, h, _ = size
    return [turned(((w / 2, 0), (w / 2, h * 0.74), (w * 0.34, h * 0.78)), (0, 0, 0), tone, sides=8),
            turned(((w * 0.1, 0), (w * 0.16, h * 0.08), (0.004, h * 0.2)), (0, h * 0.78, 0), "amber_light", sides=6,
                   mat="emissive_warm")]


def plush(size):
    """The pigeon of the house, in felt."""
    w, h, _ = size
    parts = [ball(w * 0.5, (0, h * 0.34, 0), "indigo_light", sides=10, rings=7, scale=(1, 0.88, 0.9)),
             ball(w * 0.32, (0, h * 0.77, 0.02), "indigo_light", sides=10, rings=6),
             turned(((w * 0.1, 0), (0.005, w * 0.2)), (0, h * 0.74, w * 0.27), "amber", sides=6, turn=(90, 0, 0))]
    retone(parts[0], "cream", lambda x, y, z: z > w * 0.26 and abs(x) < w * 0.3)
    for side in (-1, 1):
        parts.append(ball(w * 0.075, (side * w * 0.16, h * 0.84, w * 0.27), "cream_light", sides=6, rings=4))
        parts.append(ball(w * 0.2, (side * w * 0.46, h * 0.36, 0), "indigo", sides=6, rings=4, scale=(0.4, 1.1, 1.0)))
    return parts


## Name: (width, height, depth), who makes it, and how many high it may be stacked.
CATALOGUE = {
    "cereal_red": ((0.25, 0.37, 0.1), lambda s: cereal(s, "red_promo", "cream_light", "yellow_market_light"), 1),
    "cereal_yellow": ((0.24, 0.35, 0.1), lambda s: cereal(s, "yellow_market", "red_promo", "cream_light"), 1),
    "cereal_mint": ((0.22, 0.33, 0.1), lambda s: cereal(s, "mint", "cream_light", "coral"), 1),
    "crackers": ((0.3, 0.16, 0.13), lambda s: cereal(s, "coral", "cream_light", "wood_honey"), 2),
    "can_red": ((0.15, 0.2, 0.15), lambda s: can(s, "red_promo"), 2),
    "can_green": ((0.15, 0.2, 0.15), lambda s: can(s, "player_green"), 2),
    "can_yellow": ((0.17, 0.16, 0.17), lambda s: can(s, "yellow_market"), 2),
    "can_big": ((0.27, 0.33, 0.27), lambda s: can(s, "red_promo", "yellow_market_light"), 1),
    "can_big_mint": ((0.27, 0.33, 0.27), lambda s: can(s, "mint_dark", "cream_light"), 1),
    "soda_red": ((0.14, 0.38, 0.14), lambda s: bottle(s, "red_promo_dark", "cream_light", "red_promo"), 1),
    "soda_orange": ((0.14, 0.38, 0.14), lambda s: bottle(s, "amber", "cream_light", "player_green"), 1),
    "soda_lime": ((0.14, 0.36, 0.14), lambda s: bottle(s, "acid_green", "indigo", "cream_light"), 1),
    "water": ((0.13, 0.36, 0.13), lambda s: bottle(s, "player_blue_light", "cream_light", "player_blue"), 1),
    "jam": ((0.15, 0.19, 0.15), lambda s: jar(s, "coral_dark", "cream_light", "gold_sky"), 2),
    "pickles": ((0.17, 0.25, 0.17), lambda s: jar(s, "acid_green_dark", "cream_light", "mint_dark"), 1),
    "milk": ((0.15, 0.32, 0.15), lambda s: milk(s, "cream_light", "player_blue_light"), 1),
    "juice": ((0.15, 0.32, 0.15), lambda s: milk(s, "amber", "cream_light"), 1),
    "chips_red": ((0.28, 0.35, 0.15), lambda s: sack(s, "red_promo", "yellow_market_light"), 1),
    "chips_mint": ((0.28, 0.35, 0.15), lambda s: sack(s, "mint", "cream_light"), 1),
    "flour": ((0.36, 0.42, 0.24), lambda s: sack(s, "cream_light", "player_blue"), 1),
    "rice": ((0.4, 0.42, 0.26), lambda s: sack(s, "cream_dark", "red_promo"), 1),
    "roll": ((0.2, 0.17, 0.2), lambda s: roll(s, "cream_light"), 2),
    "case": ((0.48, 0.34, 0.36), lambda s: case(s, "wood_honey_light", "cream", "red_promo"), 1),
    "case_big": ((0.72, 0.56, 0.7), lambda s: case(s, "terracotta_light", "cream", "indigo"), 1),
    "apple": ((0.18, 0.17, 0.18), lambda s: fruit(s, "red_promo", "wood_honey_dark"), 1),
    "orange": ((0.18, 0.18, 0.18), lambda s: fruit(s, "amber", "player_green"), 1),
    "lemon": ((0.17, 0.15, 0.17), lambda s: fruit(s, "yellow_market_light", "acid_green"), 1),
    "melon": ((0.36, 0.31, 0.36), melon, 1),
    "gift_red": ((0.3, 0.26, 0.28), lambda s: gift(s, "red_promo", "gold_sky_light"), 1),
    "gift_indigo": ((0.26, 0.34, 0.26), lambda s: gift(s, "indigo", "coral_light"), 1),
    "gift_cream": ((0.36, 0.18, 0.28), lambda s: gift(s, "cream_light", "mint_dark"), 1),
    "potion_violet": ((0.19, 0.28, 0.19), lambda s: potion(s, "indigo_light"), 1),
    "potion_green": ((0.19, 0.28, 0.19), lambda s: potion(s, "acid_green"), 1),
    "potion_coral": ((0.17, 0.25, 0.17), lambda s: potion(s, "coral"), 1),
    "candle_cream": ((0.11, 0.26, 0.11), lambda s: candle(s, "cream_light"), 1),
    "candle_coral": ((0.13, 0.2, 0.13), lambda s: candle(s, "coral_light"), 1),
    "plush": ((0.34, 0.4, 0.34), plush, 1),
}


class Stock:
    """The goods of one room. made has every copy, for the mesh they end up in."""

    def __init__(self, rng):
        self.rng = rng
        self.made = []
        self._first = {}

    def put(self, name, where):
        """A copy of the good, its foot taken by where from the origin."""
        if name not in self._first:
            size, make, _ = CATALOGUE[name]
            first = mesh_kit.join_objects(moved(make(size), Matrix.Identity(4)), name)
            bpy.context.scene.collection.objects.unlink(first)
            self._first[name] = first
        copy = bpy.data.objects.new(name, self._first[name].data.copy())
        bpy.context.scene.collection.objects.link(copy)
        self.made += moved([copy], where)

    def scatter(self, name, at, turn=(0, 0, 0)):
        self.put(name, frame(at, turn))

    def row(self, names, where, length, clear, full=0.7, fallen=0.1, least_y=None):
        """Goods side by side along x, looking to +z, in groups of the same one with gaps where
        somebody already took theirs. clear is the height up to the next shelf."""
        fits = [name for name in names if CATALOGUE[name][0][1] <= clear]
        x = self.rng.uniform(0.02, 0.2)
        while fits and x < length:
            if self.rng.random() > full:
                x += self.rng.uniform(0.25, 0.7)
                continue
            name = self.rng.choice(fits)
            (wide, high, _), _, most = CATALOGUE[name]
            for _ in range(self.rng.randint(2, 5 if wide < 0.2 else 3)):
                if x + wide > length:
                    break
                back = self.rng.uniform(-0.03, 0.0)
                lies = self.rng.random() < fallen and high < 0.4 and x + high < length
                spot = where @ frame((x + (high if lies else wide) / 2 - length / 2, 0, back),
                                     (0, self.rng.uniform(-9, 9), 0))
                if lies:
                    spot = spot @ frame((high / 2, wide / 2, 0), (0, 0, 90))
                if least_y is None or spot.translation.y > least_y:
                    for level in range(1 if lies or most * high > clear else self.rng.randint(1, most)):
                        self.put(name, spot @ frame((0, level * (high + 0.002), 0), (0, level * 11, 0)))
                x += (high if lies else wide) + SPACE_BETWEEN


def plate(size, corner, depth, at, tone, turn=(0, 0, 0), bevel=0.02):
    """An upright panel with round corners, standing on at."""
    return slab([(x, y + size[1] / 2) for x, y in rounded(*size, corner)], depth, at, tone, bevel=bevel, turn=turn)
