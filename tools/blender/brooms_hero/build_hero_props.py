"""Generate the GLBs in assets/models/ of what every broom carries (every sub-mesh <= 4,200 tris).

The grimoire, the contract, the altar and the book stand are in build_reading_props.py.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import toy_lib as tl


def build_winch():
    """prop_winch.glb: Bracket, whose socket takes the tip of a broom's nose 0.24 behind the drum, Drum
    (centered at (0,0,0), turning on X) and Hook (hangs from its origin)."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    bracket_parts, drum_parts, hook_parts = [], [], []

    def add(parts, bm, color, finish="metal", bevel=0.0):
        parts.append(tl.create_part("WinchPart", bm, mats[finish], color, bevel_width=bevel, bevel_segments=1))

    # 1. Bracket: socket, fork around the drum, pawl, and the ring that leads the rope down
    add(bracket_parts, tl.bm_cylinder(0.102, 0.102, 0.15, 16, (0.0, -0.29, 0.0), (math.pi * 0.5, 0.0, 0.0)), "slate_dark", bevel=0.014)
    add(bracket_parts, tl.bm_torus(0.100, 0.018, 18, 3, (0.0, -0.345, 0.0), (math.pi * 0.5, 0.0, 0.0), outer_only=True), "gold")
    fork = [(-0.178, 0.0, 0.0), (-0.178, -0.10, 0.0), (-0.11, -0.205, 0.0), (0.11, -0.205, 0.0), (0.178, -0.10, 0.0), (0.178, 0.0, 0.0)]
    add(bracket_parts, tl.bm_soft_tube(fork, [(0.024, 0.044)] * 6, 7, 2), "slate")
    for side in (-1.0, 1.0):
        add(bracket_parts, tl.bm_cylinder(0.060, 0.060, 0.040, 16, (side * 0.186, 0.0, 0.0), (0.0, math.pi * 0.5, 0.0)), "gold", bevel=0.010)
    add(bracket_parts, tl.bm_soft_tube([(-0.150, -0.20, 0.05), (-0.150, -0.15, 0.13), (-0.150, -0.07, 0.125)], [0.020, 0.018, 0.012], 8, 2), "gold")
    add(bracket_parts, tl.bm_soft_tube([(0.0, -0.21, -0.02), (0.0, -0.17, -0.14), (0.0, -0.05, -0.185), (0.0, 0.0, -0.18)], [0.032, 0.030, 0.026, 0.024], 8, 3), "slate")
    add(bracket_parts, tl.bm_torus(0.060, 0.026, 16, 6, (0.0, 0.06, -0.18)), "gold")
    add(bracket_parts, tl.bm_tube_curve([(0.0, 0.110, 0.0), (0.0, 0.085, -0.10), (0.0, 0.06, -0.20)], [0.017] * 3, 8), "cream_dark", "matte")

    # 2. Drum: wound rope between two cheeks, a ratchet wheel and the crank
    across = (0.0, math.pi * 0.5, 0.0)
    add(drum_parts, tl.bm_cylinder(0.030, 0.030, 0.48, 8, rot_euler=across), "slate")
    add(drum_parts, tl.bm_cylinder(0.092, 0.092, 0.22, 18, rot_euler=across), "wood_dark", "matte")
    for x in (-0.0875, -0.0525, 0.0525, 0.0875):
        add(drum_parts, tl.bm_torus(0.094, 0.0185, 16, 3, (x, 0.0, 0.0), across, outer_only=True), "cream_dark", "matte")
    for x in (-0.035, 0.0, 0.035):
        add(drum_parts, tl.bm_torus(0.120, 0.0175, 16, 3, (x, 0.0, 0.0), across, outer_only=True), "cream", "matte")
    for side in (-1.0, 1.0):
        add(drum_parts, tl.bm_cylinder(0.150, 0.150, 0.034, 20, (side * 0.118, 0.0, 0.0), across), "wood", "matte", 0.008)
        add(drum_parts, tl.bm_torus(0.146, 0.014, 20, 3, (side * 0.118, 0.0, 0.0), across, outer_only=True), "gold")
    teeth = []
    for tooth in range(10):
        angle = 2.0 * math.pi * tooth / 10.0
        teeth += [(0.120 * math.cos(angle), 0.120 * math.sin(angle)), (0.092 * math.cos(angle + 0.12), 0.092 * math.sin(angle + 0.12))]
    add(drum_parts, tl.bm_prism(teeth, -0.008, 0.008, (-0.146, 0.0, 0.0), across), "slate_light")
    add(drum_parts, tl.bm_soft_tube([(0.235, 0.0, -0.01), (0.240, 0.0, 0.16)], [(0.022, 0.030)] * 2, 8, 1), "slate")
    add(drum_parts, tl.bm_soft_tube([(0.240, 0.0, 0.155), (0.300, 0.0, 0.155), (0.360, 0.0, 0.155)], [0.026, 0.036, 0.030], 10, 2), "promo_red", "matte")

    # 3. Hook: a brass weight and three claws round enough for a toy
    add(hook_parts, tl.bm_torus(0.030, 0.011, 12, 6, (0.0, 0.0, -0.02), (math.pi * 0.5, 0.0, 0.0)), "gold")
    add(hook_parts, tl.bm_lathe([(0.001, -0.285), (0.050, -0.270), (0.082, -0.215), (0.078, -0.165), (0.040, -0.120), (0.026, -0.060), (0.024, -0.035), (0.001, -0.033)], 16), "gold")
    add(hook_parts, tl.bm_torus(0.080, 0.014, 16, 3, (0.0, 0.0, -0.195), outer_only=True), "slate_dark")
    for claw in range(3):
        angle = 2.0 * math.pi * claw / 3.0
        ca, sa = math.cos(angle), math.sin(angle)
        path = [(0.050, -0.235), (0.120, -0.275), (0.190, -0.235), (0.205, -0.150), (0.178, -0.085)]
        add(hook_parts, tl.bm_soft_tube([(ca * r, sa * r, z) for r, z in path], [0.028, 0.029, 0.027, 0.021, 0.009], 6, 2), "slate")
        add(hook_parts, tl.bm_soft_tube([(ca * 0.200, sa * 0.200, -0.135), (ca * 0.240, sa * 0.240, -0.185)], [0.016, 0.006], 5, 1), "slate")

    objs = [
        tl.join_objects(bracket_parts, "Bracket", max_tris=4200),
        tl.join_objects(drum_parts, "Drum", max_tris=4200),
        tl.join_objects(hook_parts, "Hook", location=(0.0, 0.06, -0.20), max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_winch.glb"), objs)


def build_broom_anchor():
    """prop_broom_anchor.glb: Anchor hangs from its origin, 0.46 long; Rope goes down 1 from its own, for the game to stretch."""
    tl.clear_scene()
    mats = tl.make_toy_materials(tl.load_atlas())
    parts = []

    def add(bm, color, finish="metal", bevel=0.0):
        parts.append(tl.create_part("AnchorPart", bm, mats[finish], color, bevel_width=bevel, bevel_segments=1))

    add(tl.bm_torus(0.050, 0.014, 14, 5, (0.0, 0.0, -0.045), (math.pi * 0.5, 0.0, 0.0)), "gold")
    add(tl.bm_soft_tube([(0.0, 0.0, -0.095), (0.0, 0.0, -0.25), (0.0, 0.0, -0.42)], [0.030, 0.032, 0.042], 8, 1), "slate")
    add(tl.bm_soft_tube([(-0.17, 0.0, -0.135), (0.0, 0.0, -0.135), (0.17, 0.0, -0.135)], [0.024, 0.032, 0.024], 8, 2), "wood", "matte")
    for side in (-1.0, 1.0):
        add(tl.bm_sphere(0.036, 8, 5, (1.0, 1.0, 1.0), (side * 0.185, 0.0, -0.135)), "gold")
        add(tl.bm_soft_tube([(0.0, 0.0, -0.425), (side * 0.12, 0.0, -0.405), (side * 0.215, 0.0, -0.325), (side * 0.245, 0.0, -0.235)],
                            [(0.032, 0.040), (0.030, 0.036), (0.026, 0.030), (0.010, 0.012)], 8, 2), "slate")
        fluke = [(0.0, 0.085), (-0.062, -0.030), (-0.022, -0.052), (0.022, -0.052), (0.062, -0.030)]
        add(tl.bm_prism(list(reversed(fluke)), -0.014, 0.014, (side * 0.222, 0.0, -0.285), (math.pi * 0.5, 0.0, math.pi * 0.5 + side * 0.30)), "slate_light", bevel=0.008)
    add(tl.bm_torus(0.040, 0.015, 14, 3, (0.0, 0.0, -0.375), outer_only=True), "gold")
    for turn in range(3):
        add(tl.bm_torus(0.040, 0.013, 12, 3, (0.0, 0.0, -0.205 - 0.022 * turn), (0.12, 0.0, 0.0), outer_only=True), "cream_dark", "matte")
    rope = [tl.create_part("RopePart", tl.bm_cylinder(0.018, 0.018, 1.0, 8, (0.0, 0.0, -0.5)), mats["matte"], "cream_dark", bevel_width=0.0)]
    objs = [tl.join_objects(parts, "Anchor", max_tris=2500), tl.join_objects(rope, "Rope", max_tris=100)]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_broom_anchor.glb"), objs)


def build_broom_shield():
    """prop_broom_shield.glb: the glass lid of a pot, bulging towards +Y. Glass takes the game's own see-through material."""
    tl.clear_scene()
    mats = tl.make_toy_materials(tl.load_atlas())
    forward = (-math.pi * 0.5, 0.0, 0.0)
    radius, bulge = 0.94, 0.42

    def dome(reach, out=0.0):
        """The glass that far from the middle: 0 is the knob, 1 the rim."""
        angle = reach * math.pi * 0.5
        return ((radius + out) * math.sin(angle), (bulge + out) * math.cos(angle))

    rings = []
    for step in range(9):
        r, y = dome(1.0 - step / 8.0 * 0.93)
        rings.append([(r * math.cos(a), y, -r * math.sin(a)) for a in (2.0 * math.pi * i / 40 for i in range(40))])
    glass = tl.create_part("GlassPart", tl.bm_loft(rings, cap_ends=False), mats["glass"], "mint_light", bevel_width=0.0)

    parts = []

    def add(bm, color, finish="metal", bevel=0.0):
        parts.append(tl.create_part("FramePart", bm, mats[finish], color, bevel_width=bevel, bevel_segments=1))

    add(tl.bm_torus(0.965, 0.050, 44, 8, (0.0, 0.0, 0.0), forward), "gold")
    add(tl.bm_torus(0.925, 0.030, 44, 6, (0.0, 0.045, 0.0), forward), "mint_dark", "matte")
    for turn in range(2):
        across = math.pi * (0.25 + 0.5 * turn)
        points = []
        for step in range(13):
            r, y = dome(-1.0 + step / 6.0, 0.006)
            points.append((r * math.cos(across), abs(y), r * math.sin(across)))
        add(tl.bm_tube_curve(points, [0.016] * 13, 6), "gold")
    for rivet in range(12):
        angle = 2.0 * math.pi * rivet / 12.0
        add(tl.bm_sphere(0.026, 8, 5, (1.0, 1.0, 1.0), (0.965 * math.cos(angle), 0.046, 0.965 * math.sin(angle))), "gold_light")
    add(tl.bm_lathe([(0.001, 0.0), (0.150, 0.0), (0.155, 0.018), (0.110, 0.036), (0.001, 0.036)], 20, (0.0, bulge - 0.006, 0.0), forward), "gold")
    add(tl.bm_lathe([(0.001, 0.0), (0.046, 0.0), (0.040, 0.045), (0.085, 0.085), (0.105, 0.130), (0.090, 0.175), (0.045, 0.200), (0.001, 0.204)], 18,
                    (0.0, bulge + 0.028, 0.0), forward), "wood", "matte")
    objs = [tl.join_objects([glass], "Glass", max_tris=1000), tl.join_objects(parts, "Frame", max_tris=4200)]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_broom_shield.glb"), objs)


def build_broom_halo():
    """prop_broom_halo.glb: the ring of the crane mode, lying flat, with runes on it and four arrows that say "down here"."""
    tl.clear_scene()
    mats = tl.make_toy_materials(tl.load_atlas())
    parts = []

    def add(bm, color, finish, bevel=0.0):
        parts.append(tl.create_part("HaloPart", bm, mats[finish], color, bevel_width=bevel, bevel_segments=1))

    add(tl.bm_torus(1.56, 0.034, 64, 6), "amber_light", "emissive")
    for quarter in range(4):
        for rune in range(4):
            angle = math.pi * 0.5 * (quarter + (rune + 1) / 5.0)
            tall = 0.17 if rune % 3 else 0.11
            add(tl.bm_box((0.018, 0.045, tall), (1.56 * math.cos(angle), 1.56 * math.sin(angle), 0.0), (0.0, 0.0, angle)), "indigo_light", "rune_indigo", 0.006)
        angle = math.pi * 0.5 * quarter
        arrow = [(0.0, -0.20), (0.125, -0.05), (0.052, -0.05), (0.052, 0.10), (-0.052, 0.10), (-0.052, -0.05), (-0.125, -0.05)]
        add(tl.bm_prism(arrow, -0.030, 0.030, (1.56 * math.cos(angle), 1.56 * math.sin(angle), -0.04), (math.pi * 0.5, 0.0, angle + math.pi * 0.5)), "gold", "metal", 0.014)
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_broom_halo.glb"), [tl.join_objects(parts, "Ring", max_tris=4200)])


# For each player: how high their sign stands, which drops from seat to seat so that no sign hides the number of the
# one ahead from the camera of its rider; the colour; the emblem they wear (WizardPalette.EMBLEM_SHAPES), as the centres
# of its round corners and their radius; how high the number sits in it; and the strokes of that number.
SEAT_SIGNS = (
    (1.12, "p_blue", [(0.0, 0.0)], 0.205, 0.0, [[(-0.045, 0.055), (0.012, 0.095)], [(0.012, 0.095), (0.012, -0.095)]]),
    (0.96, "p_red", [(-0.160, -0.0925), (0.160, -0.0925), (0.0, 0.185)], 0.082, -0.018,
     [[(-0.056, 0.048), (-0.036, 0.086), (0.010, 0.095), (0.052, 0.068), (0.046, 0.018), (-0.058, -0.092)], [(-0.058, -0.092), (0.060, -0.092)]]),
    (0.83, "p_yellow", [(0.0, -0.165), (0.165, 0.0), (0.0, 0.165), (-0.165, 0.0)], 0.078, 0.0,
     [[(-0.055, 0.072), (-0.010, 0.096), (0.046, 0.076), (0.044, 0.022), (-0.012, 0.004)],
      [(-0.012, 0.004), (0.052, -0.016), (0.054, -0.070), (-0.008, -0.096), (-0.060, -0.070)]]),
    (0.72, "p_green", [(-0.118, -0.118), (0.118, -0.118), (0.118, 0.118), (-0.118, 0.118)], 0.070, 0.0,
     [[(0.000, 0.095), (-0.068, -0.030)], [(-0.068, -0.030), (0.068, -0.030)], [(0.034, 0.030), (0.034, -0.095)]]),
)
# Where the stem of every sign stands on the brass arm: right of the rider, because whoever rides behind hides the
# middle, past their sleeves and in front of the basket.
SEAT_SIGN_FOOT = (0.76, -0.26, 0.50)


def rounded(corners, radius, turn=5):
    """The counterclockwise outline that far from a convex shape; of a single point, a circle."""
    outline = []
    for i, (x, y) in enumerate(corners):
        before, after = corners[i - 1], corners[(i + 1) % len(corners)]
        start = math.atan2(before[0] - x, y - before[1])
        sweep = (math.atan2(x - after[0], after[1] - y) - start) % (2.0 * math.pi) or 2.0 * math.pi
        steps = turn if len(corners) > 1 else turn * 4
        outline += [(x + radius * math.cos(start + sweep * k / (steps - 1)), y + radius * math.sin(start + sweep * k / (steps - 1)))
                    for k in range(steps)][:steps if len(corners) > 1 else -1]
    return outline


def half_outside(bm, axis, surface, side=1.0):
    """What shows of a shape half sunk in a surface across that axis; side is the way the surface faces."""
    sunk = [face for face in bm.faces if (face.calc_center_median()[axis] - surface) * side < 0.0]
    tl.bmesh.ops.delete(bm, geom=sunk, context="FACES")
    return bm


def seat_sign(player, mats):
    """PlateP1 to PlateP4: a board in the shape and colour of the player's emblem with their number, facing backwards."""
    top, color, corners, radius, middle, strokes = SEAT_SIGNS[player]
    x, y, foot = SEAT_SIGN_FOOT
    stand = tl.Matrix.Translation((x, y, top)) @ tl.Matrix.Rotation(math.pi * 0.5, 4, "X")
    stem = tl.bm_tube_curve([(x, y, foot), (x, y, top)], [0.017] * 2, 8, cap_ends=False)
    parts = [tl.create_part("SignStem", stem, mats["metal"], "gold", bevel_width=0.0)]

    def add(bm, paint, bevel=0.0):
        tl.bmesh.ops.transform(bm, matrix=stand, verts=bm.verts)
        parts.append(tl.create_part("SignPart", bm, mats["matte"], paint, bevel_width=bevel, bevel_segments=1))

    add(tl.bm_prism(rounded(corners, radius), -0.018, 0.018), "cream_light", 0.007)
    add(tl.bm_prism(rounded(corners, radius - 0.018), -0.024, 0.024), color)
    for paint, width, height, sides in ((color + "_dark", 0.036, 0.011, 4), ("cream_light", 0.021, 0.020, 6)):
        for stroke in strokes:
            path = [(x, y + middle, 0.024) for x, y in stroke]
            line = tl.bm_soft_tube(path, [(width, height)] * len(path), sides, 2 if len(path) > 2 else 1)
            add(half_outside(line, 2, 0.024), paint)
    return tl.join_objects(parts, f"PlateP{player + 1}", max_tris=800)


def build_broom_seat():
    """prop_broom_seat.glb: leather saddle, backrest with a rolled trim, stirrups and footpegs, and the sign of each
    player, of which a seat shows one."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    cushion_parts, frame_parts = [], []

    # Wooden saddle post & horizontal footpeg crossbar (matching broom_seat.tscn)
    bm_post = tl.bm_tube_curve([(0.0, 0.0, -0.07), (0.0, 0.0, 0.07)], [0.058, 0.048], segments=14, cap_ends=False)
    frame_parts.append(tl.create_part("SeatPost", bm_post, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))

    # Brass shaft clamp collar at bottom of post (clear saddle mount detail)
    bm_clamp = tl.bm_torus(0.068, 0.016, major_segs=14, minor_segs=3, center=(0.0, 0.0, -0.045), outer_only=True)
    frame_parts.append(tl.create_part("PostClamp", bm_clamp, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    bm_bar = tl.bm_tube_curve([(-0.42, 0.08, -0.21), (0.42, 0.08, -0.21)], [0.032] * 2, segments=10, cap_ends=False)
    frame_parts.append(tl.create_part("FootPegBar", bm_bar, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))
    for side in (-1.0, 1.0):
        bm_knob = tl.bm_sphere(0.056, u_segs=9, v_segs=5, scale=(1.1, 1.0, 1.0), center=(side * 0.44, 0.08, -0.21))
        frame_parts.append(tl.create_part(f"PegKnob_{side}", bm_knob, mats["matte"], "wood", bevel_width=0.0, smooth=True))
        bm_ring = tl.bm_torus(0.036, 0.010, major_segs=10, minor_segs=2, center=(side * 0.36, 0.08, -0.21), rot_euler=(0.0, math.pi * 0.5, 0.0), outer_only=True)
        frame_parts.append(tl.create_part(f"PegCollar_{side}", bm_ring, mats["metal"], "gold", bevel_width=0.0, smooth=True))

        # Curved leather & brass stirrup strap connecting saddle plate down around shaft zone to FootPegBar
        strap_pts = [
            (side * 0.14, 0.02, 0.055),
            (side * 0.21, 0.04, -0.01),
            (side * 0.23, 0.06, -0.10),
            (side * 0.20, 0.08, -0.18),
            (side * 0.18, 0.08, -0.21),
        ]
        bm_strap = tl.bm_tube_curve(strap_pts, [(0.018, 0.032), (0.018, 0.030), (0.018, 0.030), (0.018, 0.028), (0.020, 0.026)], segments=6, cap_ends=False)
        frame_parts.append(tl.create_part(f"StirrupStrap_{side}", bm_strap, mats["matte"], "terracotta_dark", bevel_width=0.0, smooth=True))

        # Brass anchor ring where stirrup wraps FootPegBar
        bm_anc = tl.bm_torus(0.038, 0.012, major_segs=10, minor_segs=2, center=(side * 0.18, 0.08, -0.21), rot_euler=(0.0, math.pi * 0.5, 0.0), outer_only=True)
        frame_parts.append(tl.create_part(f"StirrupRing_{side}", bm_anc, mats["metal"], "gold", bevel_width=0.0, smooth=True))

        # Brass buckle near top of stirrup strap
        bm_buck = tl.bm_box((0.036, 0.058, 0.042), center=(side * 0.215, 0.045, -0.02))
        frame_parts.append(tl.create_part(f"StirrupBuckle_{side}", bm_buck, mats["metal"], "gold", bevel_width=0.008, bevel_segments=1))

    # Sculpted padded leather saddle cushion
    bm_cush = tl.bm_sphere(0.28, u_segs=18, v_segs=10, scale=(1.08, 0.96, 0.38), center=(0.0, 0.0, 0.115))
    cushion_parts.append(tl.create_part("SaddleCushion", bm_cush, mats["matte"], "terracotta", bevel_width=0.0, smooth=True))

    # Raised stitched cream piping along cushion rim (offset outside surface to prevent z-fighting)
    bm_pipe = tl.bm_torus(0.278, 0.018, major_segs=24, minor_segs=3, center=(0.0, 0.0, 0.115), scale=(1.07, 0.95, 1.0), outer_only=True)
    cushion_parts.append(tl.create_part("CushionPiping", bm_pipe, mats["matte"], "cream", bevel_width=0.0, smooth=True))

    # Curved wrap-around backrest (mint/teal pad with top strictly below z=0.375)
    back_pts = [
        (-0.24, -0.15, 0.235),
        (-0.14, -0.23, 0.250),
        (0.0, -0.26, 0.255),
        (0.14, -0.23, 0.250),
        (0.24, -0.15, 0.235),
    ]
    bm_back = tl.bm_tube_curve(back_pts, [(0.056, 0.105), (0.062, 0.115), (0.066, 0.120), (0.062, 0.115), (0.056, 0.105)], segments=10, cap_ends=True)
    cushion_parts.append(tl.create_part("BackrestPad", bm_back, mats["matte"], "mint", bevel_width=0.0, smooth=True))

    # Clean smooth rolled cream bolster resting cleanly ABOVE BackrestPad & slightly wider (zero clipping/z-fighting!)
    trim_pts = [
        (-0.235, -0.155, 0.352),
        (-0.14, -0.23, 0.378),
        (0.0, -0.26, 0.388),
        (0.14, -0.23, 0.378),
        (0.235, -0.155, 0.352),
    ]
    bm_trim = tl.bm_tube_curve(trim_pts, [(0.072, 0.044), (0.078, 0.048), (0.082, 0.052), (0.078, 0.048), (0.072, 0.044)], segments=10, cap_ends=True)
    cushion_parts.append(tl.create_part("BackrestTrim", bm_trim, mats["matte"], "cream", bevel_width=0.0, smooth=True))

    for rx in (-0.12, 0.0, 0.12):
        bm_stud = half_outside(tl.bm_sphere(0.020, u_segs=8, v_segs=4, center=(rx, -0.326, 0.255)), 1, -0.326, -1.0)
        frame_parts.append(tl.create_part("BackStud", bm_stud, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Brass arm that holds the sign out from under the backrest
    x, y, foot = SEAT_SIGN_FOOT
    arm = [(0.16, -0.20, 0.10), (0.40, y, 0.10), (0.66, y, 0.20), (x, y, 0.36), SEAT_SIGN_FOOT]
    frame_parts.append(tl.create_part("SignArm", tl.bm_soft_tube(arm, [0.024, 0.024, 0.022, 0.020, 0.020], 6, 2, round_ends=False), mats["metal"], "gold", bevel_width=0.0))
    frame_parts.append(tl.create_part("SignCollar", tl.bm_sphere(0.032, 8, 4, center=SEAT_SIGN_FOOT), mats["metal"], "gold", bevel_width=0.0))

    objs = [
        tl.join_objects(cushion_parts, "SeatCushion", max_tris=4200),
        tl.join_objects(frame_parts, "SeatFrame", max_tris=4200),
    ] + [seat_sign(player, mats) for player in range(len(SEAT_SIGNS))]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_broom_seat.glb"), objs)


def build_arcane_horn():
    """prop_arcane_horn.glb: Clamp, separate Bell (pivot (0,0,0) facing +Y), separate Bulb (at (0,-0.21,0))."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    clamp_parts, bell_parts, bulb_parts = [], [], []

    # 1. Clamp (mounting bracket below horn)
    bm_cl = tl.bm_cylinder(0.032, 0.032, 0.28, segments=12, center=(-0.10, -0.02, -0.08), rot_euler=(0.0, 1.05, 0.0))
    clamp_parts.append(tl.create_part("ClampArm", bm_cl, mats["metal"], "slate", bevel_width=0.0, smooth=True))
    bm_ring = tl.bm_torus(0.046, 0.015, major_segs=14, minor_segs=4, center=(0.0, -0.02, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    clamp_parts.append(tl.create_part("ClampCollar", bm_ring, mats["metal"], "slate_dark", bevel_width=0.0, smooth=True))

    # 2. Bell (pivot (0,0,0): coiled brass bugle curl + flared brass bell toward +Y + dark inner throat)
    bell_prof = [
        (0.028, -0.14),
        (0.034, -0.02),
        (0.046, 0.12),
        (0.085, 0.21),
        (0.165, 0.29),
        (0.190, 0.315),
        (0.160, 0.325),
        (0.135, 0.285),
        (0.001, 0.275),
    ]
    bm_bell = tl.bm_lathe(bell_prof, segments=22, center=(0.0, 0.0, 0.0), rot_euler=(-math.pi * 0.5, 0.0, 0.0))
    bell_parts.append(tl.create_part("HornBell", bm_bell, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Curled horn loop coil
    bm_curl = tl.bm_torus(0.080, 0.026, major_segs=20, minor_segs=8, center=(0.0, -0.08, 0.06), rot_euler=(0.0, math.pi * 0.5, 0.0))
    bell_parts.append(tl.create_part("HornCurl", bm_curl, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    # Dark wood inner throat disk
    bm_thr = tl.bm_cylinder(0.145, 0.145, 0.015, segments=18, center=(0.0, 0.285, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    bell_parts.append(tl.create_part("HornThroat", bm_thr, mats["matte"], "wood_dark", bevel_width=0.0, smooth=True))

    # 3. Bulb (centered at (0, -0.21, 0) Blender / (0, 0, +0.21) Godot so tween squash scales cleanly)
    bulb_prof = [
        (0.001, -0.125),
        (0.068, -0.105),
        (0.102, -0.035),
        (0.095, 0.045),
        (0.052, 0.100),
        (0.034, 0.125),
        (0.001, 0.130),
    ]
    bm_bulb = tl.bm_lathe(bulb_prof, segments=18, center=(0.0, 0.0, 0.0), rot_euler=(-math.pi * 0.5, 0.0, 0.0))
    bulb_parts.append(tl.create_part("SqueezeBulb", bm_bulb, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))
    bm_fer = tl.bm_torus(0.038, 0.012, major_segs=14, minor_segs=3, center=(0.0, 0.105, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0), outer_only=True)
    bulb_parts.append(tl.create_part("BulbFerrule", bm_fer, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    objs = [
        tl.join_objects(clamp_parts, "Clamp", max_tris=4200),
        tl.join_objects(bell_parts, "Bell", max_tris=4200),
        tl.join_objects(bulb_parts, "Bulb", location=(0.0, -0.21, 0.0), max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_arcane_horn.glb"), objs)


def build_bait_chicken():
    """prop_bait_chicken.glb: hilarious chunky wind-up rubber hen, facing +Y, separate Key at (0,-0.24,0.03)."""
    tl.clear_scene()
    atlas = tl.load_atlas()
    mats = tl.make_toy_materials(atlas)
    body_parts, key_parts = [], []

    # 1. Body: seamless sculpted organic rubber hen (tail -> plump belly -> arched neck -> head)
    hen_pts = [
        (0.0, -0.25, 0.19),
        (0.0, -0.17, 0.09),
        (0.0, -0.03, 0.02),
        (0.0, 0.11, 0.06),
        (0.0, 0.17, 0.22),
        (0.0, 0.19, 0.38),
        (0.0, 0.19, 0.45),
    ]
    hen_rads = [
        (0.055, 0.095),
        (0.145, 0.130),
        (0.195, 0.168),
        (0.170, 0.155),
        (0.088, 0.088),
        (0.112, 0.112),
        (0.065, 0.055),
    ]
    bm_hen = tl.bm_tube_curve(hen_pts, hen_rads, segments=16, cap_ends=True)
    body_parts.append(tl.create_part("HenBody", bm_hen, mats["matte"], "yellow_mkt", bevel_width=0.0, smooth=True))

    # Flared plump wing feathers on left & right
    for side in (-1.0, 1.0):
        w_pts = [
            (side * 0.17, 0.05, 0.06),
            (side * 0.22, -0.05, 0.04),
            (side * 0.19, -0.16, 0.07),
        ]
        bm_w = tl.bm_tube_curve(w_pts, [(0.038, 0.085), (0.042, 0.095), (0.022, 0.055)], segments=10, cap_ends=True)
        body_parts.append(tl.create_part(f"Wing_{side}", bm_w, mats["matte"], "yellow_mkt_light", bevel_width=0.0, smooth=True))

    # Sculpted triple red comb on crown + floppy wattle under beak
    for cy, cz, cr in [(0.23, 0.50, 0.045), (0.18, 0.525, 0.055), (0.13, 0.495, 0.042)]:
        bm_c = tl.bm_sphere(cr, u_segs=10, v_segs=8, scale=(0.55, 1.0, 1.35), center=(0.0, cy, cz))
        body_parts.append(tl.create_part("CombLobe", bm_c, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))
    bm_wat = tl.bm_sphere(0.045, u_segs=10, v_segs=8, scale=(0.65, 0.75, 1.45), center=(0.0, 0.28, 0.30))
    body_parts.append(tl.create_part("Wattle", bm_wat, mats["matte"], "promo_red", bevel_width=0.0, smooth=True))

    # Expressive wide goofy eyes + pupils
    for side in (-1.0, 1.0):
        bm_scl = tl.bm_sphere(0.038, u_segs=10, v_segs=8, scale=(0.9, 0.55, 1.05), center=(side * 0.068, 0.275, 0.42))
        body_parts.append(tl.create_part(f"EyeWhite_{side}", bm_scl, mats["matte"], "cream_light", bevel_width=0.0, smooth=True))
        bm_pup = tl.bm_sphere(0.020, u_segs=8, v_segs=6, scale=(0.9, 0.5, 1.0), center=(side * 0.072, 0.294, 0.422))
        body_parts.append(tl.create_part(f"EyePupil_{side}", bm_pup, mats["matte"], "indigo_dark", bevel_width=0.0, smooth=True))

    # Open shouting golden beak pointing +Y
    bm_bk1 = tl.bm_cylinder(0.044, 0.008, 0.11, segments=12, center=(0.0, 0.33, 0.39), rot_euler=(-1.35, 0.0, 0.0))
    bm_bk2 = tl.bm_cylinder(0.036, 0.008, 0.09, segments=12, center=(0.0, 0.32, 0.345), rot_euler=(-1.85, 0.0, 0.0))
    body_parts.append(tl.create_part("UpperBeak", bm_bk1, mats["matte"], "amber", bevel_width=0.0, smooth=True))
    body_parts.append(tl.create_part("LowerBeak", bm_bk2, mats["matte"], "amber_dark", bevel_width=0.0, smooth=True))

    # Chunky webbed golden feet resting near z=-0.18
    for side in (-1.0, 1.0):
        bm_ft = tl.bm_box((0.12, 0.17, 0.042), center=(side * 0.095, 0.03, -0.165), rot_euler=(0.0, 0.0, side * -0.18))
        body_parts.append(tl.create_part(f"Foot_{side}", bm_ft, mats["matte"], "amber", bevel_width=0.014, bevel_segments=1))

    # 2. Key (wind-up brass key at location (0, -0.24, 0.03) rotating around local -Y/Z)
    bm_sh = tl.bm_cylinder(0.018, 0.018, 0.13, segments=10, center=(0.0, -0.065, 0.0), rot_euler=(math.pi * 0.5, 0.0, 0.0))
    key_parts.append(tl.create_part("KeyShaft", bm_sh, mats["metal"], "gold", bevel_width=0.0, smooth=True))
    for side in (-1.0, 1.0):
        bm_kr = tl.bm_torus(0.046, 0.014, major_segs=16, minor_segs=6, center=(side * 0.052, -0.145, 0.0), rot_euler=(0.0, 0.0, 0.0))
        key_parts.append(tl.create_part(f"KeyRing_{side}", bm_kr, mats["metal"], "gold", bevel_width=0.0, smooth=True))

    objs = [
        tl.join_objects(body_parts, "Body", max_tris=4200),
        tl.join_objects(key_parts, "Key", location=(0.0, -0.24, 0.03), max_tris=4200),
    ]
    return tl.export_glb(os.path.join(tl.MODELS_DIR, "prop_bait_chicken.glb"), objs)


def main():
    builds = (build_winch, build_broom_anchor, build_broom_shield, build_broom_halo, build_broom_seat, build_arcane_horn, build_bait_chicken)
    print(f"[PROPS DONE] tris: { {build.__name__: build() for build in builds} }")


if __name__ == "__main__":
    main()
