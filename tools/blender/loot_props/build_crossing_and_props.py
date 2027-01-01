"""Builders for the 4 Aerial Crossing Props (GDD §4.3) and 2 Diegetic Lore Props."""

import math

import bmesh
from mathutils import Euler, Matrix, Vector

from common import (
    MAT_EMISSIVE,
    MAT_GLASS,
    MAT_MATTE,
    MAT_METAL,
    ToyBuilder,
    export_objects_glb,
)
from build_tier_tags import add_prism
from wear import LootModel, add_crack, add_spring, add_tape, at


def _ring_point(radius, angle, y=0.0):
    """A point on a hoop around the Y axis, the way a broom flies through it."""
    return (math.cos(angle) * radius, y, math.sin(angle) * radius)


def build_crossing_wind_ring(mats):
    """Wind ring, 6.7 m wide, centered on its own axis (+Y) and the same from both sides.

    Two objects, because the game joins Frame to the scenery and recolors Light, which says
    whether the ring is the next one, and turns it. So Light has one material only.
    """
    hoop = (math.pi / 2, 0, 0)
    frame = ToyBuilder("Frame")
    frame.add_torus(2.95, 0.19, "indigo_base", rot=hoop, major_segs=48, minor_segs=10)
    frame.add_torus(3.14, 0.055, "cream_base", rot=hoop, major_segs=48, minor_segs=5)
    for turn in range(8):
        angle = turn * math.pi / 4
        # Rope-bound collars, with a feather fin on every other one.
        along = (0, -angle, 0)
        frame.add_cylinder(0.245, 0.34, "cream_light", pos=_ring_point(2.95, angle), rot=along,
                           segs=12, bevel=0.05, bevel_segs=1)
        frame.add_cylinder(0.265, 0.12, "amber_base", pos=_ring_point(2.95, angle), rot=along,
                           segs=14, bevel=0.03, bevel_segs=1)
        if turn % 2 == 0:
            for tilt, size in ((0.0, 0.25), (0.6, 0.2), (-0.6, 0.2)):
                root = Vector(_ring_point(3.1, angle))
                way = Vector(_ring_point(1.0, angle + tilt))
                tip = root + way * size
                frame.add_tube_path([root, root.lerp(tip, 0.55), tip], [0.05, 0.075, 0.015],
                                    "mint_base", segs=6)

    light = ToyBuilder("Light")
    light.add_torus(2.72, 0.13, "amber_light", rot=hoop, major_segs=48, minor_segs=8,
                    mat_idx=MAT_EMISSIVE)
    for turn in range(6):
        # A swirl of wind curling in from the hoop: fat where it leaves it, and a point inside.
        steps = [step / 7.0 for step in range(8)]
        light.add_tube_path(
            [_ring_point(2.68 - 0.8 * t ** 1.6, turn * math.pi / 3 + 0.8 * t) for t in steps],
            [0.015 + 0.14 * math.sin(math.pi * (0.12 + 0.88 * t) ** 0.75) for t in steps], "amber_light",
            segs=8, mat_idx=MAT_EMISSIVE)
    return export_objects_glb(
        "crossing_wind_ring.glb", [frame.to_object(mats), light.to_object(mats)], expect_z0=False)


def build_crossing_balloon_chest(mats):
    """Supply chest with a ring for the winch, under a striped balloon (base Z=0, facing +Y).

    The balloon stays behind when the winch takes the chest, and the chest shows its damage as
    any loot does (wear.py). Every look keeps the ring where the hook grabs it.
    """
    item = LootModel("crossing_balloon_chest")
    b = item.body
    b.add_box((0.68, 0.46, 0.22), "wood_dark", pos=(0, 0, 0.125), bevel=0.0)

    def plank(part, row, left=-0.36, right=0.36, rot=(0, 0, 0), drop=0.0):
        part.add_box((right - left, 0.5, 0.108), "wood_base", pos=((left + right) / 2, 0, 0.06 + row * 0.118 - drop),
                     rot=rot, bevel=0.02, segments=1)

    def strap(part, x, lid=True):
        part.add_box((0.08, 0.53, 0.38), "gold_base", pos=(x, 0, 0.19), bevel=0.012, segments=1)
        if lid:
            part.add_box((0.085, 0.56, 0.18), "gold_base", pos=(x, 0, 0.44), bevel=0.02, segments=1, taper_top=(0.88, 0.8))
        for z in (0.07, 0.3, 0.42)[:3 if lid else 2]:
            part.add_sphere(0.02, "gold_light", pos=(x, 0.268 if z < 0.4 else 0.276, z), u_segs=6, v_segs=4)

    def lock(part, pos=(0, 0.262, 0.35), rot=(0, 0, 0)):
        place = part._xform(pos, rot)
        part.add_box((0.16, 0.05, 0.18), "gold_light", pos=pos, rot=rot, bevel=0.02, mat_idx=MAT_METAL)
        part.add_cylinder(0.026, 0.02, "indigo_dark", pos=place @ at(0, 0.027, 0.015), rot=(rot[0] + math.pi / 2, rot[1], rot[2]), segs=10, bevel=0.003)
        part.add_box((0.022, 0.02, 0.055), "indigo_dark", pos=place @ at(0, 0.027, -0.015), rot=rot, bevel=0.003, segments=1)

    def splinters(part, x, z, height, way, color="wood_base"):
        """The torn end of a board, whose points look along X."""
        teeth = ((-0.5, -0.5), (-0.5, 0.5), (0.35, 0.5), (0.0, 0.2), (0.9, 0.1), (0.1, -0.15), (0.5, -0.5))
        for y in (-0.16, 0.16):
            add_prism(part, [(x + way * tx * 0.1, z + tz * height) for tx, tz in teeth], y + 0.09, y - 0.09, color)

    # Only the lock and the rings that a hook grabs are metal.
    plank(b, 0)
    strap(b, -0.25, lid=False)
    b.add_box((0.16, 0.16, 0.055), "gold_base", pos=(0, 0, 0.535), bevel=0.015, mat_idx=MAT_METAL)
    b.add_torus(0.115, 0.03, "gold_light", pos=(0, 0.0, 0.66), rot=(math.pi / 2, 0, 0), major_segs=16, minor_segs=6, mat_idx=MAT_METAL)

    whole = item.whole
    for row in (1, 2):
        plank(whole, row)
    whole.add_box((0.76, 0.54, 0.16), "wood_light", pos=(0, 0, 0.44), bevel=0.045, taper_top=(0.88, 0.8))
    for x in (-0.25, 0.25):
        whole.add_box((0.085, 0.56, 0.18), "gold_base", pos=(x, 0, 0.44), bevel=0.02, segments=1, taper_top=(0.88, 0.8))
        whole.add_sphere(0.02, "gold_light", pos=(x, 0.276, 0.42), u_segs=6, v_segs=4)
    strap(whole, 0.25, lid=False)
    lock(whole)

    # Worn: the lid no longer shuts on the cloth inside, a board is broken and a strap is torn.
    worn = item.worn
    plank(worn, 1)
    worn.add_box((0.68, 0.46, 0.11), "wood_dark", pos=(0, 0, 0.29), bevel=0.0)
    plank(worn, 2, -0.36, 0.06)
    splinters(worn, 0.08, 0.296, 0.1, 1)
    plank(worn, 2, 0.17, 0.36, rot=(0, 0.3, 0), drop=0.02)
    worn.add_box((0.76, 0.54, 0.15), "wood_light", pos=(0.01, -0.01, 0.455), rot=(0.05, -0.05, 0.03), bevel=0.045, taper_top=(0.88, 0.8))
    worn.add_box((0.085, 0.56, 0.17), "gold_base", pos=(-0.25, -0.01, 0.448), rot=(0.05, -0.05, 0.03), bevel=0.02, segments=1, taper_top=(0.88, 0.8))
    strap(worn, 0.25, lid=False)
    worn.add_tube_path([(0.25, 0.26, 0.36), (0.25, 0.30, 0.43), (0.26, 0.37, 0.45), (0.27, 0.40, 0.40)], [0.04, 0.036, 0.03, 0.022], "gold_base", segs=6)
    worn.add_sphere(0.1, "promo_red_base", pos=(0.14, 0.24, 0.362), scale=(1, 0.55, 0.45), u_segs=10, v_segs=6)
    lock(worn, (-0.02, 0.272, 0.315), (0.1, 0.45, 0))
    add_tape(worn, 0.2, (-0.06, 0.256, 0.17), (0, 0.5, 0), 0.06)
    add_crack(worn, [(-0.15, 0.268, 0.42), (-0.11, 0.262, 0.445), (-0.15, 0.252, 0.47), (-0.11, 0.238, 0.50)], 0.014)

    # Scrap: what is left of the lid holds the ring, and the rest is open and empty.
    scrap = item.scrap
    plank(scrap, 1, -0.36, 0.02)
    splinters(scrap, 0.05, 0.178, 0.1, 1)
    plank(scrap, 2, -0.36, -0.1)
    splinters(scrap, -0.07, 0.296, 0.1, 1)
    scrap.add_box((0.05, 0.5, 0.15), "wood_base", pos=(0.335, 0, 0.19), rot=(0, 0.35, 0), bevel=0.015, segments=1)
    scrap.add_box((0.44, 0.52, 0.13), "wood_light", pos=(-0.13, -0.01, 0.44), rot=(0, 0.1, 0), bevel=0.04, segments=1, taper_top=(0.9, 0.8))
    splinters(scrap, 0.1, 0.42, 0.11, 1, "wood_light")
    scrap.add_box((0.085, 0.55, 0.15), "gold_base", pos=(-0.25, -0.01, 0.455), rot=(0, 0.1, 0), bevel=0.02, segments=1, taper_top=(0.9, 0.8))
    scrap.add_box((0.3, 0.06, 0.45), "wood_light", pos=(0.2, -0.23, 0.33), rot=(0.25, 0.5, 0), bevel=0.015, segments=1)
    for y, far in ((0.24, 0.06), (-0.24, 0.02)):
        scrap.add_tube_path([(0.25, y, 0.05), (0.26, y * 1.08, 0.2), (0.3 + far, y * 1.1, 0.3), (0.36 + far * 0.4, y * 1.0, 0.24)], [0.036, 0.034, 0.028, 0.02], "gold_base", segs=6)
    lock(scrap, (0.12, 0.28, 0.125), (-0.15, 0.9, 0))
    add_spring(scrap, (0.12, 0.05, 0.22), (0.2, 0.1, 0.42), 0.03)

    balloon = item.part("Balloon")
    # Plump gores: each stripe swells between two seams.
    gores, steps = 10, 3
    balloon.add_striped_lathe(
        [(0.16, 1.40), (0.27, 1.47), (0.41, 1.59), (0.52, 1.75), (0.585, 1.93), (0.6, 2.1),
         (0.56, 2.26), (0.45, 2.40), (0.29, 2.49), (0.1, 2.525)],
        ["promo_red_base"] * steps + ["cream_light"] * steps, segs=gores * steps)
    for v in balloon.bm.verts:
        across = math.atan2(v.co.y, v.co.x) * gores / (2.0 * math.pi) % 1.0
        swell = 0.93 + 0.07 * math.sin(math.pi * across) ** 0.6
        v.co.x *= swell
        v.co.y *= swell
    balloon.add_sphere(0.11, "yellow_base", pos=(0, 0, 2.525), scale=(1, 1, 0.36), u_segs=14, v_segs=6)

    # The burner lights the skirt: a chest in the sky shows from far, even at dusk.
    balloon.add_lathe([(0.11, 1.28), (0.2, 1.31), (0.175, 1.42)], "amber_light", segs=16,
                      mat_idx=MAT_EMISSIVE, cap_top=False)
    balloon.add_torus(0.2, 0.022, "yellow_dark", pos=(0, 0, 1.31), major_segs=16, minor_segs=4)
    balloon.add_sphere(0.07, "amber_light", pos=(0, 0, 1.19), scale=(1, 1, 1.35), u_segs=8, v_segs=6, mat_idx=MAT_EMISSIVE)
    balloon.add_cylinder(0.075, 0.07, "indigo_base", pos=(0, 0, 1.08), segs=12, bevel=0.015, bevel_segs=1)

    # A garland of little flags around its belly.
    flags = 20
    for flag in range(flags):
        angle = flag * 2.0 * math.pi / flags
        color = ("yellow_base", "mint_base")[flag % 2]
        balloon.add_cylinder(0.075, 0.13, color, radius2=0.01, segs=3, bevel=0.0,
                             pos=(math.cos(angle) * 0.6, math.sin(angle) * 0.6, 1.93),
                             rot=(math.pi, 0, angle))
    balloon.add_torus(0.592, 0.022, "yellow_base", pos=(0, 0, 2.0), major_segs=24, minor_segs=4)

    # Four ropes from the belly to the corners of the chest, tied halfway.
    for cx in (-0.30, 0.30):
        for cy in (-0.21, 0.21):
            away = Vector((cx, cy, 0)).normalized()
            balloon.add_tube_path(
                [(cx, cy, 0.48), (cx * 0.62, cy * 0.62, 0.84), (cx * 0.42, cy * 0.42, 1.14),
                 away * 0.24 + Vector((0, 0, 1.33)), away * 0.47 + Vector((0, 0, 1.62))],
                0.017, "cream_dark", segs=6)
            balloon.add_sphere(0.034, "cream_dark", pos=(cx, cy, 0.5), u_segs=6, v_segs=4)
    balloon.add_torus(0.155, 0.02, "cream_dark", pos=(0, 0, 1.14), major_segs=12, minor_segs=4)
    return item.export(mats)


# DebrisField makes the box that a broom hits out of the bounds of this model, and the crossing
# keeps it that far from the way, so a new look has to fill the same ones.
DEBRIS_LOW = Vector((-0.933, -0.679, 0.0))
DEBRIS_HIGH = Vector((1.010, 0.720, 2.2))


def _fill_bounds(b, low, high):
    """Stretch everything built so far to touch these bounds."""
    for axis in range(3):
        places = [v.co[axis] for v in b.bm.verts]
        lowest, highest = min(places), max(places)
        for v in b.bm.verts:
            v.co[axis] = low[axis] + (v.co[axis] - lowest) / (highest - lowest) * (high[axis] - low[axis])


def build_crossing_floating_debris(mats):
    """A torn piece of the car park that turns in the air (base Z=0).

    It shows another thing from each side: the broken sign, the cart, the cone and the roots.
    """
    b = ToyBuilder("crossing_floating_debris")

    # Asphalt on grey rubble: the rocks of the scenery, which nothing can hit, are orange.
    b.add_cylinder(0.84, 0.13, "indigo_dark", pos=(0, 0, 0.98), rot=(0.05, -0.04, 0.2), segs=9, bevel=0.035, radius2=0.8)
    b.add_cylinder(0.66, 0.2, "cold_tile_base", pos=(0, 0, 0.83), rot=(0.03, -0.02, 0.5), segs=10, bevel=0.05, radius2=0.8)
    b.add_cylinder(0.4, 0.36, "cold_tile_dark", pos=(0.02, 0, 0.58), rot=(0, 0.04, 0.1), segs=9, bevel=0.06, radius2=0.66)
    b.add_cylinder(0.13, 0.42, "cold_tile_dark", pos=(0.05, 0.02, 0.24), rot=(0.05, 0.1, 0.4), segs=8, bevel=0.05, radius2=0.38)
    for x, y, z, size, turn in ((0.56, 0.3, 0.68, 0.22, 0.4), (-0.52, 0.34, 0.62, 0.25, 1.1),
                                (-0.4, -0.42, 0.66, 0.24, 2.0), (0.44, -0.4, 0.58, 0.2, 0.8),
                                (0.24, 0.24, 0.3, 0.16, 1.7), (-0.16, -0.18, 0.26, 0.15, 0.2)):
        b.add_box((size * 1.5, size * 1.3, size * 1.2), "cold_tile_light", pos=(x, y, z),
                  rot=(0.3, 0.35, turn), bevel=size * 0.32, segments=2)
    # Painted line of a parking space and its wheel stop.
    b.add_box((0.09, 1.1, 0.03), "cream_light", pos=(-0.2, 0, 1.045), rot=(0.05, -0.04, 0.35), bevel=0.01, segments=1)
    b.add_box((0.46, 0.13, 0.1), "yellow_base", pos=(0.44, -0.42, 1.09), rot=(0.05, -0.04, 0.5), bevel=0.03)
    for x, y, size in ((-0.62, 0.3, 0.17), (0.62, -0.02, 0.14), (-0.06, -0.66, 0.13)):
        b.add_sphere(size, "mint_base", pos=(x, y, 1.02), scale=(1, 1, 0.5), u_segs=10, v_segs=6)

    # Front (+Y): the shop sign, snapped off its posts, its arrow still lit.
    sign = Matrix.Translation((0.2, 0.12, 1.66)) @ Euler((-0.12, 0.2, -0.1)).to_matrix().to_4x4()
    turn = tuple(sign.to_euler())
    for px in (-0.3, 0.3):
        b.add_tube_path([(0.2 + px * 0.9, 0.0, 0.98), (0.2 + px * 1.05, 0.02, 1.2), sign @ Vector((px, -0.03, 0))],
                        0.05, "cold_tile_light", segs=8)
    b.add_box((1.2, 0.15, 0.66), "yellow_base", pos=sign @ Vector((0, 0, 0)), rot=turn, bevel=0.06, segments=3)
    for side in (1, -1):
        b.add_box((1.02, 0.03, 0.48), "promo_red_base", pos=sign @ Vector((0, side * 0.075, 0)), rot=turn, bevel=0.012, segments=1)
        b.add_box((0.46, 0.05, 0.13), "amber_light", pos=sign @ Vector((-0.12, side * 0.09, 0)), rot=turn, bevel=0.02, segments=1, mat_idx=MAT_EMISSIVE)
        for up in (1, -1):
            tilted = sign.to_3x3() @ Euler((0, up * 0.78, 0)).to_matrix()
            b.add_box((0.32, 0.05, 0.12), "amber_light", pos=sign @ Vector((0.17, side * 0.09, up * 0.075)),
                      rot=tuple(tilted.to_euler()), bevel=0.02, segments=1, mat_idx=MAT_EMISSIVE)
    b.add_box((0.3, 0.13, 0.22), "yellow_dark", pos=(0.84, 0.16, 1.24), rot=(-0.3, 0.7, -0.3), bevel=0.04)

    # Back (-Y): a shopping cart on its nose.
    cart = Matrix.Translation((-0.18, -0.36, 1.26)) @ Euler((0.5, 0.25, 0.3)).to_matrix().to_4x4()
    low = [Vector(p) for p in ((-0.2, -0.13, -0.14), (0.2, -0.13, -0.14), (0.2, 0.13, -0.14), (-0.2, 0.13, -0.14))]
    top = [Vector(p) for p in ((-0.27, -0.18, 0.15), (0.3, -0.18, 0.15), (0.3, 0.18, 0.15), (-0.27, 0.18, 0.15))]
    for corner in range(4):
        after = (corner + 1) % 4
        for ends in ((low[corner], low[after]), (top[corner], top[after])):
            b.add_tube_path([cart @ ends[0], cart @ ends[1]], 0.022, "cold_tile_light", segs=6)
        for share in (0.0, 0.33, 0.67):
            b.add_tube_path([cart @ low[corner].lerp(low[after], share), cart @ top[corner].lerp(top[after], share)],
                            0.016, "cold_tile_light", segs=5)
    b.add_tube_path([cart @ Vector((-0.36, y, 0.24)) for y in (-0.18, 0.18)], 0.035, "coral_base", segs=8)
    for wx in (-0.2, 0.2):
        for wy in (-0.13, 0.13):
            b.add_cylinder(0.06, 0.05, "indigo_dark", pos=cart @ Vector((wx, wy, -0.22)),
                           rot=tuple((cart.to_3x3() @ Euler((math.pi / 2, 0, 0)).to_matrix()).to_euler()),
                           segs=10, bevel=0.015, bevel_segs=1)

    # A traffic cone that held on.
    cone = Vector((-0.56, 0.22, 1.05))
    lean = (0.12, -0.16, 0.3)
    up = Euler(lean).to_matrix() @ Vector((0, 0, 1))
    b.add_box((0.34, 0.34, 0.05), "coral_dark", pos=cone, rot=lean, bevel=0.018, segments=1)
    b.add_cylinder(0.13, 0.44, "coral_base", pos=cone + up * 0.23, rot=lean, segs=14, radius2=0.035, bevel=0.015, bevel_segs=1)
    b.add_cylinder(0.105, 0.1, "cream_light", pos=cone + up * 0.22, rot=lean, segs=14, radius2=0.082, bevel=0.0)

    # Roots and a broken pipe under it.
    for points in (((0.3, 0.1, 0.62), (0.52, 0.16, 0.44), (0.5, 0.24, 0.2)),
                   ((-0.3, 0.0, 0.58), (-0.5, -0.06, 0.4), (-0.44, -0.16, 0.14)),
                   ((0.06, -0.24, 0.5), (0.14, -0.42, 0.34), (0.06, -0.46, 0.12))):
        b.add_tube_path(points, [0.05, 0.035, 0.01], "wood_dark", segs=6)
    b.add_cylinder(0.075, 0.4, "cold_tile_base", pos=(-0.62, -0.12, 0.72), rot=(0, 1.3, 0.2), segs=10, bevel=0.012, bevel_segs=1)
    b.add_cylinder(0.055, 0.41, "indigo_dark", pos=(-0.62, -0.12, 0.72), rot=(0, 1.3, 0.2), segs=10, bevel=0.0)

    _fill_bounds(b, DEBRIS_LOW, DEBRIS_HIGH)
    return b.build_and_export("crossing_floating_debris.glb", mats)


def build_crossing_gust_cloud(mats):
    """The wind spirit that blows the gusts, towards +Y; its origin is the middle of its head.

    Brooms come from its side, so cheeks, lips and eyes stand out of its profile. Two objects,
    because the game opens Mouth. The cheeks are lit: how much is the game's to say (Gust).
    """
    b = ToyBuilder("Body")
    puffs = []
    for x, y, z, size, color, segs in (
            (0.0, 0.0, 0.2, 1.5, "cream_light", 24), (0.0, -0.55, 1.3, 0.95, "cream_light", 16),
            (-0.95, -0.45, 1.0, 0.8, "cream_light", 14), (0.95, -0.45, 1.0, 0.8, "cream_light", 14),
            (-1.25, -1.1, 0.1, 0.95, "cream_light", 14), (1.25, -1.1, 0.1, 0.95, "cream_light", 14),
            (0.0, -1.75, 0.9, 1.15, "cream_light", 16), (-0.75, -2.35, 0.35, 0.85, "cream_light", 14),
            (0.75, -2.45, 0.3, 0.85, "cream_light", 14), (0.0, -3.1, 0.3, 0.75, "cream_light", 14),
            (-0.6, -0.55, -0.95, 0.75, "indigo_light", 14), (0.65, -0.7, -0.95, 0.72, "indigo_light", 14),
            (0.0, -1.55, -0.75, 0.95, "indigo_light", 14), (0.0, -2.6, -0.4, 0.7, "indigo_light", 12)):
        b.add_sphere(size, color, pos=(x, y, z), u_segs=segs, v_segs=segs // 2 + 1)
        puffs.append((Vector((x, y, z)), size))
    # What one puff hides inside another is never seen.
    buried = [face for face in b.bm.faces if any(
        all((v.co - middle).length < size - 0.02 for v in face.verts) for middle, size in puffs)]
    bmesh.ops.delete(b.bm, geom=buried, context="FACES")
    # The tail curls up, as the wind it is made of.
    curl = [(0.0, -3.0, 0.15)]
    for step in range(20):
        t = step / 19.0
        angle = math.pi * (-0.5 + 2.1 * t)
        reach = 1.05 - 0.85 * t
        curl.append((0.0, -3.7 - math.cos(angle) * reach, 1.0 + math.sin(angle) * reach))
    b.add_tube_path(curl, [0.36 - 0.26 * i / 20.0 for i in range(21)], "cream_light", segs=8)

    for side in (-1, 1):
        # Cheeks as round as apples, seen whole from the side.
        b.add_sphere(0.62, "coral_base", pos=(side * 1.02, 0.78, -0.12), scale=(0.9, 0.95, 0.92),
                     u_segs=18, v_segs=12, mat_idx=MAT_EMISSIVE)
        b.add_sphere(0.24, "indigo_dark", pos=(side * 0.66, 1.16, 0.74), scale=(0.75, 0.55, 1.25), rot=(0, 0, -side * 0.45), u_segs=14, v_segs=10)
        b.add_sphere(0.075, "cream_light", pos=(side * 0.66, 1.3, 0.88), u_segs=8, v_segs=6)
        b.add_tube_path([(side * 0.28, 1.2, 1.12), (side * 0.66, 1.16, 1.3), (side * 1.1, 0.85, 1.52)],
                        [0.07, 0.12, 0.05], "indigo_dark", segs=8)

    mouth = ToyBuilder("Mouth")
    lips = (math.pi / 2, 0, 0)
    mouth.add_torus(0.42, 0.18, "coral_base", pos=(0, 0.1, 0), rot=lips, major_segs=20, minor_segs=10)
    mouth.add_torus(0.5, 0.17, "coral_light", pos=(0, -0.08, 0), rot=lips, major_segs=20, minor_segs=8)
    mouth.add_sphere(0.42, "indigo_dark", pos=(0, 0.0, 0), scale=(1, 0.3, 1), u_segs=16, v_segs=8)
    return export_objects_glb(
        "crossing_gust_cloud.glb", [b.to_object(mats), mouth.to_object(mats, origin=(0, 1.55, -0.15))],
        expect_z0=False)


def build_radio_fenda(mats):
    """Alto-falante Rádio Fenda FM — retro tabletop speaker + glowing FM dial + rift crystal."""
    b = ToyBuilder("prop_radio_fenda")

    # 4 brass feet at Z=0
    for fx in (-0.17, 0.17):
        for fy in (-0.11, 0.11):
            b.add_cylinder(0.024, 0.03, "gold_light", pos=(fx, fy, 0.015), segs=10, bevel=0.006, mat_idx=MAT_METAL)

    # Main rounded retro-mint cabinet
    b.add_box((0.42, 0.28, 0.36), "mint_base", pos=(0, 0, 0.205), bevel=0.036, segments=3)
    for sx in (-0.215, 0.215):
        b.add_box((0.032, 0.25, 0.31), "wood_base", pos=(sx, 0, 0.205), bevel=0.012)

    # Top carry handle arch
    handle_pts = [
        (-0.14, 0.0, 0.38),
        (-0.14, 0.0, 0.445),
        (0.14, 0.0, 0.445),
        (0.14, 0.0, 0.38),
    ]
    b.add_tube_path(handle_pts, 0.016, "gold_base", segs=8, mat_idx=MAT_METAL)

    # Big circular speaker grille facing +Y
    b.add_cylinder(0.115, 0.03, "gold_light", pos=(-0.055, 0.138, 0.185), rot=(math.pi / 2, 0, 0), segs=20, bevel=0.008, mat_idx=MAT_METAL)
    b.add_cylinder(0.098, 0.034, "cold_tile_dark", pos=(-0.055, 0.142, 0.185), rot=(math.pi / 2, 0, 0), segs=20, bevel=0.005)
    b.add_cylinder(0.058, 0.038, "cold_tile_base", pos=(-0.055, 0.145, 0.185), rot=(math.pi / 2, 0, 0), segs=16, bevel=0.006)
    b.add_sphere(0.030, "gold_base", pos=(-0.055, 0.155, 0.185), scale=(1, 0.6, 1), u_segs=12, v_segs=8, mat_idx=MAT_METAL)

    # Illuminated FM tuner dial window at top (+Y)
    b.add_box((0.26, 0.025, 0.068), "cold_tile_dark", pos=(0.0, 0.138, 0.325), bevel=0.006)
    b.add_box((0.23, 0.016, 0.044), "amber_light", pos=(0.0, 0.148, 0.325), bevel=0.004, mat_idx=MAT_EMISSIVE)
    b.add_box((0.012, 0.018, 0.048), "promo_red_base", pos=(0.035, 0.154, 0.325), bevel=0.002)

    # Two chunky rotary knobs on right side (+Y)
    for kz, col in ((0.225, "cream_light"), (0.140, "coral_base")):
        b.add_cylinder(0.028, 0.035, col, pos=(0.13, 0.150, kz), rot=(math.pi / 2, 0, 0), segs=14, bevel=0.006)

    # Telescoping chrome antenna angled up from -X rear
    b.add_cylinder(0.010, 0.28, "cold_tile_light", pos=(-0.15, -0.09, 0.49), rot=(0.15, -0.22, 0), segs=8, bevel=0.003, mat_idx=MAT_METAL)
    b.add_sphere(0.018, "promo_red_base", pos=(-0.18, -0.11, 0.625), u_segs=10, v_segs=8)

    # Arcane Rift ("Fenda") crystal cluster sprouting from top-right corner
    b.add_cylinder(0.026, 0.14, "indigo_light", pos=(0.16, -0.03, 0.41), rot=(0.2, 0.3, 0), segs=6, radius2=0.004, bevel=0.0, mat_idx=MAT_EMISSIVE)
    b.add_cylinder(0.018, 0.09, "indigo_light", pos=(0.19, 0.01, 0.39), rot=(-0.25, 0.45, 0), segs=6, radius2=0.003, bevel=0.0, mat_idx=MAT_EMISSIVE)

    return b.build_and_export("prop_radio_fenda.glb", mats)


def build_shopping_cart(mats):
    """Carrinho de supermercado Stylized Toy — swivel caster forks, wire basket, child seat, bumper & lock box."""
    b = ToyBuilder("prop_shopping_cart")

    # 4 chunky swivel caster wheels resting at Z=0 with angled metal caster forks & hubcaps
    wheel_r = 0.065
    for wx in (-0.31, 0.31):
        for wy in (-0.44, 0.44):
            b.add_cylinder(wheel_r, 0.042, "cold_tile_dark", pos=(wx, wy, wheel_r), rot=(0, math.pi / 2, 0), segs=14, bevel=0.008, bevel_segs=1)
            b.add_cylinder(0.030, 0.048, "cold_tile_light", pos=(wx, wy, wheel_r), rot=(0, math.pi / 2, 0), segs=10, bevel=0.004, bevel_segs=1, mat_idx=MAT_METAL)
            # Angled U-fork arms & swivel plate
            b.add_box((0.062, 0.048, 0.08), "cold_tile_light", pos=(wx, wy - 0.01, 0.115), rot=(0.22, 0, 0), bevel=0.006, segments=1, mat_idx=MAT_METAL)
            b.add_cylinder(0.038, 0.022, "cold_tile_base", pos=(wx, wy, 0.16), segs=10, bevel=0.004, bevel_segs=1, mat_idx=MAT_METAL)

    # Lower tubular U-frame chassis (Z=0.18) + bottom tray bars
    chassis_pts = [
        (-0.32, -0.46, 0.18),
        (-0.32, 0.48, 0.18),
        (0.32, 0.48, 0.18),
        (0.32, -0.46, 0.18),
    ]
    b.add_tube_path(chassis_pts, 0.022, "cold_tile_light", segs=8, mat_idx=MAT_METAL)
    for cy in (-0.32, -0.10, 0.12, 0.34):
        b.add_tube_path([(-0.32, cy, 0.18), (0.32, cy, 0.18)], 0.015, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    # Front lower bumper cap
    b.add_box((0.68, 0.06, 0.05), "promo_red_base", pos=(0, 0.49, 0.18), bevel=0.012, segments=1)

    # Rear angled uprights rising from chassis to basket & push handle
    for sx in (-0.32, 0.32):
        upright_pts = [
            (sx, -0.44, 0.18),
            (sx * 1.05, -0.50, 0.52),
            (sx * 1.15, -0.60, 1.00),
        ]
        b.add_tube_path(upright_pts, 0.022, "cold_tile_light", segs=8, mat_idx=MAT_METAL)
    for sx in (-0.28, 0.28):
        b.add_tube_path([(sx, 0.28, 0.18), (sx, 0.36, 0.52)], 0.020, "cold_tile_light", segs=8, mat_idx=MAT_METAL)

    # Tapered chunky basket horizontal hoops (3 tiers, nose at +Y)
    tiers = [
        (0.33, 0.46, 0.52),
        (0.36, 0.51, 0.72),
        (0.40, 0.57, 0.92),
    ]
    for hw, hl, hz in tiers:
        y_back = -0.48 - (hz - 0.52) * 0.18
        y_front = y_back + hl * 2.0
        hoop = [
            (-hw, y_back, hz),
            (-hw * 0.92, y_front, hz),
            (hw * 0.92, y_front, hz),
            (hw, y_back, hz),
            (-hw, y_back, hz),
        ]
        b.add_tube_path(hoop, 0.018 if hz < 0.9 else 0.024, "cold_tile_light", segs=8, mat_idx=MAT_METAL)

    # Vertical side & front ribs on basket
    for frac in (-0.75, -0.25, 0.25, 0.75):
        y0 = 0.0 + frac * 0.44
        y1 = -0.02 + frac * 0.52
        for side in (-1, 1):
            b.add_tube_path(
                [(side * 0.33, y0, 0.52), (side * 0.40, y1, 0.92)],
                0.012,
                "cold_tile_light",
                segs=6,
                mat_idx=MAT_METAL,
            )
    for gx in (-0.24, -0.12, 0.0, 0.12, 0.24):
        b.add_tube_path([(gx, -0.46, 0.52), (gx * 0.9, 0.42, 0.52)], 0.011, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    for gy in (-0.30, -0.06, 0.18):
        b.add_tube_path([(-0.32, gy, 0.52), (0.32, gy, 0.52)], 0.011, "cold_tile_light", segs=6, mat_idx=MAT_METAL)
    for fx in (-0.22, 0.0, 0.22):
        b.add_tube_path([(fx, 0.44, 0.52), (fx, 0.58, 0.92)], 0.012, "cold_tile_light", segs=6, mat_idx=MAT_METAL)

    # Front (+Y) nose bumper guards & yellow A.R.C.A. cart badge plate
    for bx in (-0.37, 0.37):
        b.add_box((0.065, 0.075, 0.075), "promo_red_base", pos=(bx, 0.57, 0.92), bevel=0.015, segments=1)
    b.add_box((0.28, 0.03, 0.11), "yellow_base", pos=(0, 0.56, 0.80), rot=(-0.18, 0, 0), bevel=0.008, segments=1)

    # Fold-down child seat flap + back rest + coin-lock box on handle
    b.add_box((0.62, 0.22, 0.035), "mint_base", pos=(0, -0.34, 0.72), rot=(0.12, 0, 0), bevel=0.010, segments=1)
    b.add_box((0.64, 0.04, 0.22), "yellow_base", pos=(0, -0.24, 0.81), rot=(-0.18, 0, 0), bevel=0.010, segments=1)
    # Handle end-caps, red push grip & coin-chain lock box
    b.add_cylinder(0.032, 0.74, "promo_red_base", pos=(0, -0.60, 1.00), rot=(0, math.pi / 2, 0), segs=12, bevel=0.012, bevel_segs=1)
    for hx in (-0.38, 0.38):
        b.add_cylinder(0.038, 0.045, "cold_tile_dark", pos=(hx, -0.60, 1.00), rot=(0, math.pi / 2, 0), segs=12, bevel=0.008, bevel_segs=1)
    b.add_box((0.085, 0.075, 0.065), "yellow_base", pos=(0.24, -0.58, 1.02), bevel=0.010, segments=1)

    return b.build_and_export("prop_shopping_cart.glb", mats)
