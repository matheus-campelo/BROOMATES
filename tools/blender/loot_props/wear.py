"""The GLB of one piece of loot, and the marks that hits leave on it.

An item GLB has one node for what every look has (under the name of the file), one for
each part that moves (Drawer, Engine, Toast), and the ones whose names end in Whole, Worn
or Scrap, which the game shows one look at a time (scenes/objects/loot/loot_wear.gd). Together
they stay within the 5,000 triangles of a prop (docs/CONTRACTS.md section 10).
"""

import math

from mathutils import Vector

from build_tier_tags import add_prism
from common import MAT_METAL, ToyBuilder, export_objects_glb


class LootModel:
    """One ToyBuilder per node: body, whole, worn, scrap and whatever part() names."""

    def __init__(self, stem):
        self.stem = stem
        self._parts = {}
        self.body = self.part(stem)
        self.whole = self.part("Whole")
        self.worn = self.part("Worn")
        self.scrap = self.part("Scrap")

    def part(self, name):
        return self._parts.setdefault(name, ToyBuilder(name))

    def export(self, mats):
        objects = [builder.to_object(mats, obj_name=name)
                   for name, builder in self._parts.items() if builder.bm.verts]
        return export_objects_glb(self.stem + ".glb", objects)


def at(x, y, z):
    return Vector((x, y, z))


def add_tape(builder, length, pos, rot=(0, 0, 0), width=0.05, color="cold_tile_light"):
    """A strip of duct tape along X, a little proud of the face under it."""
    builder.add_box((length, 0.008, width), color, pos=pos, rot=rot, bevel=0.0)
    builder.add_box((0.012, 0.010, width * 1.12), "cold_tile_base", pos=(
        Vector(pos) + ToyBuilder._xform(rot=rot) @ at(length * 0.5, 0, 0)), rot=rot, bevel=0.0)


def add_crack(builder, points, width=0.007, color="indigo_dark"):
    """A dark zigzag through points that lie on a face."""
    builder.add_tube_path(points, [width * 0.5] + [width] * (len(points) - 2) + [width * 0.3],
                          color, segs=4, cap_ends=False)


def add_spring(builder, start, end, radius=0.022, turns=3, color="cold_tile_light"):
    """A spring that hangs out of start, as far as end."""
    a, b = Vector(start), Vector(end)
    axis = (b - a).normalized()
    side = axis.cross(Vector((0.31, 0.95, 0.07))).normalized()
    other = axis.cross(side)
    steps = turns * 7
    points = []
    for i in range(steps + 1):
        angle = 2.0 * math.pi * turns * i / steps
        points.append(tuple(a.lerp(b, i / steps)
                            + (side * math.cos(angle) + other * math.sin(angle)) * radius))
    builder.add_tube_path(points, 0.006, color, segs=4, mat_idx=MAT_METAL)


def add_spill(builder, pos, size, color):
    """A puddle or a drop: size is its half extents."""
    builder.add_sphere(1.0, color, pos=pos, scale=size, u_segs=12, v_segs=6)


def add_shard(builder, corners_xz, y, color):
    """A splinter of glass on the XZ plane, which looks at +Y."""
    add_prism(builder, corners_xz, y, y - 0.012, color)
