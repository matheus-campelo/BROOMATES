"""A room of the market in two models: what has a collider, and what is only looks.

Shapes come from hub_final/kit.py, in the axes and metres of the Godot scenes: x right, y up, the
north door at -z. The shell of the room comes from world_batch2/toy_helpers.py, which works in
Blender's axes (north is +y).
"""

import math

import bpy
from mathutils import Euler, Matrix, Vector

import kit
import toy_helpers

KIND = {"ToyMatteAtlas": "matte", "ToyMetalHardware": "metal", "ToyEmissiveArcane": "emissive",
        "ToyEmissiveWarm": "emissive", "ToyGlassStylized": "glass"}
## docs/contracts/10-assets.md gives a module 60,000; signs, altar and props of the scene take the rest.
MOST_TRIANGLES = 48_000
## Another room stands 8 m from the middle, and its wall is 0.5 m thick: past this a piece shows inside it.
NEXT_ROOM_M = 8.47
THIN_M = 0.07


class Room:
    """put() is for pieces over a collider, dress() for the ones without."""

    def __init__(self, name):
        toy_helpers.reset_scene()
        self.name = name
        self.solid = toy_helpers.AssetBuilder(name)
        self.looks = toy_helpers.AssetBuilder(name + "_dressing")

    def put(self, group, parts):
        _take(self.solid, group, parts)

    def dress(self, parts):
        _take(self.looks, "Looks", parts)

    def save(self):
        self._stay_out_of_the_next_room()
        self._paint_the_shell()
        total = 0
        for builder in (self.solid, self.looks):
            for pieces in builder.buckets.values():
                for piece, _triangles in pieces:
                    _show(piece, True)
            total += builder.build_and_export(builder.name + ".glb")[1]
        print("%s: %d triangles" % (self.name, total))
        if total > MOST_TRIANGLES:
            raise RuntimeError("%s has %d triangles, over %d" % (self.name, total, MOST_TRIANGLES))

    def _stay_out_of_the_next_room(self):
        """The hoods of the shell reach 8.6 m, out of the wall of whatever room is beside."""
        for (group, _kind), pieces in self.solid.buckets.items():
            if group != "Exterior_Architecture":
                continue
            for piece, _triangles in pieces:
                for vertex in piece.data.vertices:
                    for axis in (0, 1):
                        there = vertex.co[axis] + piece.location[axis]
                        vertex.co[axis] = max(-NEXT_ROOM_M, min(NEXT_ROOM_M, there)) - piece.location[axis]

    def _paint_the_shell(self):
        """Its girders and awnings come in metal, which docs/contracts/10-assets.md keeps for winches."""
        for group, kind in list(self.solid.buckets):
            if kind == "metal" and group != "Crane":
                for piece, _triangles in self.solid.buckets[group, kind]:
                    piece.data.materials[0] = self.solid.mats["matte"]
                self.solid.buckets[group, "matte"] += self.solid.buckets.pop((group, kind))


def _take(builder, group, parts):
    for part in flat(parts):
        kind = KIND[part.data.materials[0].name]
        part.data.materials[0] = builder.mats[kind]
        builder._push(part, group, kind, toy_helpers.count_mesh_tris(part.data))
        _show(part, False)


def _show(part, is_shown):
    """Every operator of Blender goes through the whole scene, so thousands of finished parts turn
    the seconds of a room into minutes."""
    scene = bpy.context.scene.collection.objects
    if is_shown and part.name not in scene:
        scene.link(part)
    elif not is_shown:
        for collection in list(part.users_collection):
            collection.objects.unlink(part)


def box(size, at, tone, bevel=0.02, rounds=1, turn=(0, 0, 0), mat="matte"):
    """kit.box, with plain sharp edges on thin pieces: nobody sees that bevel, and it makes a box
    cost 44 triangles instead of 12."""
    if bevel and min(size) >= THIN_M:
        return kit.box(size, at, tone, bevel, rounds, turn, mat)
    made = kit.box(size, at, tone, 0, 1, turn, mat)
    made.data.attributes.remove(made.data.attributes["custom_normal"])
    made.data.set_sharp_from_angle(angle=math.radians(30))
    return made


def sleeve(radius, low, high, tone, sides=8, mat="matte"):
    """A label around a round thing, open at both ends."""
    return kit.tube([(0, low, 0), (0, high, 0)], radius, tone, sides, mat, ends=False)


def flat(parts):
    if not isinstance(parts, (list, tuple)):
        return [parts]
    return [one for part in parts for one in flat(part)]


def place(parts, at, turn=(0, 0, 0)):
    """Parts made around the origin, moved together. turn is in degrees, as in Godot."""
    parts = flat(parts)
    whole = Matrix.Translation(Vector(kit._at(at))) @ Euler(kit._turn(turn), "XYZ").to_matrix().to_4x4()
    for part in parts:
        moved = whole @ Matrix.Translation(part.location) @ part.rotation_euler.to_matrix().to_4x4()
        part.location = moved.to_translation()
        part.rotation_euler = moved.to_euler("XYZ")
    return parts


def flat_shape(outlines, height, tone):
    """Paint and paper on the floor: outlines of (x, z), all at that height, seen from above."""
    points, faces = [], []
    for outline in outlines:
        faces.append([len(points) + i for i in range(len(outline))])
        points += [(x, height, z) for x, z in outline]
    made = kit.shape(points, faces, tone)
    for face in made.data.polygons:
        if face.normal.z < 0:
            face.flip()
    return made


def square(x, z, width, depth, degrees=0.0):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [(x + a * c + b * s, z - a * s + b * c) for a, b in
            ((-width / 2, -depth / 2), (width / 2, -depth / 2), (width / 2, depth / 2), (-width / 2, depth / 2))]


def arrow(x, z, length, width, degrees=0.0):
    """Points to -z at 0 degrees."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    half, head = length / 2, length * 0.42
    outline = ((0, -half), (width / 2, -half + head), (width / 5, -half + head), (width / 5, half),
               (-width / 5, half), (-width / 5, -half + head), (-width / 2, -half + head))
    return [(x + a * c + b * s, z - a * s + b * c) for a, b in outline]


def ribbon(path, width):
    """A painted line along points of (x, z), with no gap where it bends."""
    sides = []
    for i, (x, z) in enumerate(path):
        (ax, az), (bx, bz) = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        far = math.hypot(bx - ax, bz - az)
        sides.append(((x - (bz - az) / far * width / 2, z + (bx - ax) / far * width / 2),
                      (x + (bz - az) / far * width / 2, z - (bx - ax) / far * width / 2)))
    return [[a[0], a[1], b[1], b[0]] for a, b in zip(sides, sides[1:])]


def sheets(half, size, height, tones, rng, hole=0.0):
    """What covers a flat roof, square by square, around a hole: a roof is seen from the broom first."""
    count = int(half * 2 / size)
    step = half * 2 / count
    squares = {tone: [] for tone in tones}
    for line in range(count):
        for i in range(count + line % 2):
            x, z = -half + step * (i + 0.5 - 0.5 * (line % 2)), -half + step * (line + 0.5)
            wide = step / 2 if line % 2 and i in (0, count) else step
            x += step / 4 * ((i == 0) - (i == count)) if wide < step else 0.0
            if abs(x) - wide / 2 < hole and abs(z) - step / 2 < hole:
                continue
            squares[rng.choice(tones)].append(square(x, z, wide - 0.04, step - 0.04))
    return [flat_shape(some, height, tone) for tone, some in squares.items() if some]


def letters(words, size, at, tone, turn=(0, 0, 0), mat="matte", depth=0.02):
    """Numbers and marks that are part of a thing. What tells where you are is a SignBoard of the scene."""
    made = kit.mesh_kit.make_3d_text("letters", words, size, depth, kit._at(at), (0, 0, 0), tone, mat, 0.0)
    made.rotation_euler = (Euler(kit._turn(turn), "XYZ").to_matrix() @ Euler((math.pi / 2, 0, 0), "XYZ").to_matrix()).to_euler()
    return made


def window(at, width, height, turn, frame, sill, glow):
    """On the outside of a wall: the room behind shows only as light. Its back is at z 0."""
    parts = [box((width, height, 0.04), (0, 0, 0.02), glow, bevel=0, mat="emissive")]
    for side in (-1, 1):
        parts.append(box((0.16, height + 0.3, 0.16), (side * (width / 2 + 0.06), 0, 0.08), frame, bevel=0.03))
    parts.append(box((width + 0.34, 0.18, 0.18), (0, height / 2 + 0.07, 0.09), frame, bevel=0.03))
    parts.append(box((width + 0.5, 0.14, 0.34), (0, -height / 2 - 0.07, 0.17), sill, bevel=0.035))
    parts.append(box((0.08, height, 0.09), (0, 0, 0.065), frame, bevel=0.015))
    parts.append(box((width, 0.07, 0.08), (0, height * 0.16, 0.06), frame, bevel=0.015))
    return place(parts, at, turn)


def pennants(start, end, drop, count, tones):
    """A string of little flags between two points."""
    line = kit.sag(start, end, drop, count)
    parts = [kit.tube(line, 0.012, "wood_honey_dark", sides=4)]
    way = Vector(end) - Vector(start)
    yaw = math.degrees(math.atan2(-way.z, way.x))
    for i in range(count):
        middle = (Vector(line[i]) + Vector(line[i + 1])) / 2
        flag = kit.shape([(-0.13, 0, 0.006), (0.13, 0, 0.006), (0, -0.3, 0.03), (-0.13, 0, -0.006), (0.13, 0, -0.006),
                          (0, -0.3, 0.018)], [[0, 2, 1], [3, 4, 5], [0, 1, 4, 3], [1, 2, 5, 4], [2, 0, 3, 5]], tones[i % len(tones)])
        parts += place(flag, tuple(middle), (0, yaw, (i * 37 % 13) - 6))
    return parts


def tube_lamp(at, length, turn=(0, 0, 0), hangs_from=None):
    """A fluorescent lamp: a tray with two tubes. at is the top of the tray."""
    parts = [box((length, 0.09, 0.34), (0, -0.05, 0), "tile_cold", bevel=0.025),
             box((length - 0.1, 0.03, 0.4), (0, -0.015, 0), "tile_cold_dark", bevel=0.01)]
    for side in (-1, 1):
        parts.append(kit.rod(0.035, length - 0.2, (0, -0.12, side * 0.09), "cream_light", sides=8, bevel=0, turn=(0, 0, 90),
                             mat="emissive"))
        parts.append(box((0.07, 0.08, 0.32), (side * (length / 2 - 0.07), -0.115, 0), "tile_cold_dark", bevel=0.015))
    parts = place(parts, at, turn)
    for x, y, z in hangs_from or ():
        parts.append(kit.tube([(x, y, z), (x, 4.52, z)], 0.012, "tile_cold_dark", sides=4))
    return parts


def crack(x, z, reach, degrees, rng):
    """A crack in the floor: a thin dark zigzag that ends in a point."""
    left, right = [], []
    steps = 6
    for i in range(steps + 1):
        wide = 0.035 * (1 - i / steps) + 0.004
        side = rng.uniform(-0.12, 0.12) if 0 < i < steps else 0.0
        left.append((side - wide, -reach * i / steps))
        right.append((side + wide, -reach * i / steps))
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [[(x + a * c + b * s, z - a * s + b * c) for a, b in (left[i], right[i], right[i + 1], left[i + 1])]
            for i in range(steps)]


def tuft(at, rng, tall=0.3):
    """Grass that came up through the floor."""
    parts = []
    for i in range(5):
        lean, yaw = rng.uniform(10, 34), rng.uniform(0, 360)
        parts.append(place(kit.leaf((0, 0, 0), tall * rng.uniform(0.7, 1.1), 0.07, rng.choice(("player_green", "player_green_dark")),
                                    (180 - lean, 0, 0), 0.1), at, (0, yaw, 0)))
    return parts


def vine(at, length, rng, turn=(0, 0, 0)):
    """Ivy that hangs from at."""
    path = [(0.07 * math.sin(i * 1.3 + length), -length * i / 7, 0.05 * math.cos(i * 1.7)) for i in range(8)]
    parts = [kit.tube(path, 0.014, "player_green_dark", sides=4)]
    for i, (x, y, z) in enumerate(path[:-1]):
        for side in (-1, 1):
            parts.append(kit.leaf((x, y - 0.03, z), rng.uniform(0.15, 0.23), 0.13, ("player_green", "player_green_light")[(i + side) % 2],
                                  (rng.uniform(-24, 24), rng.uniform(-50, 50), side * rng.uniform(35, 75)), 0.15))
    return place(parts, at, turn)
