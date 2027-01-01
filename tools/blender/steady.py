"""What keeps a rebuilt model at the same bytes. Blender gives the faces of a new primitive in another
order each time it runs."""

import bmesh


def sort_faces(mesh):
    """Puts the faces of a bmesh in the order of their vertices."""
    mesh.verts.index_update()
    places = {face: place for place, face in enumerate(sorted(mesh.faces, key=lambda face: [v.index for v in face.verts]))}
    mesh.faces.sort(key=places.get)


def uvsphere(mesh, u_segments, v_segments, radius):
    """Adds a UV sphere to an empty bmesh."""
    bmesh.ops.create_uvsphere(mesh, u_segments=u_segments, v_segments=v_segments, radius=radius)
    sort_faces(mesh)
