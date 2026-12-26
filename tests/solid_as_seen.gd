class_name SolidAsSeen
extends RefCounted
## Compares what a scene shows with what is solid in it, by two maps of how high things are,
## one made with the triangles that are drawn and one with the colliders. For
## tests/island_module_tests.gd, which says what a module must be.

const SOLID: int = 1
## No body of the game uses this layer.
const SEEN: int = 1 << 19
## Rays fall from above the roofs and from under them, this far apart.
const FALL_FROM_M: Array[float] = [9.0, 4.3]
const FALL_APART_M: float = 0.25
## How far what is solid may be from what is seen: the cans on a shelf.
const LOOSE_M: float = 0.4
const GLASS: Material = preload("res://assets/materials/glass_stylized.tres")


## Where, from above, a piece is seen with nothing solid there, or something solid that
## nobody sees. Without what is only looks, by contract: the Dressing, the crowns of the
## plants and what floats over an altar.
static func unlike(tree: SceneTree, path: String) -> Array:
	var module: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	for looks: Node in module.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool:
			return node.is_in_group(SpellAltar.GROUP) or node.name in [&"Dressing", &"Weeds"]):
		looks.free()
	# The Haven would make one mesh of all the pieces, and which is which would be lost.
	module.set_script(null)
	tree.root.add_child(module)
	var faces: PackedVector3Array = faces_of(module, func(paint: Material) -> bool: return not is_glass(paint))
	var seen: StaticBody3D = StaticBody3D.new()
	seen.collision_layer = SEEN
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = ConcavePolygonShape3D.new()
	(shape.shape as ConcavePolygonShape3D).set_faces(faces)
	seen.add_child(shape)
	module.add_child(seen)
	await tree.physics_frame
	await tree.physics_frame
	var reach: AABB = AABB(faces[0], Vector3.ZERO)
	for point: Vector3 in faces:
		reach = reach.expand(point)
	var places: Array = []
	for from_m: float in FALL_FROM_M:
		var seen_tops: Dictionary[Vector2i, float] = _tops(module, reach, from_m, SEEN)
		var solid_tops: Dictionary[Vector2i, float] = _tops(module, reach, from_m, SOLID)
		for column: Vector2i in solid_tops.keys():
			# The ray started inside a wall.
			if is_equal_approx(solid_tops[column], from_m):
				seen_tops.erase(column)
				solid_tops.erase(column)
		places += _alone(seen_tops, solid_tops).map(func(at: String) -> String: return "seen " + at)
		places += _alone(solid_tops, seen_tops).map(func(at: String) -> String: return "solid " + at)
	module.free()
	return places


## How high a ray that falls from there stops, column by column.
static func _tops(module: Node3D, reach: AABB, from_m: float, layers: int) -> Dictionary[Vector2i, float]:
	var space: PhysicsDirectSpaceState3D = module.get_world_3d().direct_space_state
	var tops: Dictionary[Vector2i, float] = {}
	for x: int in range(ceili(reach.position.x / FALL_APART_M), int(reach.end.x / FALL_APART_M) + 1):
		for z: int in range(ceili(reach.position.z / FALL_APART_M), int(reach.end.z / FALL_APART_M) + 1):
			var from: Vector3 = _over(Vector2i(x, z), from_m)
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
					from, from + Vector3.DOWN * 14.0, layers)
			ray.hit_from_inside = true
			var hit: Dictionary = space.intersect_ray(ray)
			if not hit.is_empty():
				tops[Vector2i(x, z)] = hit["position"].y
	return tops


## In the middle of a column: the walls stand on the lines between them.
static func _over(column: Vector2i, height_m: float) -> Vector3:
	return Vector3((column.x + 0.5) * FALL_APART_M, height_m, (column.y + 0.5) * FALL_APART_M)


## Where some stop and nothing of the others is near, two columns wide or more both ways:
## less is a wire, or the gap between two planks.
static func _alone(some: Dictionary[Vector2i, float], others: Dictionary[Vector2i, float]) -> Array:
	var alone: Array = some.keys().filter(func(at: Vector2i) -> bool:
		return not _has_near(others, at, some[at]))
	return alone.filter(func(at: Vector2i) -> bool:
		return [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)].any(
				func(way: Vector2i) -> bool:
					return (at + way in alone and at + Vector2i(way.x, 0) in alone
							and at + Vector2i(0, way.y) in alone))
	).map(func(at: Vector2i) -> String: return "at %.2v" % _over(at, some[at]))


## A slanted edge may cross the next column instead of this one.
static func _has_near(tops: Dictionary[Vector2i, float], at: Vector2i, height_m: float) -> bool:
	for x: int in [0, -1, 1]:
		for z: int in [0, -1, 1]:
			if absf(tops.get(at + Vector2i(x, z), INF) - height_m) < LOOSE_M:
				return true
	return false


## The corners of the triangles painted with the materials that is_wanted accepts.
static func faces_of(module: Node3D, is_wanted: Callable) -> PackedVector3Array:
	var faces: PackedVector3Array = []
	for node: Node in module.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		for surface: int in piece.mesh.get_surface_count():
			if not is_wanted.call(piece.get_active_material(surface)):
				continue
			var arrays: Array = piece.mesh.surface_get_arrays(surface)
			for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				faces.append(piece.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[index])
	return faces


static func is_glass(paint: Material) -> bool:
	return paint == GLASS or (paint is BaseMaterial3D
			and (paint as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
