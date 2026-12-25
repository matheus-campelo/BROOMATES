class_name MeshMerge
extends RefCounted
## Draws the still pieces under a node as one mesh for all the plain colors, one for each
## other material and one for all their shadows, because every piece of its own costs a draw
## call, and up to four more in the sun's shadow (docs/CONTRACTS.md section 10). The scenes
## stay made of separate pieces, which is how anybody edits them.
## Boxes come out with rounded edges on the way (docs/ART_DIRECTION.md section 1).
##
## It leaves alone whatever may move or change: a node with a script, an Area3D or a
## physics body that is not static, with everything under them, and the pieces in keep.
## Also the ones with a shader: many read the piece's own position, which this would move.

## What draws the plain colors, which come with the points of the mesh.
const PAINT: ShaderMaterial = preload("res://assets/materials/plain_paint.tres")
## All that PAINT shows of a material. One that sets anything else is not plain.
const PAINTED: Array[StringName] = [&"albedo_color", &"roughness", &"metallic"]
## The budget of one mesh (docs/CONTRACTS.md section 10). The shadows are not under it: they
## repeat pieces already counted.
const MOST_TRIANGLES: int = 5000
const BEVEL_M: float = 0.05
## Of the smallest side, so a thin slat keeps its shape.
const BEVEL_SHARE: float = 0.16
## A finer bevel than this is not seen, and costs a box 32 more triangles.
const FINE_M: float = 0.008
## Longer than this is ground or a wall that meets another one flush.
const FLUSH_M: float = 12.0

## One corner of a box is three points, one per face, each with that face's normal. The
## light then turns smoothly across the bevel, as if the edge were round.
static var _box_triangles: PackedInt32Array = _join_corners()
## By instance id: holding the materials themselves would leave them in use at exit.
static var _is_plain: Dictionary[int, bool] = {}


## Nothing under root is drawn from farther than show_m; 0 draws it from anywhere.
static func merge(root: Node3D, keep: Array[Node3D] = [], show_m: float = 0.0) -> void:
	var looks: Dictionary[Material, Array] = {}
	_collect(root, keep, looks)
	var shapes: Dictionary[PrimitiveMesh, Array] = {}
	var casters: Array = []
	for material: Material in looks:
		for share: Array in _shares(looks[material], shapes):
			_add(root, share, shapes, material,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, show_m)
		casters += looks[material].filter(func(piece: MeshInstance3D) -> bool:
			return piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	# A shadow has no color, so all of them fit in one more mesh that only casts.
	if not casters.is_empty():
		_add(root, casters, shapes, null,
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, show_m)
	for material: Material in looks:
		for piece: MeshInstance3D in looks[material]:
			piece.free()


static func _collect(node: Node, keep: Array[Node3D], looks: Dictionary[Material, Array]) -> void:
	for child: Node in node.get_children():
		if child.get_script() != null or child is Area3D or child in keep \
				or (child is PhysicsBody3D and not child is StaticBody3D) \
				or (child is Node3D and not (child as Node3D).visible):
			continue
		_collect(child, keep, looks)
		var piece: MeshInstance3D = child as MeshInstance3D
		if piece == null or piece.get_child_count() > 0 or not piece.mesh is PrimitiveMesh:
			continue
		var material: BaseMaterial3D = piece.get_active_material(0) as BaseMaterial3D
		if material != null:
			(looks.get_or_add(PAINT if _plain(material) else material, []) as Array).append(piece)


static func _plain(material: BaseMaterial3D) -> bool:
	var id: int = material.get_instance_id()
	if not _is_plain.has(id):
		var bare: StandardMaterial3D = StandardMaterial3D.new()
		_is_plain[id] = material.get_property_list().all(func(property: Dictionary) -> bool:
			var name: StringName = property["name"]
			return (not property["usage"] & PROPERTY_USAGE_STORAGE or name in PAINTED
					or name.begins_with("resource_") or material.get(name) == bare.get(name)))
	return _is_plain[id]


## The pieces in as many lists as MOST_TRIANGLES asks for.
static func _shares(pieces: Array, shapes: Dictionary[PrimitiveMesh, Array]) -> Array[Array]:
	var shares: Array[Array] = [[]]
	var count: int = 0
	for piece: MeshInstance3D in pieces:
		var triangles: PackedInt32Array = _box_triangles if piece.mesh is BoxMesh \
				else _read(piece.mesh as PrimitiveMesh, shapes)[Mesh.ARRAY_INDEX]
		count += triangles.size() / 3
		if count > MOST_TRIANGLES and not shares[-1].is_empty():
			shares.append([])
			count = triangles.size() / 3
		shares[-1].append(piece)
	return shares


## Many pieces share a shape, and each one read comes back from the graphics card, which
## stops to answer: shapes keeps the ones already read.
static func _read(shape: PrimitiveMesh, shapes: Dictionary[PrimitiveMesh, Array]) -> Array:
	if not shapes.has(shape):
		shapes[shape] = shape.get_mesh_arrays()
	return shapes[shape]


static func _add(root: Node3D, pieces: Array, shapes: Dictionary[PrimitiveMesh, Array],
		material: Material, casting: GeometryInstance3D.ShadowCastingSetting,
		show_m: float) -> void:
	var merged: MeshInstance3D = MeshInstance3D.new()
	merged.mesh = _one_mesh(root, pieces, shapes, material == PAINT)
	merged.material_override = material
	merged.cast_shadow = casting
	merged.visibility_range_end = show_m
	root.add_child(merged)


static func _one_mesh(root: Node3D, pieces: Array, shapes: Dictionary[PrimitiveMesh, Array],
		is_painted: bool) -> ArrayMesh:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var colors: PackedColorArray = []
	var triangles: PackedInt32Array = []
	for piece: MeshInstance3D in pieces:
		var place: Transform3D = _placed_under(root, piece)
		var arrays: Array = []
		var shape: PrimitiveMesh = piece.mesh as PrimitiveMesh
		var box: BoxMesh = shape as BoxMesh
		if box != null:
			var size: Vector3 = box.size * place.basis.get_scale()
			var bevel: float = minf(BEVEL_M, size[size.min_axis_index()] * BEVEL_SHARE)
			if bevel >= FINE_M and size[size.max_axis_index()] <= FLUSH_M:
				place.basis = place.basis.orthonormalized()
				arrays = _rounded_box(size, bevel)
		if arrays.is_empty():
			arrays = _read(shape, shapes)
		var first: int = points.size()
		points.append_array(place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		var turn: Basis = place.basis.inverse().transposed()
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
			normals.append((turn * normal).normalized())
		uvs.append_array(arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		if is_painted:
			var paint: BaseMaterial3D = piece.get_active_material(0) as BaseMaterial3D
			colors.resize(points.size())
			for point: int in range(first, points.size()):
				colors[point] = paint.albedo_color
				uvs[point] = Vector2(paint.roughness, paint.metallic)
		for point: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			triangles.append(first + point)
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_TEX_UV] = uvs
	if is_painted:
		all[Mesh.ARRAY_COLOR] = colors
	all[Mesh.ARRAY_INDEX] = triangles
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return mesh


## Works before the root is in the tree, where nothing has a global position.
static func _placed_under(root: Node3D, piece: Node3D) -> Transform3D:
	var place: Transform3D = piece.transform
	var parent: Node3D = piece.get_parent_node_3d()
	while parent != root:
		place = parent.transform * place
		parent = parent.get_parent_node_3d()
	return place


static func _rounded_box(size: Vector3, bevel: float) -> Array:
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
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = _box_triangles
	return arrays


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
