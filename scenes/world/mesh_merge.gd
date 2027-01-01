class_name MeshMerge
extends RefCounted
## Draws the still pieces under a node as one mesh for all that PAINT can show, one for each
## other material and one for all their shadows, because every piece of its own costs a draw
## call, and up to four more in the sun's shadow (docs/CONTRACTS.md section 10). The scenes
## stay made of separate pieces, which is how anybody edits them.
## Boxes come out with rounded edges on the way (RoundedBox).
##
## It leaves alone whatever may move or change: a node with a script, but for STILL, an Area3D or a
## physics body that is not static, with everything under them, and the pieces in keep.
## Also the ones with a shader: many read the piece's own position, which this would move.
## The glass reads only which way a point lies, so it is joined.

## The group of the scenes whose script only says what they look like: their pieces join the rest.
const STILL: StringName = &"still"
const PAINT: ShaderMaterial = PlainPaint.MATERIAL
const GLASS: ShaderMaterial = preload("res://assets/materials/glass_stylized.tres")
## Glass is not told apart from the home island, which is the route's distance_m away, and
## costs a call of its own in every module of the market.
const GLASS_SHOW_M: float = 120.0
const BEVEL_M: float = 0.05
## Of the smallest side, so a thin slat keeps its shape.
const BEVEL_SHARE: float = 0.16
## A finer bevel than this is not seen, and costs a box 32 more triangles.
const FINE_M: float = 0.008
## Longer than this is ground or a wall that meets another one flush.
const FLUSH_M: float = 12.0

## One surface of a mesh of the scene.
class Piece extends RefCounted:
	var node: MeshInstance3D
	var surface: int
	var material: Material

	func _init(from: MeshInstance3D, index: int) -> void:
		node = from
		surface = index
		material = from.get_active_material(index)

	## What can be seen through lets the sun through, so it has no shadow.
	func casts() -> bool:
		return (node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				and not MeshMerge.is_seen_through(material))


static func is_seen_through(material: Material) -> bool:
	var plain: BaseMaterial3D = material as BaseMaterial3D
	return material == GLASS or (plain != null
			and plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)


## Nothing under root is drawn from farther than show_m, and no mesh that is drawn has more
## than most_triangles; 0 is no limit. The shadows only repeat pieces already counted.
## shapes keeps what _read brought, for whoever joins the same meshes again.
static func merge(root: Node3D, keep: Array[Node3D] = [], show_m: float = 0.0,
		most_triangles: int = 0, shapes: Dictionary[Mesh, Dictionary] = {}) -> void:
	var looks: Dictionary[Material, Array] = {}
	_collect(root, keep, looks)
	var casters: Array = []
	var drawn: Dictionary[MeshInstance3D, bool] = {}
	for material: Material in looks:
		var far_m: float = GLASS_SHOW_M if show_m == 0.0 and is_seen_through(material) else show_m
		for share: Array in _shares(looks[material], shapes, most_triangles):
			_add(root, _one_mesh(root, share, shapes, material == PAINT), material,
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, far_m)
		for piece: Piece in looks[material]:
			drawn[piece.node] = true
			if piece.casts():
				casters.append(piece)
	# A shadow has no color, so all of them fit in one more mesh that only casts.
	if not casters.is_empty():
		_add(root, _one_mesh(root, casters, shapes, false), PAINT,
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, show_m)
	for node: MeshInstance3D in drawn.keys():
		node.free()


## The same for a model that bones bend, whose pieces all hang on the same ones and have only
## what PAINT can show: one mesh that still bends, and casts its own shadow.
static func merge_bent(skeleton: Skeleton3D, show_m: float) -> void:
	var parts: Array[MeshInstance3D] = []
	parts.assign(skeleton.find_children("*", "MeshInstance3D", false, false))
	add_bent(skeleton, parts, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, show_m)
	for part: MeshInstance3D in parts:
		part.free()


## The parts must share a skin. Another copy of the same model can reuse the mesh,
## but each instance must bind to its own skeleton.
static func add_bent(skeleton: Skeleton3D, parts: Array[MeshInstance3D],
		casting: GeometryInstance3D.ShadowCastingSetting, show_m: float,
		shared: ArrayMesh = null) -> MeshInstance3D:
	if shared == null:
		var pieces: Array[Piece] = []
		for part: MeshInstance3D in parts:
			for surface: int in part.mesh.get_surface_count():
				pieces.append(Piece.new(part, surface))
		var painted: bool = casting != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shared = _one_mesh(skeleton, pieces, {}, painted)
	var bent: MeshInstance3D = _add(skeleton, shared, PAINT, casting, show_m)
	bent.skin = parts[0].skin
	bent.skeleton = ^".."
	return bent


static func _collect(node: Node, keep: Array[Node3D], looks: Dictionary[Material, Array]) -> void:
	for child: Node in node.get_children():
		if (child.get_script() != null and not child.is_in_group(STILL)) or child is Area3D or child in keep \
				or (child is PhysicsBody3D and not child is StaticBody3D) \
				or (child is Node3D and not (child as Node3D).visible):
			continue
		_collect(child, keep, looks)
		for piece: Piece in _pieces_of(child as MeshInstance3D):
			var paint: BaseMaterial3D = piece.material as BaseMaterial3D
			var look: Material = PAINT if paint != null and PlainPaint.shows(paint) else piece.material
			(looks.get_or_add(look, []) as Array).append(piece)


## None of one that has to stay: with something under it, bent (bones, shape keys) or with a shader.
static func _pieces_of(node: MeshInstance3D) -> Array[Piece]:
	var pieces: Array[Piece] = []
	if node == null or node.get_child_count() > 0 \
			or node.skin != null or node.get_blend_shape_count() > 0 \
			or not (node.mesh is PrimitiveMesh or node.mesh is ArrayMesh):
		return pieces
	for surface: int in node.mesh.get_surface_count():
		pieces.append(Piece.new(node, surface))
		if not pieces[-1].material is BaseMaterial3D and pieces[-1].material != GLASS:
			return []
	return pieces


static func _shares(pieces: Array, shapes: Dictionary[Mesh, Dictionary],
		most_triangles: int) -> Array[Array]:
	if most_triangles == 0:
		return [pieces]
	var shares: Array[Array] = [[]]
	var count: int = 0
	for piece: Piece in pieces:
		var triangles: int = RoundedBox.triangle_count() if piece.node.mesh is BoxMesh \
				else (_read(piece, shapes)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		count += triangles
		if count > most_triangles and not shares[-1].is_empty():
			shares.append([])
			count = triangles
		shares[-1].append(piece)
	return shares


## Many pieces share a shape, and each one read comes back from the graphics card, which
## stops to answer: shapes keeps the ones already read.
static func _read(piece: Piece, shapes: Dictionary[Mesh, Dictionary]) -> Array:
	var mesh: Mesh = piece.node.mesh
	var known: Dictionary = shapes.get_or_add(mesh, {})
	if not known.has(piece.surface):
		known[piece.surface] = mesh.surface_get_arrays(piece.surface)
	return known[piece.surface]


static func _add(root: Node3D, mesh: ArrayMesh, material: Material,
		casting: GeometryInstance3D.ShadowCastingSetting, show_m: float) -> MeshInstance3D:
	var merged: MeshInstance3D = MeshInstance3D.new()
	merged.mesh = mesh
	merged.material_override = material
	merged.cast_shadow = casting
	merged.visibility_range_end = show_m
	root.add_child(merged)
	return merged


static func _one_mesh(root: Node3D, pieces: Array, shapes: Dictionary[Mesh, Dictionary],
		is_painted: bool) -> ArrayMesh:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var colors: PackedColorArray = []
	var finishes: PackedVector2Array = []
	var triangles: PackedInt32Array = []
	var bones: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	for piece: Piece in pieces:
		var place: Transform3D = _placed_under(root, piece.node)
		var arrays: Array = _rounded(piece.node.mesh as BoxMesh, place)
		if arrays.is_empty():
			arrays = _read(piece, shapes)
		else:
			place.basis = place.basis.orthonormalized()
		var first: int = points.size()
		points.append_array(place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		# Stretched ones too: a mesh only keeps which way a normal points.
		var turn: Transform3D = Transform3D(place.basis.inverse().transposed(), Vector3.ZERO)
		normals.append_array(turn * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		for point: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			triangles.append(first + point)
		if piece.node.skin != null:
			bones.append_array(arrays[Mesh.ARRAY_BONES] as PackedInt32Array)
			weights.append_array(arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array)
		var count: int = points.size() - first
		var paint: BaseMaterial3D = piece.material as BaseMaterial3D
		if is_painted and paint.albedo_texture == null:
			uvs.append_array(_repeat(PlainPaint.NO_TONE, count))
		else:
			uvs.append_array(arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		if is_painted:
			var tint: PackedColorArray = []
			tint.resize(count)
			tint.fill(PlainPaint.tint_of(paint))
			colors.append_array(tint)
			finishes.append_array(_repeat(PlainPaint.finish_of(paint), count))
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_TEX_UV] = uvs
	if is_painted:
		all[Mesh.ARRAY_COLOR] = colors
		all[Mesh.ARRAY_TEX_UV2] = finishes
	if not bones.is_empty():
		all[Mesh.ARRAY_BONES] = bones
		all[Mesh.ARRAY_WEIGHTS] = weights
	all[Mesh.ARRAY_INDEX] = triangles
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return mesh


static func _repeat(value: Vector2, count: int) -> PackedVector2Array:
	var all: PackedVector2Array = []
	all.resize(count)
	all.fill(value)
	return all


## Empty for what is no box, and for one that stays as it is.
static func _rounded(box: BoxMesh, place: Transform3D) -> Array:
	if box == null:
		return []
	var size: Vector3 = box.size * place.basis.get_scale()
	var bevel: float = minf(BEVEL_M, size[size.min_axis_index()] * BEVEL_SHARE)
	if bevel < FINE_M or size[size.max_axis_index()] > FLUSH_M:
		return []
	return RoundedBox.arrays(size, bevel)


## Works before the root is in the tree, where nothing has a global position.
static func _placed_under(root: Node3D, piece: Node3D) -> Transform3D:
	var place: Transform3D = piece.transform
	var parent: Node3D = piece.get_parent_node_3d()
	while parent != root:
		place = parent.transform * place
		parent = parent.get_parent_node_3d()
	return place
