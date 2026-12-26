class_name IslandModuleTests
extends RefCounted
## What every module of the night's island must be, whoever builds it. Called by
## tests/run_tests.gd.
## Intent: docs/CONTRACTS.md 1 (solid and opaque means layers 1 and 10, or the Mannequin
## sees through it), 3 (where the next module connects) and 10 (the budget of a module),
## and docs/GDD.md 4.2 (every part of the island is reached from the landing, on foot).
## Of a finished module also docs/PROGRESS.md M3.2: shelves, counters and roofs are solid,
## and there is loot, an altar and room for the traps and the nests of M3.7 and M3.9.

const FOLDER: String = "res://scenes/world/modules/"
const WORLD_STATIC_AND_LOS: int = 1 | 1 << 9
const MAX_TRIANGLES: int = 60000
const MAX_SHADOW_LIGHTS: int = 2
const WIZARD: PackedScene = preload("res://scenes/player/wizard_player.tscn")
## Between the places where the wizard is tried, in any direction. An opening narrower than
## this may be missed.
const STRIDE_M: float = 0.5
## The highest edge that a wizard walks over.
const STEP_M: float = 0.3
## Of what a module has to reach on foot: its ways in, its loot and its altars.
const PLACES: Array[StringName] = [&"module_connectors", &"loot_spots", &"spell_altars"]
## Still only floor, walls and doors, until M3.3.
const UNFINISHED: Array[String] = ["module_06_cold_storage.tscn", "module_07_stockroom.tscn",
		"module_08_checkouts.tscn", "module_09_manager_office.tscn", "module_10_loading_dock.tscn"]
## The models of M3.9, lying along the -Z of their place: the fan and the conveyor.
const TRAPS: Array[Vector3] = [Vector3(1.64, 2.39, 1.02), Vector3(1.61, 0.38, 4.0)]
## A giant pigeon that sits down, and how high its nest is at least.
const PIGEON: Vector3 = Vector3(1.7, 1.6, 1.7)
const NEST_M: float = 2.0


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	for file: String in ResourceLoader.list_directory(FOLDER):
		var module: Node3D = (load(FOLDER + file) as PackedScene).instantiate() as Node3D
		tree.root.add_child(module)
		await tree.physics_frame
		await tree.physics_frame
		equal.call(_see_through(module), [], "%s: whatever is solid also blocks the view" % file)
		equal.call(_connectors(module) > 0, true, "%s: the next module has somewhere to connect" % file)
		equal.call([_triangles(module) <= MAX_TRIANGLES, _shadow_lights(module) <= MAX_SHADOW_LIGHTS],
				[true, true], "%s: within the budget of a module" % file)
		equal.call(_out_of_reach(module), [],
				"%s: on foot from one way in to all the others, the loot and the altars" % file)
		if not file in UNFINISHED:
			equal.call(_empty_groups(module), [], "%s: has loot, an altar, traps and nests" % file)
			equal.call(_misplaced(module), [], "%s: its traps and its nests fit where they go" % file)
		module.free()
		if not file in UNFINISHED:
			equal.call(await SolidAsSeen.unlike(tree, FOLDER + file), [], "%s: what is seen is solid" % file)


func _see_through(module: Node3D) -> Array:
	return module.find_children("*", "StaticBody3D", true, false).filter(func(body: Node) -> bool:
		return (body as StaticBody3D).collision_layer & WORLD_STATIC_AND_LOS != WORLD_STATIC_AND_LOS
	).map(func(body: Node) -> String: return module.get_path_to(body))


func _connectors(module: Node3D) -> int:
	return module.find_children("*", "Marker3D", true, false).filter(func(marker: Node) -> bool:
		return marker.is_in_group(&"module_connectors")).size()


## What the player sees: the mesh that only casts the shadows repeats the same pieces.
func _triangles(module: Node3D) -> int:
	var total: int = 0
	for node: Node in module.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			total += piece.mesh.get_faces().size() / 3
	return total


func _shadow_lights(module: Node3D) -> int:
	return module.find_children("*", "Light3D", true, false).filter(func(light: Node) -> bool:
		return (light as Light3D).shadow_enabled).size()


## The places of the module that a wizard who comes in by its first connector cannot walk
## to: what is in reach of the hands from somewhere on the floor.
func _out_of_reach(module: Node3D) -> Array:
	var places: Array = module.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool:
		return PLACES.any(node.is_in_group))
	var ways_in: Array = places.filter(func(node: Node) -> bool: return node.is_in_group(PLACES[0]))
	var floor_there: Array[Vector3] = walked_from(module, (ways_in[0] as Node3D).global_position)
	return places.filter(func(node: Node) -> bool:
		var there: Vector3 = (node as Node3D).global_position
		var reach_m: float = STEP_M if node in ways_in else SpellAltar.REACH_M
		return floor_there.all(func(here: Vector3) -> bool: return here.distance_to(there) > reach_m)
	).map(func(node: Node) -> String: return module.get_path_to(node))


## Where on the floor the body of a wizard fits, stride by stride from there.
static func walked_from(module: Node3D, there: Vector3) -> Array[Vector3]:
	var wizard: Node = WIZARD.instantiate()
	var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	body.shape = (wizard.find_children("*", "CollisionShape3D", false)[0] as CollisionShape3D).shape
	wizard.free()
	body.collision_mask = WORLD_STATIC_AND_LOS
	var half_m: float = body.shape.get_debug_mesh().get_aabb().size.y * 0.5
	var space: PhysicsDirectSpaceState3D = module.get_world_3d().direct_space_state
	var floors: Dictionary[Vector2i, Vector3] = {Vector2i.ZERO: there}
	var next: Array[Vector2i] = [Vector2i.ZERO]
	while not next.is_empty():
		var from: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if floors.has(from + way):
				continue
			var step: Vector3 = floors[from] + Vector3(way.x, 0.0, way.y) * STRIDE_M
			var ground: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
					step + Vector3.UP * STEP_M, step + Vector3.DOWN * STEP_M, WORLD_STATIC_AND_LOS))
			if ground.is_empty():
				continue
			body.transform.origin = ground["position"] + Vector3.UP * (half_m + 0.05)
			if space.intersect_shape(body, 1).is_empty():
				floors[from + way] = ground["position"]
				next.append(from + way)
	return floors.values()


func _empty_groups(module: Node3D) -> Array:
	return [&"loot_spots", &"spell_altars", &"trap_spots", &"nest_spots"].filter(
			func(group: StringName) -> bool: return _in_group(module, group).is_empty())


func _in_group(module: Node3D, group: StringName) -> Array:
	return module.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool:
		return node.is_in_group(group))


## The places where a trap or a pigeon would be inside something, or in the air.
func _misplaced(module: Node3D) -> Array:
	var walked: Array[Vector3] = walked_from(module,
			(_in_group(module, PLACES[0])[0] as Node3D).global_position)
	return _in_group(module, &"trap_spots").filter(func(spot: Node3D) -> bool:
		return (TRAPS.any(func(size: Vector3) -> bool: return not _fits(spot, size))
				or walked.all(func(here: Vector3) -> bool:
					return here.distance_to(spot.global_position) > STRIDE_M))
	).map(module.get_path_to) + _in_group(module, &"nest_spots").filter(func(spot: Node3D) -> bool:
		return not _fits(spot, PIGEON) or spot.position.y < NEST_M
	).map(module.get_path_to)


## On something solid, with nothing solid in the way.
func _fits(spot: Node3D, size: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = spot.get_world_3d().direct_space_state
	var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	body.shape = box
	body.transform = spot.global_transform.translated_local(Vector3.UP * (size.y * 0.5 + 0.05))
	body.collision_mask = WORLD_STATIC_AND_LOS
	var foot: Vector3 = spot.global_position
	return space.intersect_shape(body, 1).is_empty() and not space.intersect_ray(
			PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.05, foot + Vector3.DOWN * 0.15,
			WORLD_STATIC_AND_LOS)).is_empty()
