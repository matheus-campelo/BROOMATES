"""The 4 broom GLBs in assets/models/ (each mesh <= 4,200 tris, each broom <= 12,000).

Blender +Y is the nose, which is -Z in Godot. Besides its meshes each GLB carries empties that
say where the game puts what every broom shares: WinchMount, HornMount, ShieldMount and
AnchorMount. The origin of Basket is the middle of its floor: there it leans, and there the
cargo lies. Rim, inside it, is the inner corner of its walls at the back right, at their top, for the game to know
what fits in.
"""

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(__file__))
import toy_lib as tl

# Past the back of the rearmost seat, which ends 1.55 m behind the middle.
BASKET_Y = -2.0
BASKET_DEPTH = 0.84
# The straw starts here, at the cinch.
CINCH_Y = -1.30
# The neck of every winch is this far ahead of the tip of the nose that it plugs into.
WINCH_REACH = 0.24


class Kit:
    """The parts of one broom, by the mesh they end up in."""

    def __init__(self):
        tl.clear_scene()
        self.mats = tl.make_toy_materials(tl.load_atlas())
        self.meshes = {}
        self.mounts = []

    def add(self, mesh, bm, color, finish="matte", bevel=0.0):
        part = tl.create_part(f"{mesh}Part", bm, self.mats[finish], color, bevel_width=bevel, bevel_segments=1)
        self.meshes.setdefault(mesh, []).append(part)

    def tube(self, mesh, points, radii, color, finish="matte", segments=10, steps=3):
        self.add(mesh, tl.bm_soft_tube(points, radii, segments, steps), color, finish)

    def box(self, mesh, size, center, color, finish="matte", bevel=0.012, turn=(0.0, 0.0, 0.0)):
        self.add(mesh, tl.bm_box(size, center, turn), color, finish, bevel)

    def ball(self, mesh, radius, center, color, finish="metal", scale=(1.0, 1.0, 1.0)):
        segments, rings = (12, 8) if radius > 0.04 else (8, 5)
        self.add(mesh, tl.bm_sphere(radius, segments, rings, scale, center), color, finish)

    def mount(self, name, at, parent=None):
        empty = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(empty)
        empty.location = at
        empty.parent = parent
        self.mounts.append(empty)
        return empty

    def export(self, name, basket_z, rim):
        joined = [tl.join_objects(parts, mesh, max_tris=4200) for mesh, parts in self.meshes.items()]
        basket = self.mount("Basket", (0.0, BASKET_Y, basket_z))
        next(part for part in joined if part.name == "BasketMesh").parent = basket
        self.mount("Rim", rim, basket)
        print(f"[{name}]", {part.name: tl.count_tris(part) for part in joined})
        return tl.export_glb(os.path.join(tl.MODELS_DIR, f"veh_broom_{name}.glb"), joined + self.mounts)


# ---------------------------------------------------------------------------
# Straw
# ---------------------------------------------------------------------------

def _ellipse(half_w, half_h, count, power=2.0):
    """Evenly spaced angles around an ellipse; a higher power makes it a rounded box."""
    def point(angle):
        c, s = math.cos(angle), math.sin(angle)
        return (half_w * math.copysign(abs(c) ** (2.0 / power), c), half_h * math.copysign(abs(s) ** (2.0 / power), s))

    fine = [2.0 * math.pi * i / 360.0 for i in range(361)]
    walked = [0.0]
    for a, b in zip(fine, fine[1:]):
        walked.append(walked[-1] + math.dist(point(a), point(b)))
    angles, at = [], 0
    for i in range(count):
        target = walked[-1] * i / count
        while walked[at + 1] < target:
            at += 1
        angles.append(fine[at] + (fine[at + 1] - fine[at]) * (target - walked[at]) / (walked[at + 1] - walked[at]))
    return angles


def _hoop(half_w, half_h, center, thick, along, count=32, sides=6, power=2.0, wave=0.0, waves=0, phase=0.0, outer_only=False):
    """A closed rope around an oval in the XZ plane, thick outwards and along Y."""
    rings = []
    for angle in _ellipse(half_w, half_h, count, power):
        c, s = math.cos(angle), math.sin(angle)
        out = wave * math.cos(waves * angle + phase)
        x = (half_w + out) * math.copysign(abs(c) ** (2.0 / power), c)
        z = (half_h + out) * math.copysign(abs(s) ** (2.0 / power), s)
        nx, nz = c / half_w, s / half_h
        length = math.hypot(nx, nz)
        nx, nz = nx / length, nz / length
        rings.append([
            (center[0] + x + nx * thick * math.cos(a), center[1] + along * math.sin(a), center[2] + z + nz * thick * math.cos(a))
            for a in tl.ring_profile(sides, outer_only)
        ])
    return tl.bm_loft(rings, closed=True, open_rings=outer_only)


def _laid_flat(bm):
    """What was built around Y stands around Z instead."""
    for v in bm.verts:
        x, y, z = v.co
        v.co = (x, z, -y)
    return bm


def add_straw(kit, shape, length, locks, colors, core_color, tip=lambda angle, index: 1.0, twist=0.0, core_share=0.86, sides=8, rings=9):
    """Broad overlapping locks around one body, each round across and round at its tip.

    shape: rows of (share of the length, half width, half height, x, z), from the cinch back.
    tip: how much of the length the lock at that angle reaches.
    """
    path = tl.smooth_path(shape, 8)

    def at(share):
        share = min(max(share, path[0][0]), path[-1][0])
        for a, b in zip(path, path[1:]):
            if share <= b[0]:
                t = (share - a[0]) / max(b[0] - a[0], 1e-6)
                return [p + (q - p) * t for p, q in zip(a, b)][1:]
        return path[-1][1:]

    middle = at(0.6)
    for index, start in enumerate(_ellipse(middle[0], middle[1], locks)):
        reach = tip(start, index)
        skin = []
        for ring in range(rings):
            # Closer together at the tip, where the lock turns round.
            share = 1.0 - (1.0 - ring / (rings - 1)) ** 1.5
            half_w, half_h, x, z = at(share * reach)
            angle = start + twist * share
            c, s = math.cos(angle), math.sin(angle)
            nx, nz = c / half_w, s / half_h
            norm = math.hypot(nx, nz)
            nx, nz = nx / norm, nz / norm
            around = math.pi * (half_w + half_h) / locks
            end = max((share - 0.62) / 0.38, 0.0)
            narrow = math.sqrt(max(1.0 - end * end, 0.0)) * 0.97 + 0.03
            wide = around * 1.22 * narrow
            thick = min(around * 0.62, half_h * 0.55) * narrow
            px, pz = x + half_w * c - nx * thick * 0.55, z + half_h * s - nz * thick * 0.55
            y = CINCH_Y - length * share * reach
            skin.append([
                (px - nz * wide * math.cos(a) + nx * thick * math.sin(a), y, pz + nx * wide * math.cos(a) + nz * thick * math.sin(a))
                for a in (2.0 * math.pi * i / sides for i in range(sides))
            ])
        kit.add("Bristles", tl.bm_loft(skin), colors[index % len(colors)])

    core = []
    for ring in range(6):
        share = ring / 5.0 * core_share
        half_w, half_h, x, z = at(share)
        shrink = 0.80 if ring < 5 else 0.45
        core.append([
            (x + half_w * shrink * math.cos(a), CINCH_Y - length * share, z + half_h * shrink * math.sin(a))
            for a in (2.0 * math.pi * i / 12 for i in range(12))
        ])
    kit.add("Bristles", tl.bm_loft(core), core_color)
    return at


def add_binding(kit, at, length, share, color, thick=0.022, turns=3, finish="matte"):
    """Rope or band around the straw, that far down it."""
    for turn in range(turns):
        place = share + (turn - (turns - 1) * 0.5) * thick * 1.9 / length
        half_w, half_h, x, z = at(max(place, 0.0))
        kit.add("Bristles", _hoop(half_w, half_h, (x, CINCH_Y - length * place, z), thick, thick, 20, 3, outer_only=True), color, finish)


# ---------------------------------------------------------------------------
# What they share in kind, each with its own size and colors
# ---------------------------------------------------------------------------

def add_rack(kit, basket_z, half_w, color, finish="matte", radius=0.034):
    """Two arms from the shaft to under the basket, and the two cross bars that its rockers roll on."""
    low = basket_z - 0.135
    for side in (-1.0, 1.0):
        kit.tube("Hardware", [
            (side * 0.05, -1.10, 0.02),
            (side * half_w * 0.8, -1.30, low * 0.55),
            (side * half_w, -1.56, low - 0.01),
            (side * half_w, -2.0, low),
            (side * half_w, -2.36, low),
        ], [radius] * 5, color, finish, 7, 2)
    for y in (-1.70, -2.30):
        kit.tube("Hardware", [(-half_w - 0.05, y, low + 0.02), (half_w + 0.05, y, low + 0.02)], [radius * 0.9] * 2, color, finish, 6, 1)


def add_rockers(kit, color, finish="matte", radius=0.27, drop=0.10):
    """The half moons under the basket, in its own space."""
    for y in (0.30, -0.30):
        outline = [(radius * math.cos(a), drop * math.sin(a) - 0.02)
                   for a in (math.pi + math.pi * i / 10.0 for i in range(11))]
        kit.add("BasketMesh", tl.bm_prism(outline, -0.03, 0.03, (0.0, y, 0.0), (math.pi * 0.5, 0.0, 0.0)), color, finish, 0.008)


def add_pennant(kit, at, height, color, emblem="gold", mast="wood_dark", reach=0.58):
    """A mast on a corner of the basket, so the flag shows from far away how much it leans."""
    x, y, z = at
    kit.tube("BasketMesh", [(x, y, z), (x, y, z + height)], [0.022, 0.016], mast, "matte", 8, 1)
    kit.ball("BasketMesh", 0.034, (x, y, z + height + 0.02), "gold")
    top = z + height - 0.12
    kit.tube("BasketMesh", [
        (x, y - 0.01, top), (x + 0.04, y - reach * 0.25, top - 0.005), (x - 0.03, y - reach * 0.55, top - 0.015),
        (x + 0.025, y - reach * 0.82, top - 0.025), (x, y - reach, top - 0.03),
    ], [(0.013, 0.108), (0.013, 0.094), (0.012, 0.066), (0.010, 0.034), (0.006, 0.010)], color, "matte", 8, 2)
    kit.box("BasketMesh", (0.040, 0.075, 0.075), (x + 0.03, y - reach * 0.22, top), emblem, "metal", 0.006, (math.pi * 0.25, 0.0, 0.0))


def add_lantern(kit, mesh, at, cap="mint", glow="amber_light", size=1.0, frame="gold"):
    """Hangs from at."""
    x, y, z = at
    kit.tube(mesh, [(x, y, z), (x, y, z - 0.09 * size)], [0.012 * size] * 2, frame, "metal", 5, 1)
    kit.add(mesh, tl.bm_lathe([(0.001, 0.10 * size), (0.035 * size, 0.09 * size), (0.055 * size, 0.045 * size),
                               (0.125 * size, 0.0), (0.118 * size, -0.02 * size), (0.001, -0.02 * size)], 12,
                              (x, y, z - 0.17 * size)), cap)
    bulb = z - 0.26 * size
    kit.add(mesh, tl.bm_sphere(0.082 * size, 10, 5, (1.0, 1.0, 1.15), (x, y, bulb)), glow, "emissive")
    for turn in range(4):
        angle = math.pi * 0.25 + math.pi * 0.5 * turn
        c, s = math.cos(angle), math.sin(angle)
        kit.tube(mesh, [(x + c * 0.10 * size, y + s * 0.10 * size, bulb + 0.08 * size),
                        (x + c * 0.113 * size, y + s * 0.113 * size, bulb),
                        (x + c * 0.07 * size, y + s * 0.07 * size, bulb - 0.095 * size)],
                 [0.011 * size] * 3, frame, "metal", 4, 1)
    kit.add(mesh, tl.bm_lathe([(0.001, -0.06 * size), (0.03 * size, -0.03 * size), (0.085 * size, 0.0),
                               (0.085 * size, 0.022 * size), (0.001, 0.022 * size)], 10,
                              (x, y, bulb - 0.105 * size)), frame, "metal")


def add_nose(kit, path, radii, color, collar, segments=12, steps=3):
    """The shaft up to the tip that the winch plugs into, which has to point straight ahead."""
    kit.tube("Handle", path, radii, color, "matte", segments, steps)
    tip = path[-1]
    for back in (0.05, 0.13):
        kit.add("Handle", tl.bm_torus(radii[-1] + 0.006, 0.018, 14, 3, (tip[0], tip[1] - back, tip[2]), (math.pi * 0.5, 0.0, 0.0), outer_only=True), collar, "metal")
    kit.mount("WinchMount", (tip[0], tip[1] + WINCH_REACH, tip[2]))


# ---------------------------------------------------------------------------
# The four
# ---------------------------------------------------------------------------

def build_apprentice():
    """A crooked branch, a round bundle of straw and a wicker basket."""
    kit = Kit()
    basket_z = 0.30
    add_nose(kit, [
        (0.0, -1.52, -0.02), (0.02, -1.10, 0.0), (0.03, -0.70, 0.02), (-0.02, -0.25, -0.02), (-0.03, 0.25, 0.0),
        (0.02, 0.75, 0.02), (0.03, 1.15, 0.0), (0.0, 1.48, 0.04), (-0.02, 1.76, 0.17), (0.0, 2.05, 0.21),
    ], [0.060, 0.070, 0.086, 0.068, 0.080, 0.090, 0.078, 0.094, 0.076, 0.070], "wood", "wood_dark", 11, 2)
    for x, y, z, r in ((0.03, -0.70, 0.02, 0.088), (-0.03, 0.25, 0.0, 0.084), (0.02, 0.75, 0.02, 0.092)):
        kit.add("Handle", tl.bm_torus(r, 0.017, 14, 3, (x, y, z), (math.pi * 0.5, 0.0, 0.25), outer_only=True), "wood_dark")
    # A branch that nobody sawed off, still with leaves.
    kit.tube("Handle", [(-0.05, 1.42, 0.06), (-0.14, 1.52, 0.15), (-0.17, 1.66, 0.28), (-0.15, 1.74, 0.42)],
             [0.046, 0.036, 0.026, 0.016], "wood", "matte", 7, 2)
    for (x, y, z), (dx, dy, dz) in (((-0.15, 1.74, 0.41), (0.06, 0.10, 0.14)), ((-0.152, 1.73, 0.40), (-0.10, 0.10, 0.08)), ((-0.17, 1.66, 0.28), (-0.15, -0.03, 0.06))):
        kit.tube("Handle", [(x + dx * t, y + dy * t, z + dz * t) for t in (0.0, 0.35, 0.7, 1.05)],
                 [(0.007, 0.007), (0.050, 0.014), (0.046, 0.013), (0.006, 0.005)], "mint", "matte", 6, 1)
    # Pilot's grip: cord.
    for i in range(4):
        kit.add("Handle", tl.bm_torus(0.084, 0.019, 14, 3, (0.028, 1.02 + 0.038 * i, 0.008), (math.pi * 0.5, 0.0, 0.0), outer_only=True), "terracotta_dark")

    shape = [(0.0, 0.105, 0.100, 0.0, -0.02), (0.16, 0.175, 0.155, 0.0, -0.03), (0.42, 0.275, 0.215, 0.01, -0.06),
             (0.70, 0.295, 0.220, 0.03, -0.12), (1.0, 0.215, 0.160, 0.05, -0.18)]
    at = add_straw(kit, shape, 1.44, 13, ["yellow_mkt", "yellow_mkt_light", "yellow_mkt", "yellow_mkt_dark"], "yellow_mkt_dark",
                   lambda angle, i: 1.0 - 0.07 * (i % 3), twist=0.30, rings=8)
    add_binding(kit, at, 1.44, 0.03, "terracotta_dark", 0.024, 3)
    add_binding(kit, at, 1.44, 0.20, "mint", 0.024, 2)

    add_rack(kit, basket_z, 0.20, "wood_dark")
    add_rockers(kit, "wood_dark")
    half_w, half_d = 0.64, BASKET_DEPTH * 0.5
    kit.add("BasketMesh", _laid_flat(tl.bm_loft([
        [(half_w * s * math.copysign(abs(math.cos(a)) ** 0.72, math.cos(a)), y, half_d * s * math.copysign(abs(math.sin(a)) ** 0.72, math.sin(a)))
         for a in (2.0 * math.pi * i / 28 for i in range(28))]
        for y, s in ((0.05, 0.93), (0.0, 0.95))])), "gold_dark")
    for row, (z, color) in enumerate(((-0.01, "wood_dark"), (0.055, "gold_dark"), (0.11, "wood_light"), (0.165, "gold_dark"))):
        kit.add("BasketMesh", _laid_flat(_hoop(half_w * (0.93 + 0.03 * row), half_d * (0.93 + 0.03 * row), (0.0, -z, 0.0), 0.030, 0.034,
                                           28, 5, 2.8, 0.011, 7, math.pi * row)), color)
    kit.add("BasketMesh", _laid_flat(_hoop(half_w * 1.04, half_d * 1.04, (0.0, -0.225, 0.0), 0.040, 0.036, 32, 6, 2.8)), "wood_dark")
    for side in (-1.0, 1.0):
        kit.tube("BasketMesh", [(side * 0.64, -0.13, 0.22), (side * 0.72, -0.10, 0.30), (side * 0.74, 0.0, 0.33), (side * 0.72, 0.10, 0.30), (side * 0.64, 0.13, 0.22)],
                 [0.022] * 5, "terracotta_dark", "matte", 6, 2)
    add_pennant(kit, (0.52, -0.34, 0.0), 0.86, "mint")

    kit.tube("Hardware", [(0.0, 1.66, 0.12), (0.10, 1.70, 0.10), (0.17, 1.73, 0.03)], [0.018, 0.016, 0.014], "slate", "metal", 8)
    add_lantern(kit, "Lantern", (0.17, 1.73, 0.03))
    kit.mount("AnchorMount", (0.0, 1.20, -0.04))
    kit.mount("HornMount", (0.27, 1.42, 0.20))
    kit.mount("ShieldMount", (0.0, 2.10, 0.55))
    return kit.export("apprentice", basket_z, (half_w - 0.02, 0.02 - half_d, 0.26))


def build_reinforced():
    """A beam with iron bands on sledge runners, a flat barn broom and a crate."""
    kit = Kit()
    basket_z = 0.30
    add_nose(kit, [(0.0, -1.50, 0.0), (0.0, -0.60, 0.0), (0.0, 0.60, 0.0), (0.0, 1.40, 0.02), (0.0, 1.74, 0.13), (0.0, 2.05, 0.19)],
             [0.098, 0.100, 0.100, 0.100, 0.092, 0.080], "wood_dark", "slate")
    for y in (-0.86, 0.0, 0.80, 1.36):
        kit.add("Hardware", tl.bm_cylinder(0.118, 0.118, 0.085, 16, (0.0, y, 0.004), (math.pi * 0.5, 0.0, 0.0)), "slate", "metal", 0.010)
        for side in (-1.0, 1.0):
            kit.ball("Hardware", 0.022, (side * 0.118, y, 0.004), "gold")

    # The runners meet in front as a bumper, clear of the hook.
    for side in (-1.0, 1.0):
        kit.tube("Runners", [(side * 0.34, -1.16, -0.20), (side * 0.34, -0.95, -0.27), (side * 0.34, 0.30, -0.27), (side * 0.34, 1.20, -0.27),
                             (side * 0.36, 1.62, -0.19), (side * 0.35, 1.90, 0.02), (side * 0.22, 2.02, 0.19), (0.0, 2.05, 0.24)],
                 [(0.046, 0.032)] * 7 + [(0.040, 0.032)], "slate", "metal", 8, 3)
        for y in (-0.86, 0.0, 0.80):
            kit.tube("Runners", [(side * 0.09, y, 0.0), (side * 0.25, y, -0.07), (side * 0.34, y, -0.25)], [0.036, 0.032, 0.034], "wood", "matte", 8, 2)
            kit.add("Runners", tl.bm_torus(0.046, 0.015, 10, 5, (side * 0.34, y, -0.255), (0.0, 0.0, 0.0)), "gold", "metal")

    shape = [(0.0, 0.130, 0.115, 0.0, 0.0), (0.18, 0.225, 0.135, 0.0, -0.02), (0.45, 0.400, 0.150, 0.0, -0.05),
             (0.75, 0.490, 0.155, 0.0, -0.10), (1.0, 0.520, 0.140, 0.0, -0.15)]
    at = add_straw(kit, shape, 1.34, 18, ["yellow_mkt", "yellow_mkt_light", "yellow_mkt_dark"], "yellow_mkt_dark",
                   lambda angle, i: 1.0 - 0.02 * (i % 2))
    add_binding(kit, at, 1.34, 0.04, "slate_dark", 0.034, 2, "metal")
    add_binding(kit, at, 1.34, 0.34, "terracotta_dark", 0.020, 1)
    add_binding(kit, at, 1.34, 0.50, "terracotta_dark", 0.020, 1)

    add_rack(kit, basket_z, 0.27, "slate", "metal", 0.038)
    add_rockers(kit, "slate_dark", "metal", 0.30)
    half_w, half_d = 0.75, BASKET_DEPTH * 0.5
    for i in range(4):
        kit.box("BasketMesh", (half_w * 2.0, half_d * 0.5 - 0.012, 0.055), (0.0, -half_d + half_d * (0.25 + 0.5 * i), -0.028), "wood_dark", bevel=0.010)
    for z in (0.065, 0.19):
        for side in (-1.0, 1.0):
            kit.box("BasketMesh", (half_w * 2.0, 0.045, 0.105), (0.0, side * half_d, z), "wood", bevel=0.012)
            kit.box("BasketMesh", (0.045, half_d * 2.0, 0.105), (side * half_w, 0.0, z), "wood", bevel=0.012)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            kit.box("BasketMesh", (0.13, 0.055, 0.33), (sx * (half_w - 0.035), sy * (half_d + 0.008), 0.105), "slate_dark", "metal", 0.010)
            kit.box("BasketMesh", (0.055, 0.13, 0.33), (sx * (half_w + 0.008), sy * (half_d - 0.035), 0.105), "slate_dark", "metal", 0.010)
            for z in (0.0, 0.205):
                kit.ball("BasketMesh", 0.020, (sx * (half_w - 0.035), sy * (half_d + 0.040), z), "gold")
        kit.tube("BasketMesh", [(sx * 0.78, -0.13, 0.20), (sx * 0.86, -0.08, 0.13), (sx * 0.86, 0.08, 0.13), (sx * 0.78, 0.13, 0.20)], [0.020] * 4, "cream_dark", "matte", 8, 2)
    add_pennant(kit, (-0.66, -0.34, 0.0), 0.92, "promo_red")

    # One lamp low on the left, in a guard.
    kit.add("Lantern", tl.bm_lathe([(0.001, -0.11), (0.06, -0.10), (0.11, -0.04), (0.125, 0.05), (0.105, 0.06), (0.001, 0.055)], 16,
                                   (-0.22, 1.86, 0.0), (-math.pi * 0.5, 0.0, 0.0)), "slate_dark", "metal")
    kit.add("Lantern", tl.bm_sphere(0.098, 14, 8, (1.0, 0.55, 1.0), (-0.22, 1.915, 0.0)), "amber_light", "emissive")
    kit.add("Lantern", tl.bm_torus(0.118, 0.018, 16, 6, (-0.22, 1.925, 0.0), (math.pi * 0.5, 0.0, 0.0)), "gold", "metal")
    for turn in (0.0, math.pi * 0.5):
        kit.add("Lantern", tl.bm_torus(0.112, 0.010, 14, 5, (-0.22, 1.90, 0.0), (0.0, math.pi * 0.5, 0.0) if turn else (0.0, 0.0, 0.0)), "slate", "metal")
    kit.mount("AnchorMount", (0.0, 1.20, -0.06))
    kit.mount("HornMount", (0.29, 1.52, 0.23))
    kit.mount("ShieldMount", (0.0, 2.12, 0.55))
    return kit.export("reinforced", basket_z, (half_w - 0.03, 0.03 - half_d, 0.27))


def build_caravel():
    """A little ship: open hull, curled stem, two side sails, a fish tail of straw and a stern gallery."""
    kit = Kit()
    basket_z = 0.32
    # y, half beam, height of the gunwale, depth of the keel
    lines = tl.smooth_path([
        (-1.52, 0.36, 0.10, -0.20), (-1.15, 0.47, 0.05, -0.34), (-0.55, 0.54, 0.01, -0.41), (0.15, 0.55, 0.0, -0.42),
        (0.80, 0.49, 0.02, -0.38), (1.35, 0.34, 0.09, -0.26), (1.72, 0.17, 0.18, -0.08), (1.92, 0.06, 0.26, 0.08),
    ], 3)

    def wall(line, turn, out=0.0):
        """A point of the section: 0 is the gunwale, 1 the keel."""
        y, beam, top, keel = line
        angle = turn * math.pi * 0.5
        return ((beam + out) * math.cos(angle) ** 0.55, top + (keel - out - top) * math.sin(angle) ** 1.15)

    sections = []
    for line in lines[:-1:2] + lines[-1:]:
        y, beam, top, keel = line
        right = [wall(line, i / 6.0) for i in range(7)]
        inner = max(beam - 0.05, 0.012)
        deck = max(top - 0.20, keel + 0.10) if beam > 0.25 else top - 0.03
        ring = [(x, y, z) for x, z in right] + [(-x, y, z) for x, z in reversed(right[:-1])]
        ring += [(-inner, y, top), (-inner * 0.96, y, deck), (0.0, y, deck), (inner * 0.96, y, deck), (inner, y, top)]
        sections.append(ring)
    kit.add("Hull", tl.bm_loft(sections), "wood", "matte")
    for turn, color, radius in ((0.0, "terracotta", 0.042), (0.34, "wood_light", 0.026), (0.58, "wood_dark", 0.026)):
        for side in (-1.0, 1.0):
            points = []
            for line in lines[::3]:
                x, z = wall(line, turn, 0.008)
                points.append((side * x, line[0], z))
            kit.tube("Hull", points, [radius] * len(points), color, "matte", 6, 1)
    keel = [(0.0, line[0], line[3] - 0.01) for line in lines[::3]]
    kit.tube("Hull", keel, [(0.030, 0.045)] * len(keel), "wood_dark", "matte", 7, 1)
    # The stem curls over the winch, which hangs from it.
    kit.tube("Hull", [(0.0, 1.66, -0.06), (0.0, 1.95, 0.20), (0.0, 2.10, 0.50), (0.0, 2.04, 0.78), (0.0, 1.88, 0.86), (0.0, 1.80, 0.75), (0.0, 1.88, 0.68)],
             [0.075, 0.078, 0.070, 0.058, 0.048, 0.040, 0.034], "terracotta", "matte", 9, 3)
    kit.ball("Hull", 0.060, (0.0, 1.90, 0.70), "gold")
    add_nose(kit, [(0.0, -1.50, 0.0), (0.0, -0.50, -0.01), (0.0, 0.60, -0.01), (0.0, 1.40, 0.04), (0.0, 1.78, 0.14), (0.0, 2.05, 0.18)],
             [0.070, 0.076, 0.076, 0.078, 0.074, 0.070], "wood_dark", "gold")

    # Side sails: a spar, and the cloth full of wind behind it.
    for side in (-1.0, 1.0):
        spar = [(side * 0.50, 0.30, 0.02), (side * 0.80, 0.12, 0.17), (side * 1.06, -0.12, 0.42)]
        kit.tube("Sails", spar, [0.030, 0.026, 0.020], "wood_dark", "matte", 7, 2)
        kit.ball("Sails", 0.032, spar[-1], "gold")
        rows = []
        for i in range(7):
            t = i / 6.0
            along = tl.smooth_path(spar, 6)
            front = along[min(int(round(t * (len(along) - 1))), len(along) - 1)]
            chord = 0.74 * (1.0 - t) ** 0.75 + 0.05
            row = []
            for j in range(6):
                u = j / 5.0
                belly = math.sin(math.pi * u) * 0.10 * (1.0 - t * 0.6)
                row.append((front[0] + side * belly * 0.5, front[1] - 0.01 - chord * u, front[2] - 0.05 * u - belly))
            rows.append(row + [(x, y, z - 0.018) for x, y, z in reversed(row)])
        kit.add("Sails", tl.bm_loft(rows), "cream_light")
        for t in (1, 3):
            row = rows[t]
            kit.tube("Sails", [(x, y, z + 0.006) for x, y, z in row[:6]], [(0.030, 0.012)] * 6, "terracotta", "matte", 4, 1)

    # Two lobes, longest at the sides and raised there like the tail of a fish.
    shape = [(0.0, 0.115, 0.105, 0.0, 0.0), (0.18, 0.200, 0.130, 0.0, -0.03), (0.45, 0.370, 0.145, 0.0, -0.08),
             (0.75, 0.570, 0.125, 0.0, -0.12), (1.0, 0.760, 0.095, 0.0, -0.08)]
    at = add_straw(kit, shape, 1.46, 17, ["yellow_mkt", "cream", "yellow_mkt_light"], "yellow_mkt_dark",
                   lambda angle, i: 0.70 + 0.30 * abs(math.cos(angle)) ** 1.3, core_share=0.56)
    add_binding(kit, at, 1.46, 0.03, "terracotta", 0.026, 2)
    add_binding(kit, at, 1.46, 0.22, "gold", 0.026, 1, "metal")

    add_rack(kit, basket_z, 0.28, "wood_dark", radius=0.038)
    add_rockers(kit, "wood_dark", radius=0.34)
    half_w, half_d = 0.86, BASKET_DEPTH * 0.5
    # A deck whose ends turn up like a ship's.
    deck = []
    for i in range(13):
        x = -half_w + 2.0 * half_w * i / 12.0
        lift = 0.07 * max(abs(x) / half_w - 0.72, 0.0) / 0.28
        deck.append([(x, -half_d, lift), (x, half_d, lift), (x, half_d, lift - 0.06), (x, -half_d, lift - 0.06)])
    kit.add("BasketMesh", tl.bm_loft(deck), "wood", bevel=0.010)
    for side in (-1.0, 1.0):
        rail = [(-half_w - 0.05, side * half_d, 0.33), (-half_w * 0.72, side * half_d, 0.235), (0.0, side * half_d, 0.215),
                (half_w * 0.72, side * half_d, 0.235), (half_w + 0.05, side * half_d, 0.33)]
        kit.tube("BasketMesh", rail, [0.034] * 5, "terracotta", "matte", 8, 2)
        kit.tube("BasketMesh", [(side * half_w, -half_d, 0.30), (side * half_w, half_d, 0.30)], [0.030] * 2, "terracotta", "matte", 8, 1)
        for i in range(5):
            x = -half_w * 0.72 + half_w * 0.36 * i
            kit.add("BasketMesh", tl.bm_lathe([(0.020, 0.0), (0.030, 0.05), (0.016, 0.10), (0.028, 0.15), (0.016, 0.22)], 7, (x, side * half_d, 0.0)), "gold", "metal")
        for end in (-1.0, 1.0):
            kit.add("BasketMesh", tl.bm_lathe([(0.040, 0.0), (0.040, 0.30), (0.052, 0.33), (0.030, 0.37), (0.044, 0.42), (0.001, 0.46)], 10,
                                          (side * half_w, end * half_d, -0.02)), "wood_dark")
    add_pennant(kit, (half_w, -half_d, 0.40), 0.66, "promo_red", reach=0.70)
    for side in (-1.0, 1.0):
        kit.tube("Lantern", [(side * 0.26, 1.46, 0.10), (side * 0.38, 1.50, 0.22), (side * 0.46, 1.52, 0.20)], [0.022, 0.020, 0.016], "gold", "metal", 8, 2)
        add_lantern(kit, "Lantern", (side * 0.46, 1.52, 0.20))
    kit.mount("AnchorMount", (-0.44, 1.18, 0.06))
    kit.mount("HornMount", (0.36, 1.18, 0.26))
    kit.mount("ShieldMount", (0.0, 2.16, 0.55))
    return kit.export("caravel", basket_z, (half_w - 0.05, 0.04 - half_d, 0.27))


def build_turbo():
    """A dart: two arcane jets with fins, a magnet on the nose and a comet of straw."""
    kit = Kit()
    basket_z = 0.30
    add_nose(kit, [(0.0, -1.50, 0.0), (0.0, -0.60, 0.0), (0.0, 0.60, 0.0), (0.0, 1.34, 0.01), (0.0, 1.72, 0.09), (0.0, 2.05, 0.12)],
             [0.086, 0.096, 0.100, 0.096, 0.084, 0.074], "indigo_dark", "gold")
    for side in (-1.0, 1.0):
        kit.tube("Handle", [(side * 0.090, -1.10, 0.0), (side * 0.104, 0.0, 0.0), (side * 0.100, 1.10, 0.01), (side * 0.076, 1.74, 0.09)],
                 [0.020] * 4, "gold", "metal", 8, 3)

        x, y, z = side * 0.58, -0.34, 0.0
        kit.tube("Turbines", [(side * 0.08, y + 0.05, 0.0), (side * 0.36, y, 0.0)], [(0.12, 0.036), (0.15, 0.044)], "slate_dark", "metal", 10, 2)
        kit.add("Turbines", tl.bm_lathe([(0.150, -0.50), (0.196, -0.34), (0.232, -0.08), (0.240, 0.14), (0.226, 0.34), (0.200, 0.42),
                                         (0.172, 0.40), (0.160, 0.28), (0.001, 0.26)], 20, (x, y, z), (-math.pi * 0.5, 0.0, 0.0)), "indigo", "metal")
        kit.add("Turbines", tl.bm_torus(0.200, 0.030, 18, 6, (x, y + 0.41, z), (math.pi * 0.5, 0.0, 0.0)), "gold", "metal")
        kit.add("Turbines", tl.bm_torus(0.240, 0.018, 18, 5, (x, y + 0.16, z), (math.pi * 0.5, 0.0, 0.0)), "indigo_light", "rune_indigo")
        kit.add("Turbines", tl.bm_torus(0.220, 0.018, 18, 5, (x, y - 0.18, z), (math.pi * 0.5, 0.0, 0.0)), "gold", "metal")
        for blade in range(6):
            angle = math.pi * blade / 3.0
            kit.box("Turbines", (0.052, 0.016, 0.15), (x + 0.085 * math.sin(angle), y + 0.33, z + 0.085 * math.cos(angle)), "slate_light", "metal", 0.0, (0.0, angle, 0.5))
        kit.ball("Turbines", 0.052, (x, y + 0.34, z), "gold", scale=(1.0, 1.6, 1.0))
        kit.add("Turbines", tl.bm_lathe([(0.145, 0.0), (0.128, 0.10), (0.075, 0.24), (0.001, 0.34)], 16, (x, y - 0.49, z), (math.pi * 0.5, 0.0, 0.0)), "amber_light", "emissive")
        kit.add("Turbines", tl.bm_torus(0.158, 0.026, 16, 6, (x, y - 0.50, z), (math.pi * 0.5, 0.0, 0.0)), "slate", "metal")
        # Swept fins, out and up.
        for lean in (0.30, 1.75):
            c, s = math.cos(lean), math.sin(lean)
            fin = []
            for reach, front, back in ((0.19, 0.10, -0.42), (0.34, -0.10, -0.54), (0.46, -0.34, -0.66), (0.50, -0.50, -0.68)):
                px, pz = x + side * s * reach, z + c * reach
                if lean > 1.0:
                    px, pz = x + side * math.sin(lean) * reach * 0.72, z + math.cos(lean) * reach * 0.72
                ox, oz = c * 0.018 * side, -s * 0.018
                fin.append([(px + ox, y + front, pz + oz), (px + ox, y + back, pz + oz), (px - ox, y + back, pz - oz), (px - ox, y + front, pz - oz)])
            kit.add("Turbines", tl.bm_loft(fin), "coral", bevel=0.008)

    shape = [(0.0, 0.130, 0.125, 0.0, 0.0), (0.16, 0.215, 0.175, 0.0, -0.01), (0.38, 0.250, 0.195, 0.0, -0.05),
             (0.70, 0.175, 0.145, 0.0, -0.10), (1.0, 0.050, 0.045, 0.0, -0.12)]
    at = add_straw(kit, shape, 1.66, 13, ["amber", "amber_light", "yellow_mkt_light", "amber"], "coral",
                   lambda angle, i: (1.0, 0.84, 0.92)[i % 3], twist=0.9)
    add_binding(kit, at, 1.66, 0.02, "gold", 0.034, 2, "metal")
    add_binding(kit, at, 1.66, 0.14, "coral", 0.026, 1)

    add_rack(kit, basket_z, 0.26, "slate", "metal", 0.036)
    add_rockers(kit, "gold", "metal", 0.34)
    half_w, half_d = 0.86, BASKET_DEPTH * 0.5
    kit.box("BasketMesh", (half_w * 2.0, half_d * 2.0, 0.06), (0.0, 0.0, -0.03), "indigo_dark", bevel=0.018)
    corner = 0.16
    for z, radius, color in ((0.03, 0.030, "slate"), (0.25, 0.034, "gold")):
        ring = []
        for cx, cy, first in ((1, 1, 0.0), (-1, 1, 0.5), (-1, -1, 1.0), (1, -1, 1.5)):
            for i in range(5):
                a = math.pi * (first + 0.5 * i / 4.0)
                ring.append((cx * (half_w - corner) + corner * math.cos(a), cy * (half_d - corner) + corner * math.sin(a), z))
        tube = []
        for i, (px, py, pz) in enumerate(ring):
            before, after = ring[i - 1], ring[(i + 1) % len(ring)]
            tx, ty = after[0] - before[0], after[1] - before[1]
            norm = math.hypot(tx, ty)
            tube.append([(px + ty / norm * radius * math.cos(a), py - tx / norm * radius * math.cos(a), pz + radius * math.sin(a))
                         for a in (2.0 * math.pi * k / 8 for k in range(8))])
        kit.add("BasketMesh", tl.bm_loft(tube, closed=True), color, "metal")
    for sx in (-1.0, -0.34, 0.34, 1.0):
        for sy in (-1.0, 1.0):
            x = sx * (half_w - (0.047 if abs(sx) == 1.0 else 0.0))
            y = sy * (half_d - (0.047 if abs(sx) == 1.0 else 0.0))
            kit.tube("BasketMesh", [(x, y, 0.0), (x, y, 0.25)], [0.024] * 2, "slate", "metal", 8, 1)
    for side in (-1.0, 1.0):
        kit.add("BasketMesh", tl.bm_soft_tube([(-half_w * 0.62, side * (half_d + 0.004), 0.135), (half_w * 0.62, side * (half_d + 0.004), 0.135)], [0.020] * 2, 8, 1), "indigo_light", "rune_indigo")
        kit.box("BasketMesh", (0.07, half_d * 1.1, 0.15), (side * (half_w + 0.01), 0.0, 0.13), "coral", bevel=0.022)
    add_pennant(kit, (0.78, -0.34, 0.0), 0.94, "indigo_light", mast="gold")

    # A horseshoe magnet behind the hook: its winch is the magnetic one.
    kit.tube("Hardware", [(-0.40, 2.28, 0.14), (-0.42, 2.02, 0.14), (-0.30, 1.78, 0.12), (0.0, 1.68, 0.10), (0.30, 1.78, 0.12), (0.42, 2.02, 0.14), (0.40, 2.28, 0.14)],
             [(0.058, 0.058)] * 7, "promo_red", "matte", 10, 3)
    for side in (-1.0, 1.0):
        kit.add("Hardware", tl.bm_cylinder(0.068, 0.068, 0.13, 14, (side * 0.400, 2.35, 0.14), (math.pi * 0.5, 0.0, 0.0)), "slate_light", "metal", 0.012)
        kit.add("Hardware", tl.bm_sphere(0.042, 10, 8, (1.0, 1.4, 1.0), (side * 0.11, 1.56, 0.07)), "amber_light", "emissive")
    kit.mount("AnchorMount", (0.0, 1.20, -0.06))
    kit.mount("HornMount", (0.28, 1.40, 0.20))
    kit.mount("ShieldMount", (0.0, 2.14, 0.50))
    return kit.export("turbo", basket_z, (half_w - 0.05, 0.05 - half_d, 0.28))


def main():
    built = {build.__name__: build() for build in (build_apprentice, build_reinforced, build_caravel, build_turbo)}
    print(f"[BROOMS DONE] tris: {built}")


if __name__ == "__main__":
    main()
