"""The mesh kit of world_hub_batch1 in the axes of Godot, plus the shapes the home island needs.

Every point, size and turn here is Godot's: x to the right, y up, -z to the front, so the numbers
are the ones of the scenes. _at, _size and _turn give Blender's.
"""

import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "world_hub_batch1"))

import mesh_kit  # noqa: E402
import winding  # noqa: E402

MODELS_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "models"))
TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def _at(p):
    return (p[0], -p[2], p[1])


def _size(s):
    return (s[0], s[2], s[1])


def _turn(degrees):
    """Godot turns z, then x, then y."""
    x, y, z = (math.radians(d) for d in degrees)
    turn = Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X") @ Matrix.Rotation(z, 3, "Z")
    return tuple((TO_BLENDER @ turn @ TO_BLENDER.transposed()).to_euler("XYZ"))


def box(size, at, tone, bevel=0.02, rounds=1, turn=(0, 0, 0), mat="matte"):
    return mesh_kit.make_box("box", _size(size), _at(at), tone, mat, bevel, rounds, _turn(turn))


def rod(radius, height, at, tone, sides=12, bevel=0.012, top=None, turn=(0, 0, 0), mat="matte", rounds=1):
    """A cylinder standing on y, or a cone when top is another radius."""
    return mesh_kit.make_cyl("rod", radius, height, _at(at), tone, mat, sides, bevel, rounds,
                             _turn(turn), top)


def ball(radius, at, tone, sides=10, rings=6, scale=(1, 1, 1), turn=(0, 0, 0), mat="matte"):
    return mesh_kit.make_sphere("ball", radius, _at(at), tone, mat, sides, rings, _size(scale), _turn(turn))


def shape(vertices, faces, tone, bevel=0.0, mat="matte", at=(0, 0, 0), turn=(0, 0, 0), rounds=1):
    """Any mesh, its faces wound to be seen from outside or closed, so they can be worked out."""
    mesh = bpy.data.meshes.new("shape")
    mesh.from_pydata([_at(v) for v in vertices], [], faces)
    shaped = bpy.data.objects.new("shape", mesh)
    shaped.location = Vector(_at(at))
    shaped.rotation_euler = Euler(_turn(turn), "XYZ")
    return mesh_kit._finalize_part(shaped, tone, mat, bevel, rounds)


def slab(outline, depth, at, tone, bevel=0.02, turn=(0, 0, 0), mat="matte", rounds=1):
    """A closed outline of (x, y), counterclockwise, as thick as depth and seen from +z."""
    count = len(outline)
    points = [(x, y, depth / 2) for x, y in outline] + [(x, y, -depth / 2) for x, y in outline]
    faces = [list(range(count)), list(range(2 * count - 1, count - 1, -1))]
    faces += [[i, count + i, count + (i + 1) % count, (i + 1) % count] for i in range(count)]
    return shape(points, faces, tone, bevel, mat, at, turn, rounds)


def tube(path, radius, tone, sides=6, mat="matte", lobes=0, twist=0.0, closed=False, ends=True):
    """Along path, a list of points. radius is a number or one for each point. With lobes the
    section is a rope's, which goes round twist times for each metre."""
    points = [Vector(p) for p in path]
    radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(points)
    vertices, faces, run = [], [], 0.0
    side = None
    for i, point in enumerate(points):
        ahead = points[(i + 1) % len(points)] if closed or i + 1 < len(points) else point
        behind = points[i - 1] if closed or i > 0 else point
        along = (ahead - behind).normalized()
        if side is None:
            side = along.cross(Vector((0, 1, 0)) if abs(along.y) < 0.9 else Vector((1, 0, 0)))
        side = (side - along * side.dot(along)).normalized()
        up = side.cross(along)
        run += (point - behind).length if i > 0 else 0.0
        for k in range(sides):
            angle = math.tau * k / sides
            wide = radii[i] * (1.0 + 0.2 * math.cos(lobes * angle)) if lobes else radii[i]
            angle += math.tau * twist * run
            vertices.append(point + (side * math.cos(angle) + up * math.sin(angle)) * wide)
    spans = len(points) if closed else len(points) - 1
    for i in range(spans):
        a, b = i * sides, (i + 1) % len(points) * sides
        faces += [[a + k, b + k, b + (k + 1) % sides, a + (k + 1) % sides] for k in range(sides)]
    if ends and not closed:
        faces += [list(range(sides)), [len(vertices) - 1 - k for k in range(sides)]]
    made = shape([tuple(v) for v in vertices], faces, tone, 0.0, mat)
    face_out(made)
    return made


def sag(start, end, drop, steps):
    """The points of a rope between two others that hangs drop below the line between them."""
    a, b = Vector(start), Vector(end)
    return [tuple(a.lerp(b, i / steps) - Vector((0, drop * 4 * (i / steps) * (1 - i / steps), 0)))
            for i in range(steps + 1)]


def turned(profile, at, tone, sides=14, mat="matte", turn=(0, 0, 0), scale=(1, 1, 1)):
    """A lathe: profile is (radius, height), from the bottom up."""
    vertices, faces = [], []
    for radius, height in profile:
        for k in range(sides):
            angle = math.tau * k / sides
            vertices.append((radius * math.cos(angle) * scale[0], height * scale[1],
                             radius * math.sin(angle) * scale[2]))
    for i in range(len(profile) - 1):
        a, b = i * sides, (i + 1) * sides
        faces += [[a + k, b + k, b + (k + 1) % sides, a + (k + 1) % sides] for k in range(sides)]
    faces += [list(range(sides)), [len(vertices) - 1 - k for k in range(sides)]]
    made = shape(vertices, faces, tone, 0.0, mat, at, turn)
    face_out(made)
    smooth_to(made, 50)
    return made


def cluster(lobes, most_tris, tone, floor_y, mat="matte"):
    """Balls (x, y, z, radius) melted into one puffy shape, flat under floor_y."""
    return mesh_kit.make_metaball_cluster("cluster", [(*_at(lobe), lobe[3]) for lobe in lobes], 0.16, most_tris,
                                          tone, mat, floor_y)


def face_out(obj):
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    winding.face_out(mesh)
    mesh.to_mesh(obj.data)
    mesh.free()


def smooth_to(obj, degrees):
    """Edges sharper than that stay edges: weighted normals would round a shape with few sides."""
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    for edge in mesh.edges:
        edge.smooth = not edge.is_boundary and edge.calc_face_angle(math.pi) < math.radians(degrees)
    mesh.to_mesh(obj.data)
    mesh.free()


def rounded(width, height, corner, steps=3):
    """The outline of a rectangle with round corners, counterclockwise from the lower right."""
    points = []
    for cx, cy, start in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for i in range(steps + 1):
            angle = math.radians(start + 90 * i / steps)
            points.append((cx * (width / 2 - corner) + corner * math.cos(angle),
                           cy * (height / 2 - corner) + corner * math.sin(angle)))
    return points


def leaf(at, length, width, tone, turn, bend=0.25):
    """A pointed leaf folded along its middle, seen from both sides, tip down -y."""
    half, low = width / 2, -length
    top = [(0, low * 0.38, bend * width * 0.6), (0, 0, 0), (-half, low * 0.26, -bend * width),
           (-half * 0.72, low * 0.68, -bend * width), (0, low, -bend * width), (half * 0.72, low * 0.68, -bend * width),
           (half, low * 0.26, -bend * width)]
    under = [(x, y, z - 0.012) for x, y, z in top]
    faces = [[0, k, k % 6 + 1] for k in range(1, 7)]
    faces += [[7 + i for i in reversed(f)] for f in faces]
    return shape(top + under, faces, tone, 0.0, at=at, turn=turn)


def save(name, objects, most):
    """objects maps the name of each mesh of the model to its parts. Its front stays at -z."""
    meshes = [mesh_kit.join_objects(parts, mesh_name) for mesh_name, parts in objects.items()]
    mesh_kit.export_glb(meshes, os.path.join(MODELS_DIR, name + ".glb"), most, most)


def fresh(seed):
    mesh_kit.clear_scene()
    return random.Random(seed)
