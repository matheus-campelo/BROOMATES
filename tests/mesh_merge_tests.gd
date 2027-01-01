class_name MeshMergeTests
extends RefCounted
## What drawing the still pieces together may never change. Called by tests/run_tests.gd.
## Intent: docs/PROGRESS.md M2.7e (fewer draw calls without touching colliders or
## module_connectors) and docs/CONTRACTS.md 10 (the budget of draw calls).

const HOME: PackedScene = preload("res://scenes/world/hub_island.tscn")
const WOOD: BaseMaterial3D = preload("res://assets/materials/island_wood.tres")
const GOLD: BaseMaterial3D = preload("res://assets/materials/broom_gold.tres")
const LEAF: BaseMaterial3D = preload("res://assets/materials/island_leaf.tres")
## Flat tones, one that glows and a glass.
const TERMINAL: PackedScene = preload("res://assets/models/hub_guild_terminal.glb")
const PIGEON: PackedScene = preload("res://assets/models/enemy_pigeon.glb")
const PANE: ShaderMaterial = preload("res://assets/materials/glass_stylized.tres")
const PORTAL: ShaderMaterial = preload("res://assets/materials/arena_barrel.tres")
const OFF: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const ONLY_SHADOW: GeometryInstance3D.ShadowCastingSetting = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
## Each one is a draw call at least, of the 700 of a whole picture (docs/CONTRACTS.md 10).
const MOST_DRAWN: int = 64
const NEAR_M: float = 0.001
## The corner of a turned box, without its bevel.
const ROUND_M: float = 0.1
## A mesh keeps each part of a color in 8 bits.
const COLOR_STEP: float = 1.01 / 255.0

var _equal: Callable


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	_equal = equal
	_test_home(tree)
	_test_what_stays()
	_test_paint()
	_test_model()
	_test_box()
	_test_glass()


func _test_home(tree: SceneTree) -> void:
	var before: Node3D = HOME.instantiate() as Node3D  # outside the tree it merges nothing
	var home: Node3D = HOME.instantiate() as Node3D
	tree.root.add_child(home)
	_equal.call(_places(home, "CollisionObject3D"), _places(before, "CollisionObject3D"),
			"Every collider of the home island stays where it was")
	_equal.call(_places(home, "CollisionShape3D"), _places(before, "CollisionShape3D"),
			"And so does its shape")
	_equal.call(_places(home, "Marker3D"), _places(before, "Marker3D"), "And every marker")
	var was: AABB = _bounds(before)
	var fills: AABB = _bounds(home)
	_equal.call([was.position.distance_to(fills.position) < ROUND_M, was.end.distance_to(fills.end) < ROUND_M],
			[true, true], "The merged island fills the same space: %s, before %s" % [fills, was])
	var pieces: int = before.find_children("*", "MeshInstance3D", true, false).size()
	var drawn: int = home.find_children("*", "MeshInstance3D", true, false).size()
	_equal.call(drawn <= MOST_DRAWN, true, "%d pieces are drawn as %d, at most %d" % [pieces, drawn, MOST_DRAWN])
	home.free()
	before.free()


func _test_what_stays() -> void:
	var root: Node3D = Node3D.new()
	_piece(root, WOOD, Vector3.ZERO)
	_piece(root, LEAF, Vector3(2.0, 0.0, 0.0))
	_piece(root, LEAF, Vector3(9.0, 0.0, 0.0)).cast_shadow = OFF
	var shaded: MeshInstance3D = _piece(root, PORTAL, Vector3(0.0, 5.0, 0.0))
	var kept: MeshInstance3D = _piece(root, WOOD, Vector3(0.0, 6.0, 0.0))
	var hidden: MeshInstance3D = _piece(root, WOOD, Vector3(0.0, 7.0, 0.0))
	hidden.visible = false
	var thrown: RigidBody3D = RigidBody3D.new()
	root.add_child(thrown)
	var carried: MeshInstance3D = _piece(thrown, WOOD, Vector3.ZERO)
	var scripted: Haven = Haven.new()
	root.add_child(scripted)
	var its_own: MeshInstance3D = _piece(scripted, WOOD, Vector3.ZERO)
	var still: Haven = Haven.new()
	still.add_to_group(MeshMerge.STILL)
	root.add_child(still)
	var joined: MeshInstance3D = _piece(still, WOOD, Vector3.ZERO)
	var pigeon: Node = PIGEON.instantiate()
	root.add_child(pigeon)
	var bent: Array[Node] = pigeon.find_children("*", "MeshInstance3D", true, false)
	MeshMerge.merge(root, [kept])
	_equal.call([bent.size() > 0, ([shaded, kept, hidden, carried, its_own] + bent).all(is_instance_valid)],
			[true, true], "What moves, bends, changes, hides or has a shader keeps a mesh of its own")
	_equal.call(is_instance_valid(joined), false, "A script of the group still does not keep its pieces apart")
	var merged: Array[MeshInstance3D] = []
	for child: Node in root.get_children():
		if child is MeshInstance3D and not child in [shaded, kept, hidden]:
			merged.append(child as MeshInstance3D)
	_equal.call(merged.map(_look), [[MeshMerge.PAINT, OFF], [LEAF, OFF], [MeshMerge.PAINT, ONLY_SHADOW]],
			"One mesh for the plain colors, one for each other material and one for the shadows of all")
	_equal.call(merged[1].get_aabb().end.x, 9.5, "A piece without a shadow is still drawn")
	_equal.call(merged[2].get_aabb().end.x, 2.5, "And still has no shadow")
	root.free()


## Each piece still has the color, the roughness and the metal of its material.
func _test_paint() -> void:
	var root: Node3D = Node3D.new()
	_piece(root, WOOD, Vector3.ZERO)
	_piece(root, GOLD, Vector3(3.0, 0.0, 0.0))
	MeshMerge.merge(root)
	var arrays: Array = (root.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var finishes: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var wrong: int = 0
	for point: int in points.size():
		var material: BaseMaterial3D = GOLD if points[point].x > 1.5 else WOOD
		var off: Color = colors[point] - material.albedo_color
		var is_off: bool = [off.r, off.g, off.b].any(func(part: float) -> bool: return absf(part) > COLOR_STEP)
		if is_off or finishes[point] != Vector2(material.roughness, material.metallic):
			wrong += 1
	_equal.call([points.size(), wrong], [48, 0], "Two plain colors in one mesh stay as they were")
	root.free()


## Intent: docs/PROGRESS.md M3.1 (the models of the market fit the same budget). Each point
## of a model still has its tone of the palette, its finish and its glow, and glass stays
## apart, without a shadow.
func _test_model() -> void:
	var before: Array[Array] = []
	var glass: Array[Material] = []
	var model: Node3D = TERMINAL.instantiate() as Node3D
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			var material: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
			if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				glass.append(material)
				continue
			var arrays: Array = mesh.surface_get_arrays(surface)
			var glow: float = material.emission_energy_multiplier if material.emission_enabled else 0.0
			for point: int in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				before.append([_under(model, node as Node3D) * (arrays[Mesh.ARRAY_VERTEX][point] as Vector3),
						arrays[Mesh.ARRAY_TEX_UV][point], Vector2(material.roughness, material.metallic), glow])
	MeshMerge.merge(model)
	var drawn: Array = model.find_children("*", "MeshInstance3D", true, false)
	_equal.call(drawn.map(_look), [[MeshMerge.PAINT, OFF], [glass[0], OFF], [MeshMerge.PAINT, ONLY_SHADOW]],
			"A model is one mesh for its tones, one for its glass and one for its shadow")
	var after: Array = ((drawn[0] as MeshInstance3D).mesh as ArrayMesh).surface_get_arrays(0)
	var wrong: int = 0
	for point: int in before.size():
		var glow: float = (1.0 - (after[Mesh.ARRAY_COLOR][point] as Color).a) * PlainPaint.MOST_GLOW
		if (after[Mesh.ARRAY_VERTEX][point] as Vector3).distance_to(before[point][0]) > NEAR_M \
				or after[Mesh.ARRAY_TEX_UV][point] != before[point][1] \
				or after[Mesh.ARRAY_TEX_UV2][point] != before[point][2] \
				or absf(glow - before[point][3]) > COLOR_STEP * PlainPaint.MOST_GLOW:
			wrong += 1
	_equal.call([(after[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), wrong], [before.size(), 0],
			"And each point of it looks as it did")
	var faces: Array = drawn.map(func(mesh: MeshInstance3D) -> int: return mesh.mesh.get_faces().size())
	_equal.call(faces[2], faces[0], "What can be seen through has no shadow")
	model.free()


## A turned and stretched box keeps its size, and every triangle faces out of it.
func _test_box() -> void:
	var root: Node3D = Node3D.new()
	var box: MeshInstance3D = _piece(root, WOOD, Vector3(1.0, 2.0, 3.0))
	box.transform.basis = Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(4.0, 0.5, 2.0))
	MeshMerge.merge(root)
	var mesh: ArrayMesh = (root.get_child(0) as MeshInstance3D).mesh as ArrayMesh
	var size: Vector3 = mesh.get_aabb().size
	_equal.call(size.distance_to(Vector3(2.0, 0.5, 4.0)) < NEAR_M, true,
			"A box with round edges is as big as before: %s" % size)
	var faces: PackedVector3Array = mesh.get_faces()
	var inward: int = 0
	for i: int in range(0, faces.size(), 3):
		var middle: Vector3 = (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0 - Vector3(1.0, 2.0, 3.0)
		# Godot draws the side from which the points go clockwise.
		if (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).dot(middle) <= 0.0:
			inward += 1
	_equal.call([faces.size() / 3, inward], [44, 0], "All its triangles can be seen from outside")
	root.free()


## Intent: docs/CONTRACTS.md 10 (the market in the distance fits the budget of the home
## island). Panes with the glass of M2.7 are one mesh, which is not drawn from afar.
func _test_glass() -> void:
	var root: Node3D = Node3D.new()
	_piece(root, WOOD, Vector3.ZERO)
	_piece(root, PANE, Vector3(3.0, 0.0, 0.0))
	_piece(root, PANE, Vector3(6.0, 0.0, 0.0))
	MeshMerge.merge(root)
	var drawn: Array = root.get_children()
	_equal.call(drawn.map(_look), [[MeshMerge.PAINT, OFF], [PANE, OFF], [MeshMerge.PAINT, ONLY_SHADOW]],
			"All the glass is one mesh, without a shadow")
	_equal.call(drawn.map(func(mesh: MeshInstance3D) -> float: return mesh.visibility_range_end),
			[0.0, MeshMerge.GLASS_SHOW_M, 0.0], "From far away only the glass is not drawn")
	root.free()


func _piece(parent: Node3D, material: Material, at: Vector3) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	piece.material_override = material
	piece.position = at
	parent.add_child(piece)
	return piece


func _look(mesh: MeshInstance3D) -> Array:
	return [mesh.material_override, mesh.cast_shadow]


func _places(root: Node3D, type: String) -> Array:
	return root.find_children("*", type, true, false).map(func(node: Node) -> Array:
		return [root.get_path_to(node), _under(root, node as Node3D)])


func _bounds(root: Node3D) -> AABB:
	var all: AABB = AABB()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		for point: Vector3 in _under(root, node as Node3D) * (node as MeshInstance3D).mesh.get_faces():
			all = all.expand(point)
	return all


func _under(root: Node3D, node: Node3D) -> Transform3D:
	var place: Transform3D = Transform3D.IDENTITY
	while node != root:
		place = node.transform * place
		node = node.get_parent_node_3d()
	return place
