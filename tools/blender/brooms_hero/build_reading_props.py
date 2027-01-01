"""Generate the props that the group reads and copies from, in assets/models/.

  blender --background --factory-startup --python tools/blender/brooms_hero/build_reading_props.py

Blender's X is the game's X, its Z the game's Y and its Y the game's -Z. What a script turns
or moves is an object of its own, whose origin is the point it turns around: the spine of
the book, the rod of the contract, the middle of the crystal.
"""

import math
import os
import random
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(__file__))
import toy_lib as tl

QUARTER = math.pi * 0.5
# Light that the game paints with its own fading material: V runs over its half of the picture.
LIGHT_TOP_V = 1.0
LIGHT_BOTTOM_V = 0.5


class Kit:
    """One model in the making: its materials and the parts that will be joined."""

    def __init__(self):
        tl.clear_scene()
        self.mats = tl.make_toy_materials(tl.load_atlas())
        self.parts = []

    def add(self, bm, tone, mat="matte", bevel=0.0, segments=1, smooth=True):
        self.parts.append(tl.create_part("Part", bm, self.mats[mat], tone, bevel_width=bevel,
                                         bevel_segments=segments, smooth=smooth))

    def join(self, name, location=(0.0, 0.0, 0.0), parent=None):
        """Everything added since the last join, as one object around its own origin."""
        joined = tl.join_objects(self.parts, name, location=location, max_tris=4200)
        self.parts = []
        if parent is not None:
            joined.parent = parent
        return joined


def empty(name):
    node = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(node)
    return node


def export(name, objs):
    return tl.export_glb(os.path.join(tl.MODELS_DIR, name + ".glb"), objs)


def ngon(radius, sides, turn=0.0):
    return [(radius * math.cos(turn + math.tau * i / sides), radius * math.sin(turn + math.tau * i / sides))
            for i in range(sides)]


def star(outer, inner, points=4):
    return [((outer if i % 2 == 0 else inner) * math.sin(-math.pi * i / points),
             (outer if i % 2 == 0 else inner) * math.cos(-math.pi * i / points))
            for i in range(points * 2)]


def rounded(width, height, radius, steps=3):
    """A rectangle with round corners around the middle."""
    outline = []
    for sx, sy, start in ((1, 1, 0.0), (-1, 1, QUARTER), (-1, -1, math.pi), (1, -1, 3 * QUARTER)):
        for step in range(steps + 1):
            angle = start + QUARTER * step / steps
            outline.append((sx * (width * 0.5 - radius) + radius * math.cos(angle),
                            sy * (height * 0.5 - radius) + radius * math.sin(angle)))
    return outline


def rotate_to_wall(bm_outline, near, far, center, back=False):
    """An outline drawn on an upright sheet: near and far are how far it stands from its middle."""
    return tl.bm_prism(bm_outline, near, far, center=center,
                       rot_euler=(QUARTER, 0.0, math.pi if back else 0.0))


def light_shaft(name, mat, r_bottom, r_top, height, sides, location=(0.0, 0.0, 0.0)):
    """Open walls of light around the vertical axis, whose middle is the origin."""
    mesh = bpy.data.meshes.new(name + "_Mesh")
    verts, faces = [], []
    for z, radius in ((-height * 0.5, r_bottom), (height * 0.5, r_top)):
        verts += [(x, y, z) for x, y in ngon(radius, sides)]
    for i in range(sides):
        n = (i + 1) % sides
        faces.append((i, n, n + sides, i + sides))
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new(name="UVMap").data
    for loop in mesh.loops:
        layer[loop.index].uv = (0.5, LIGHT_TOP_V if loop.vertex_index >= sides else LIGHT_BOTTOM_V)
    mesh.materials.append(mat)
    shaft = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(shaft)
    shaft.location = location
    return shaft


# ---------------------------------------------------------------------------
# Grimoire
# ---------------------------------------------------------------------------

COVER_W, COVER_L, COVER_T = 0.50, 0.66, 0.025
COVER_Z = -0.07
PAGE_L = 0.61


def _page_block(kit, side):
    """The paper, whose face is at 0 and sinks into the gutter, with sheets along its edges."""
    profile = [(0.004, -0.058), (0.462, -0.058), (0.466, -0.008), (0.458, 0.0), (0.046, 0.0),
               (0.030, -0.003), (0.016, -0.010), (0.004, -0.024)]
    outline = [(x * side, z) for x, z in profile]
    if side < 0:
        outline.reverse()
    kit.add(tl.bm_prism(outline, -PAGE_L * 0.5, PAGE_L * 0.5, rot_euler=(QUARTER, 0.0, 0.0)),
            "cream_light", smooth=False)
    for z in (-0.017, -0.031, -0.045):
        kit.add(tl.bm_box((0.462, PAGE_L + 0.006, 0.005), center=(side * 0.237, 0.0, z)), "cream_dark", smooth=False)


def _page_ink(kit, side):
    """A frame with a diamond in each corner. Nothing of it is under the words."""
    left, right, far = 0.040, 0.444, 0.284
    ink = {"z_bottom": -0.002, "z_top": 0.0007}
    middle = (left + right) * 0.5 * side
    for y in (-far, far):
        kit.add(tl.bm_prism(rounded(right - left - 0.03, 0.0035, 0.001, 1), center=(middle, y, 0.0), **ink),
                "terracotta", smooth=False)
        for x in (left, right):
            kit.add(tl.bm_prism(ngon(0.011, 4), center=(x * side, y, 0.0), **ink), "indigo_light", smooth=False)
    for x in (left, right):
        kit.add(tl.bm_prism(rounded(0.0035, far * 2 - 0.03, 0.001, 1), center=(x * side, 0.0, 0.0), **ink),
                "terracotta", smooth=False)


def _cover(kit, side):
    kit.add(tl.bm_prism(rounded(COVER_W, COVER_L, 0.035), -COVER_T * 0.5, COVER_T * 0.5,
                        center=(side * COVER_W * 0.5, 0.0, COVER_Z)), "indigo", bevel=0.007, segments=2)
    outer = COVER_Z - COVER_T * 0.5
    # A tooled panel, one step in from the edge.
    kit.add(tl.bm_prism(rounded(0.40, 0.56, 0.05), outer - 0.005, outer + 0.004,
                        center=(side * 0.262, 0.0, 0.0)), "gold", bevel=0.003)
    kit.add(tl.bm_prism(rounded(0.376, 0.536, 0.04), outer - 0.008, outer + 0.004,
                        center=(side * 0.262, 0.0, 0.0)), "indigo_dark", bevel=0.003)
    for sy in (-1.0, 1.0):
        # A brass shoe over each outer corner, cut at a slant.
        corner = [(0.507, 0.337), (0.395, 0.337), (0.380, 0.318), (0.488, 0.210), (0.507, 0.225)]
        outline = [(x * side, y * sy) for x, y in corner]
        if side * sy < 0:
            outline.reverse()
        kit.add(tl.bm_prism(outline, COVER_Z - 0.019, COVER_Z + 0.019), "gold", mat="metal", bevel=0.006)
        kit.add(tl.bm_sphere(0.011, u_segs=8, v_segs=6, scale=(1.0, 1.0, 0.6),
                             center=(side * 0.462, sy * 0.292, COVER_Z - 0.020)), "gold_light", mat="metal")
    # Half of the clasp: closed, the two halves meet over the edge of the paper.
    kit.add(tl.bm_box((0.014, 0.10, 0.070), center=(side * 0.506, 0.0, -0.041)), "gold", mat="metal", bevel=0.004)
    kit.add(tl.bm_box((0.085, 0.10, 0.012), center=(side * 0.470, 0.0, COVER_Z - 0.016)),
            "gold", mat="metal", bevel=0.004)


def _emblem(kit, center_x):
    """A star around an open eye of crystal, on the side that lies up when the book is closed."""
    under = COVER_Z - COVER_T * 0.5 - 0.008
    kit.add(tl.bm_torus(0.122, 0.011, major_segs=28, minor_segs=6, center=(center_x, 0.0, under), scale=(1, 1, 0.8)),
            "gold", mat="metal")
    kit.add(tl.bm_prism(star(0.178, 0.050), under - 0.012, under + 0.004, center=(center_x, 0.0, 0.0)),
            "gold", mat="metal", bevel=0.004)
    kit.add(tl.bm_prism(star(0.088, 0.046), under - 0.016, under, center=(center_x, 0.0, 0.0),
                        rot_euler=(0.0, 0.0, math.pi * 0.25)), "gold_dark", mat="metal", bevel=0.003)
    kit.add(tl.bm_sphere(1.0, u_segs=8, v_segs=6, scale=(0.040, 0.062, 0.022),
                         center=(center_x, 0.0, under - 0.012)), "indigo_light", mat="emissive")


def build_grimoire():
    """Left and Right turn around the spine, which is the origin; the faces of the pages are at 0.
    The Spine rests as it is under an open book."""
    kit = Kit()
    nodes = []
    for side, name in ((-1.0, "Left"), (1.0, "Right")):
        half = empty(name)
        _cover(kit, side)
        _page_block(kit, side)
        _page_ink(kit, side)
        if side < 0:
            _emblem(kit, side * 0.262)
        else:
            kit.add(tl.bm_prism(star(0.120, 0.034), COVER_Z - COVER_T * 0.5 - 0.014, COVER_Z,
                                center=(0.262, 0.0, 0.0)), "gold", mat="metal", bevel=0.003)
            ribbon = [(0.024, 0.300, -0.001), (0.024, 0.0, 0.0015), (0.024, -0.300, 0.0015),
                      (0.030, -0.345, -0.010), (0.040, -0.385, -0.045), (0.036, -0.410, -0.085)]
            kit.add(tl.bm_tube_curve(ribbon, [(0.011, 0.0022)] * len(ribbon), segments=6), "coral")
        nodes += [half, kit.join(name + "Board", parent=half)]

    spine = []
    for step in range(9):
        angle = math.pi * (1.0 + step / 8.0)
        spine.append((0.084 * math.cos(angle), 0.030 * math.sin(angle)))
    inside = [(x * 0.86, z * 0.72) for x, z in reversed(spine)]
    for length, grow, y, tone, mat in ((COVER_L - 0.004, 1.0, 0.0, "indigo", "matte"),
                                       (0.030, 1.09, 0.215, "gold", "metal"), (0.030, 1.09, 0.0, "gold", "metal"),
                                       (0.030, 1.09, -0.215, "gold", "metal")):
        outline = [(x * grow, z * grow) for x, z in spine] + inside
        kit.add(tl.bm_prism(outline, -length * 0.5, length * 0.5, center=(0.0, y, 0.0),
                            rot_euler=(QUARTER, 0.0, 0.0)), tone, mat=mat, bevel=0.003)
    back = empty("Spine")
    board = kit.join("SpineBoard", parent=back)
    back.location.z = -0.058
    nodes += [back, board]
    return export("prop_grimoire", nodes)


def build_rescue():
    """What holds a fallen book up: a patched balloon, cords to its corners and a shaft of light."""
    kit = Kit()
    skin = [(0.001, 0.62), (0.16, 0.60), (0.34, 0.51), (0.47, 0.35), (0.535, 0.14), (0.53, -0.06),
            (0.45, -0.28), (0.31, -0.47), (0.17, -0.60), (0.09, -0.66)]
    for first, last, tone in ((0, 3, "promo_red"), (3, 6, "cream_light"), (6, 9, "promo_red")):
        kit.add(tl.bm_lathe([(r, z) for r, z in reversed(skin[first:last + 1])], segments=20), tone)
    for turn in range(5):
        angle = math.tau * turn / 5
        seam = [((r + 0.004) * math.cos(angle), (r + 0.004) * math.sin(angle), z) for r, z in skin[1:]]
        kit.add(tl.bm_tube_curve(seam, [0.012] * len(seam), segments=5), "promo_red_dark")
    kit.add(tl.bm_cylinder(0.12, 0.075, 0.07, segments=14, center=(0.0, 0.0, -0.69)), "gold", bevel=0.012)
    kit.add(tl.bm_sphere(0.05, u_segs=10, v_segs=8, center=(0.0, 0.0, -0.75)), "gold_dark")
    balloon = kit.join("Balloon", location=(0.0, 0.0, 2.2))

    knot = (0.0, 0.0, 1.46)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            at = (sx * 0.205, sy * 0.285, 0.075)
            bend = (sx * 0.085, sy * 0.115, 0.70)
            kit.add(tl.bm_tube_curve([at, bend, knot], [0.011] * 3, segments=6), "wood_dark")
            kit.add(tl.bm_torus(0.028, 0.010, major_segs=10, minor_segs=5, center=at), "gold_dark")
    harness = kit.join("Rope")
    beacon = light_shaft("Beacon", kit.mats["glass"], 0.45, 1.3, 34.0, 20, location=(0.0, 0.0, 19.7))
    return export("prop_grimoire_rescue", [balloon, harness, beacon])


def build_book_stand():
    """A lectern with a runner. The top stays flat at 0.90 m, where the book lies."""
    kit = Kit()
    kit.add(tl.bm_prism(ngon(0.37, 8, math.pi / 8), 0.0, 0.07), "wood_dark", bevel=0.016, segments=2)
    kit.add(tl.bm_prism(ngon(0.30, 8, math.pi / 8), 0.07, 0.125), "wood", bevel=0.014, segments=2)
    post = [(0.20, 0.12), (0.215, 0.16), (0.15, 0.215), (0.105, 0.30), (0.12, 0.40), (0.155, 0.47), (0.12, 0.54),
            (0.10, 0.62), (0.15, 0.71), (0.27, 0.80), (0.28, 0.83)]
    kit.add(tl.bm_lathe(post, segments=16), "wood_dark")
    kit.add(tl.bm_torus(0.150, 0.022, major_segs=18, minor_segs=8, center=(0.0, 0.0, 0.47)), "gold")
    kit.add(tl.bm_prism(rounded(0.74, 0.86, 0.06), 0.805, 0.845), "wood_dark", bevel=0.012, segments=2)
    kit.add(tl.bm_prism(rounded(0.78, 0.90, 0.07), 0.840, 0.899), "wood", bevel=0.014, segments=2)
    # A lip on both sides of the book, clear of its clasp and of its corners.
    for sx in (-1.0, 1.0):
        kit.add(tl.bm_box((0.035, 0.66, 0.030), center=(sx * 0.355, 0.0, 0.905)), "wood_light", bevel=0.010, segments=2)
    kit.add(tl.bm_box((0.60, 0.91, 0.006), center=(0.0, 0.0, 0.899)), "promo_red", bevel=0.002)
    for face in (-1.0, 1.0):
        drop = [(-0.30, 0.0), (-0.30, -0.27), (0.0, -0.40), (0.30, -0.27), (0.30, 0.0)]
        trim = [(-0.315, 0.0), (-0.315, -0.282), (0.0, -0.420), (0.315, -0.282), (0.315, 0.0)]
        kit.add(rotate_to_wall(trim, 0.0, 0.010, (0.0, face * 0.452, 0.902), back=face > 0), "gold", bevel=0.003)
        kit.add(rotate_to_wall(drop, 0.004, 0.015, (0.0, face * 0.452, 0.902), back=face > 0), "promo_red", bevel=0.003)
        kit.add(rotate_to_wall(star(0.088, 0.034), 0.010, 0.021, (0.0, face * 0.452, 0.735), back=face > 0),
                "gold", bevel=0.003)
        kit.add(tl.bm_sphere(0.026, u_segs=10, v_segs=8, center=(0.0, face * 0.460, 0.478)), "gold")
    return export("prop_book_stand", [kit.join("BookStand")])


# ---------------------------------------------------------------------------
# Contract
# ---------------------------------------------------------------------------

SHEET_W, SHEET_H = 0.64, 0.86


def _torn_sheet(grow, wobble):
    """The sides of an old sheet, never the same twice and always the same in each build."""
    dice = random.Random(7)
    rows = [-SHEET_H * i / 14 for i in range(15)]
    half = SHEET_W * 0.5 + grow
    down = [(-half + dice.uniform(-wobble, wobble), y) for y in rows]
    up = [(half + dice.uniform(-wobble, wobble), y) for y in reversed(rows)]
    return down + up


def _rod(kit, paper_r):
    """The wood that the sheet rolls on, lying along X."""
    along = (0.0, QUARTER, 0.0)
    kit.add(tl.bm_cylinder(paper_r, paper_r, SHEET_W - 0.01, segments=16, rot_euler=along), "cream", bevel=0.004)
    for side in (-1.0, 1.0):
        edge = SHEET_W * 0.5
        kit.add(tl.bm_cylinder(0.024, 0.024, 0.11, segments=14, center=(side * (edge + 0.025), 0.0, 0.0),
                               rot_euler=along), "wood_dark")
        kit.add(tl.bm_torus(0.030, 0.014, major_segs=18, minor_segs=8, center=(side * (edge + 0.040), 0.0, 0.0),
                            rot_euler=along), "gold")
        kit.add(tl.bm_sphere(0.046, u_segs=12, v_segs=8, scale=(1.0, 1.0, 0.9), rot_euler=along,
                             center=(side * (edge + 0.088), 0.0, 0.0)), "wood_dark")


def _sheet_ink(kit, back):
    def draw(outline, x, z, tone, out=0.0072):
        kit.add(rotate_to_wall(outline, 0.002, out, (x, 0.0, z), back=back), tone, smooth=False)

    for x in (-0.292, 0.292):
        draw(rounded(0.0045, 0.72, 0.001, 1), x, -0.445, "terracotta")
    for z, tone in ((-0.060, "terracotta"), (-0.830, "terracotta")):
        draw(rounded(0.56, 0.0045, 0.001, 1), 0.0, z, tone)
    for x in (-0.292, 0.292):
        for z in (-0.060, -0.830):
            draw(ngon(0.014, 4), x, z, "indigo_light")
    if back:
        return
    for side in (-1.0, 1.0):
        draw(rounded(0.20, 0.004, 0.001, 1), side * 0.145, -0.228, "indigo_light")
    draw(star(0.024, 0.009), 0.0, -0.228, "gold_dark")
    # One under each line of the Names and Coins labels of guild_contract.tscn.
    for z in (-0.351, -0.433, -0.515):
        draw(rounded(0.52, 0.0032, 0.001, 1), 0.0, z, "cream_dark")
    # The well of the bar, with a cap at each end.
    kit.add(rotate_to_wall(rounded(0.536, 0.062, 0.022), 0.002, 0.011, (0.0, 0.0, -0.63)), "indigo_dark", bevel=0.003)
    for side in (-1.0, 1.0):
        kit.add(rotate_to_wall(rounded(0.022, 0.078, 0.008), 0.002, 0.021, (side * 0.264, 0.0, -0.63)),
                "gold", bevel=0.004)


def build_contract():
    """The origin is the middle of the top rod. The sheet hangs to -0.86, where the other rod goes."""
    kit = Kit()
    _rod(kit, 0.034)
    top = kit.join("TopRod")

    for outline, half, tone in ((_torn_sheet(0.007, 0.006), 0.0042, "cream_dark"),
                                (_torn_sheet(0.0, 0.004), 0.0060, "cream_light")):
        kit.add(rotate_to_wall(outline, -half, half, (0.0, 0.0, 0.0)), tone, smooth=False)
    _sheet_ink(kit, back=False)
    _sheet_ink(kit, back=True)
    sheet = kit.join("Sheet")

    kit.add(rotate_to_wall(rounded(0.50, 0.036, 0.014), -0.008, 0.008, (0.0, 0.0, 0.0)), "gold", bevel=0.004, segments=2)
    bar = kit.join("Bar", location=(0.0, -0.012, -0.63), parent=sheet)

    _rod(kit, 0.044)
    for x, tilt in ((0.185, -0.16), (0.215, 0.16)):
        tail = [(-0.017, 0.0), (-0.017, -0.155), (0.0, -0.137), (0.017, -0.155), (0.017, 0.0)]
        kit.add(tl.bm_prism(tail, -0.003, 0.003, center=(x, -0.030, -0.045), rot_euler=(QUARTER, tilt, 0.0)),
                "promo_red_dark", bevel=0.001)
    for out in (-0.046, -0.014):
        kit.add(tl.bm_cylinder(0.050, 0.050, 0.020, segments=18, center=(0.200, out, -0.075),
                               rot_euler=(QUARTER, 0.0, 0.0)), "promo_red", bevel=0.007, segments=2)
    kit.add(rotate_to_wall(star(0.034, 0.014), 0.0, 0.006, (0.200, -0.054, -0.075)), "promo_red_light", bevel=0.001)
    kit.add(rotate_to_wall(star(0.034, 0.014), 0.0, 0.006, (0.200, -0.006, -0.075), back=True),
            "promo_red_light", bevel=0.001)
    bottom = kit.join("BottomRod", location=(0.0, 0.0, -SHEET_H))
    return export("prop_contract", [top, sheet, bar, bottom])


def build_stamp():
    """The mark of a rubber stamp: a red plate with a pale line inside and a bitten edge."""
    kit = Kit()
    edge = []
    width, height, bites = 0.57, 0.084, 7
    for side in (1.0, -1.0):
        edge.append((side * width * 0.5, -side * height * 0.5))
        for i in range(bites):
            y = -side * height * (0.5 - (i + 0.5) / bites)
            edge.append((side * (width * 0.5 - (0.008 if i % 2 else 0.0)), y))
        edge.append((side * width * 0.5, side * height * 0.5))
    kit.add(rotate_to_wall(edge, -0.007, 0.004, (0.0, 0.0, 0.0)), "promo_red_dark", smooth=False)
    kit.add(rotate_to_wall(rounded(0.546, 0.070, 0.010), -0.002, 0.0055, (0.0, 0.0, 0.0)), "cream", smooth=False)
    kit.add(rotate_to_wall(rounded(0.538, 0.062, 0.008), -0.002, 0.007, (0.0, 0.0, 0.0)), "promo_red", bevel=0.001)
    return export("prop_contract_stamp", [kit.join("Stamp")])


# ---------------------------------------------------------------------------
# Altar
# ---------------------------------------------------------------------------

EIGHTH = math.pi / 8


def _gem(radius, top, bottom, sides=6, waist=0.10):
    """A cut crystal: a girdle of two rings between two points."""
    bm = bmesh.new()
    tip, root = bm.verts.new((0.0, 0.0, top)), bm.verts.new((0.0, 0.0, -bottom))
    high = [bm.verts.new((x, y, waist)) for x, y in ngon(radius, sides)]
    low = [bm.verts.new((x, y, -waist)) for x, y in ngon(radius * 0.92, sides, math.pi / sides)]
    for i in range(sides):
        n = (i + 1) % sides
        bm.faces.new((tip, high[i], high[n]))
        bm.faces.new((root, low[n], low[i]))
        bm.faces.new((high[i], low[i], high[n]))
        bm.faces.new((high[n], low[i], low[n]))
    return bm


def _facets(obj, tones):
    """A tone for each face, so that the cut of the crystal shows even while it glows."""
    layer = obj.data.uv_layers.active.data
    for poly in obj.data.polygons:
        u, v = tl.PALETTE[tones[poly.index % len(tones)]]
        for loop in poly.loop_indices:
            layer[loop].uv = (u, v)


def _pedestal(kit):
    kit.add(tl.bm_prism(ngon(0.66, 8, EIGHTH), 0.0, 0.10), "slate_dark", bevel=0.022, segments=2)
    kit.add(tl.bm_prism(ngon(0.56, 8, EIGHTH), 0.09, 0.19), "slate", bevel=0.022, segments=2)
    kit.add(tl.bm_prism(ngon(0.43, 8, EIGHTH), 0.18, 0.27), "slate_light", bevel=0.020, segments=2)
    column = tl.bm_lathe([(0.36, 0.26), (0.27, 0.48), (0.245, 0.66), (0.29, 0.84), (0.34, 0.90)], segments=8,
                         rot_euler=(0.0, 0.0, EIGHTH))
    kit.add(column, "indigo", bevel=0.014, segments=2, smooth=False)
    for i in range(8):
        # A rib of stone on each edge of the column.
        angle = EIGHTH + math.tau * i / 8
        rib = [(r * math.cos(angle), r * math.sin(angle), z) for r, z in
               ((0.365, 0.26), (0.278, 0.48), (0.253, 0.66), (0.298, 0.84), (0.35, 0.90))]
        kit.add(tl.bm_tube_curve(rib, [0.030, 0.024, 0.022, 0.026, 0.032], segments=6), "slate_light")
    bowl = [(0.30, 0.885), (0.40, 0.925), (0.475, 1.00), (0.50, 1.075), (0.485, 1.10), (0.44, 1.095),
            (0.40, 1.045), (0.30, 1.005), (0.001, 0.995)]
    kit.add(tl.bm_lathe(bowl, segments=24), "gold")
    kit.add(tl.bm_torus(0.49, 0.020, major_segs=24, minor_segs=6, center=(0.0, 0.0, 1.085)), "gold_light")
    for i in range(4):
        # Claws of brass that reach for the crystal.
        angle = math.tau * i / 4 + math.pi * 0.25
        claw = [(r * math.cos(angle), r * math.sin(angle), z) for r, z in
                ((0.43, 0.93), (0.535, 1.03), (0.56, 1.15), (0.52, 1.27), (0.455, 1.35))]
        kit.add(tl.bm_tube_curve(claw, [0.040, 0.044, 0.036, 0.024, 0.008], segments=7), "gold_dark")
    return kit.join("AltarPedestal")


def _runes(kit):
    """What goes out with the altar: the pool in the bowl and a rune on each other side."""
    kit.add(tl.bm_cylinder(0.385, 0.385, 0.012, segments=24, center=(0.0, 0.0, 1.030)), "indigo_light")
    for i in range(4):
        angle = math.tau * i / 4
        face = (math.sin(angle) * 0.262, -math.cos(angle) * 0.262, 0.62)
        for outline, dz in ((star(0.095, 0.030), 0.0), (ngon(0.020, 4), 0.125), (ngon(0.020, 4), -0.125)):
            lean = 0.05 if dz > 0.0 else -0.10 if dz < 0.0 else 0.0
            kit.add(tl.bm_prism(outline, -0.05, 0.004 + abs(lean) * 0.12,
                                center=(face[0], face[1], face[2] + dz), rot_euler=(QUARTER + lean, 0.0, angle)),
                    "indigo_light", smooth=False)
    return kit.join("rune_glow")


def _rune_ring(kit):
    """A broken band with a diamond in each gap."""
    for i in range(6):
        start = math.tau * i / 6 + 0.13
        arc = [start + (math.tau / 6 - 0.26) * step / 6 for step in range(7)]
        outline = [(0.815 * math.cos(a), 0.815 * math.sin(a)) for a in arc] \
            + [(0.765 * math.cos(a), 0.765 * math.sin(a)) for a in reversed(arc)]
        kit.add(tl.bm_prism(outline, -0.014, 0.014), "indigo_light", smooth=False)
        middle = math.tau * i / 6
        kit.add(tl.bm_prism(ngon(0.052, 4), -0.020, 0.020, rot_euler=(0.0, 0.0, middle),
                            center=(0.79 * math.cos(middle), 0.79 * math.sin(middle), 0.0)),
                "indigo_light", smooth=False)
    return kit.join("RuneRing", location=(0.0, 0.0, 0.24))


def _husk(kit):
    """The spent crystal: split in two across the bowl, its splinters on the step."""
    def shard(radius, top, bottom, center, rot, tones=("slate", "slate_dark", "slate", "indigo_dark")):
        bm = _gem(radius, top, bottom, sides=5, waist=0.05)
        kit.add(bm, "slate", smooth=False)
        piece = kit.parts[-1]
        _facets(piece, tones)
        piece.location = center
        piece.rotation_euler = rot
        bpy.context.view_layer.objects.active = piece
        piece.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        piece.select_set(False)

    shard(0.17, 0.30, 0.12, (-0.14, 0.05, 1.16), (0.35, -1.05, 0.5))
    shard(0.15, 0.26, 0.10, (0.18, -0.08, 1.14), (0.75, 1.15, 0.2))
    shard(0.07, 0.13, 0.06, (0.02, 0.20, 1.08), (1.3, 0.3, 0.9))
    shard(0.07, 0.12, 0.05, (-0.42, -0.34, 0.145), (1.45, 0.2, 0.7))
    shard(0.05, 0.10, 0.04, (0.47, -0.25, 0.135), (1.35, 0.9, 0.1))
    return kit.join("Husk")


def build_altar():
    """The pedestal stands still; the ring, the crystal and the light are moved by the script."""
    kit = Kit()
    pedestal = _pedestal(kit)
    runes = _runes(kit)
    ring = _rune_ring(kit)

    kit.add(_gem(0.23, 0.44, 0.38), "indigo_light", mat="rune_indigo", smooth=False)
    _facets(kit.parts[-1], ("indigo_light", "indigo", "indigo_light", "p_blue_light", "indigo"))
    for i in range(3):
        angle = math.tau * i / 3 + 0.4
        kit.add(_gem(0.050, 0.12, 0.10, sides=4, waist=0.02), "indigo_light", mat="rune_indigo", smooth=False)
        splinter = kit.parts[-1]
        _facets(splinter, ("indigo_light", "p_blue_light", "indigo_light"))
        for vert in splinter.data.vertices:
            vert.co.x += 0.34 * math.cos(angle)
            vert.co.y += 0.34 * math.sin(angle)
            vert.co.z += 0.09 * (i - 1)
    crystal = kit.join("Crystal", location=(0.0, 0.0, 1.72))

    husk = _husk(kit)
    beam = light_shaft("Beam", kit.mats["glass"], 0.34, 0.46, 5.0, 12, location=(0.0, 0.0, 3.6))
    for turn in (0.0, math.pi):
        strand = []
        for step in range(13):
            part = step / 12
            radius = 0.020 * math.sin(math.pi * part) + 0.004
            angle = turn + math.tau * 1.5 * part
            strand.append((radius * math.cos(angle), radius * math.sin(angle), part - 0.5))
        kit.add(tl.bm_tube_curve(strand, [0.014 - 0.006 * step / 12 for step in range(13)], segments=5), "indigo_light")
    thread = kit.join("Thread")
    return export("prop_altar", [pedestal, runes, ring, crystal, husk, beam, thread])


def main():
    builders = (build_grimoire, build_rescue, build_book_stand, build_contract, build_stamp, build_altar)
    print("[READING PROPS DONE]", {build.__name__[6:]: build() for build in builders})


if __name__ == "__main__":
    main()
