class_name RoundedBox
extends RefCounted
## The box that MeshMerge draws in place of a BoxMesh: its edges catch the light
## (docs/ART_DIRECTION.md section 1).

const BEVEL_M: float = 0.05
## Of the smallest side, so a thin slat keeps its shape.
const BEVEL_SHARE: float = 0.16
## A finer bevel than this is not seen, and costs a box 32 more triangles.
const FINE_M: float = 0.008
## Longer than this is ground or a wall that meets another one flush.
const FLUSH_M: float = 12.0

## One corner of a box is three points, one per face, each with that face's normal. The
## light then turns smoothly across the bevel, as if the edge were round.
static var _triangles: PackedInt32Array = _join_corners()


static func triangle_count() -> int:
	return _triangles.size() / 3


## Empty for what is no box, and for one that stays as it is.
static func rounded(box: BoxMesh, place: Transform3D) -> Array:
	if box == null:
		return []
	var size: Vector3 = box.size * place.basis.get_scale()
	var bevel: float = minf(BEVEL_M, size[size.min_axis_index()] * BEVEL_SHARE)
	if bevel < FINE_M or size[size.max_axis_index()] > FLUSH_M:
		return []
	return arrays(size, bevel)


## The arrays of a mesh as big as size.
static func arrays(size: Vector3, bevel: float) -> Array:
	var half: Vector3 = size * 0.5
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	uvs.resize(24)
	for corner: int in 8:
		var side: Vector3 = _side(corner)
		for axis: int in 3:
			var point: Vector3 = half - Vector3.ONE * bevel
			point[axis] = half[axis]
			var normal: Vector3 = Vector3.ZERO
			normal[axis] = side[axis]
			points.append(point * side)
			normals.append(normal)
	var made: Array = []
	made.resize(Mesh.ARRAY_MAX)
	made[Mesh.ARRAY_VERTEX] = points
	made[Mesh.ARRAY_NORMAL] = normals
	made[Mesh.ARRAY_TEX_UV] = uvs
	made[Mesh.ARRAY_INDEX] = _triangles
	return made


## Which way a corner points: one bit per axis.
static func _side(corner: int) -> Vector3:
	return Vector3(1.0 if corner & 1 else -1.0, 1.0 if corner & 2 else -1.0, 1.0 if corner & 4 else -1.0)


## 6 faces, 12 bevels and 8 corners: 44 triangles. The point of a corner on the face of an
## axis is corner * 3 + axis.
static func _join_corners() -> PackedInt32Array:
	var joined: PackedInt32Array = []
	for corner: int in 8:
		_face_out(joined, corner * 3, corner * 3 + 1, corner * 3 + 2)
	for axis: int in 3:
		var u: int = (axis + 1) % 3
		var v: int = (axis + 2) % 3
		for layer: int in 2:
			var at: int = layer << axis
			_quad_out(joined, at * 3 + axis, (at | 1 << u) * 3 + axis,
					(at | 1 << u | 1 << v) * 3 + axis, (at | 1 << v) * 3 + axis)
		for edge: int in 4:
			var from: int = (edge & 1) << u | (edge >> 1) << v
			var to: int = from | 1 << axis
			_quad_out(joined, from * 3 + u, to * 3 + u, to * 3 + v, from * 3 + v)
	return joined


static func _quad_out(joined: PackedInt32Array, a: int, b: int, c: int, d: int) -> void:
	_face_out(joined, a, b, c)
	_face_out(joined, a, c, d)


## Godot draws a triangle seen clockwise, so the ones that face in are turned.
static func _face_out(joined: PackedInt32Array, a: int, b: int, c: int) -> void:
	var points: Array[Vector3] = []
	for index: int in [a, b, c]:
		var point: Vector3 = _side(index / 3)
		point[index % 3] *= 2.0
		points.append(point)
	var out: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
	var turned: bool = out.dot(points[0] + points[1] + points[2]) > 0.0
	joined.append_array([a, c, b] if turned else [a, b, c])
