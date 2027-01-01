"""Which way the faces of a part look."""

import bmesh


def face_out(mesh):
    """Turns the faces of a bmesh to its outside. Blender goes by the farthest face, which in a dish
    or a sail looks at the middle: only the volume tells, and only a closed part has one."""
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    if all(edge.is_manifold for edge in mesh.edges) and mesh.calc_volume(signed=True) < 0.0:
        bmesh.ops.reverse_faces(mesh, faces=mesh.faces)
