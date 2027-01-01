class_name IslandModuleTests
extends RefCounted
## What every module of the night's island must be, whoever builds it. Called by
## tests/run_tests.gd.
## Intent: docs/CONTRACTS.md 1 (solid and opaque means layers 1 and 10, or the Mannequin
## sees through it), 3 (where the next module connects) and 10 (the budget of a module),
## and docs/GDD.md 4.2 (every part of the island is reached from the landing, on foot).
## Also docs/PROGRESS.md M3.2 and M3.3: shelves, counters and roofs are solid, and there is
## loot, an altar and room for what comes later: traps, nests, mannequins and puzzles.
## And docs/progress/m4.md M4.5a: the light of a finished room stays in it.

const FOLDER: String = "res://scenes/world/modules/"
const MAX_TRIANGLES: int = 60000
const MAX_SHADOW_LIGHTS: int = 2
## From the middle of a module to what another one beside it shows: past the walls of both.
const NEXT_ROOM_M: float = 8.5
const KEEP_THEIR_LIGHT: Array[String] = ["module_08_checkouts.tscn",
		"module_09_manager_office.tscn", "module_10_loading_dock.tscn"]
## Of what a module has to reach on foot: its ways in, its loot and its altars.
const PLACES: Array[StringName] = [&"module_connectors", &"loot_spots", &"spell_altars"]
## The traps that stand in the way, each with the size it takes along the -Z of its place.
const TRAPS: Dictionary[PackedScene, Vector3] = {
	preload("res://scenes/traps/industrial_fan.tscn"): Vector3(1.64, 2.39, 1.02),
	preload("res://scenes/traps/conveyor.tscn"): Vector3(1.61, 0.38, 4.0),
}
## From the place of a trap, turned as TrapSync does: what the longest wind and the longest
## belt reach.
const TRAP_REACH: AABB = AABB(Vector3(-0.9, -1.0, -6.5), Vector3(1.8, 3.0, 8.5))
## Who copies a spell with the book in hands, and how far in front of the altar.
const READER: Vector3 = Vector3(1.0, 1.8, 1.0)
const READER_M: float = 1.8
## A giant pigeon that sits down, and how high its nest is at least.
const PIGEON: Vector3 = Vector3(1.7, 1.6, 1.7)
const NEST_M: float = 2.0
## What waits for a place of its own: the mannequin of M3.8 with room to turn, and from
## M3.10 the seesaw, an altar with its ring and the door that the plates open.
const LATER: Dictionary[StringName, Vector3] = {&"mannequin_spots": Vector3(1.2, 2.0, 1.2),
		&"seesaw_spots": Vector3(1.44, 0.76, 3.8), &"high_altar_spots": Vector3(1.7, 1.9, 1.7),
		&"plate_door_spots": Vector3(3.56, 3.28, 0.7)}
## Both plates outside the door and whoever stands on them, from the way in to the office.
const ON_PLATES: Vector3 = Vector3(3.5, 2.0, 2.5)
## The seesaw and whoever gets on it from beside.
const ON_SEESAW: Vector3 = Vector3(2.6, 2.0, 3.8)


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	var later: Array[StringName] = []
	for file: String in ResourceLoader.list_directory(FOLDER):
		var module: Node3D = (load(FOLDER + file) as PackedScene).instantiate() as Node3D
		tree.root.add_child(module)
		await tree.physics_frame
		await tree.physics_frame
		equal.call(_see_through(module), [], "%s: whatever is solid also blocks the view" % file)
		equal.call(_connectors(module) > 0, true, "%s: the next module has somewhere to connect" % file)
		equal.call([_triangles(module) <= MAX_TRIANGLES, _shadow_lights(module) <= MAX_SHADOW_LIGHTS],
				[true, true], "%s: within the budget of a module" % file)
		if file in KEEP_THEIR_LIGHT:
			equal.call(_shining_next_door(module), [], "%s: no lamp lights the room next door through the wall" % file)
		equal.call(_out_of_reach(module), [],
				"%s: on foot from one way in to all the others, the loot and the altars" % file)
		equal.call(_empty_groups(module), [], "%s: has loot, an altar, traps and nests" % file)
		equal.call(_misplaced(module), [], "%s: its traps, its nests and whoever copies at its altar fit where they go" % file)
		equal.call(_moved_by_traps(module), [], "%s: no trap moves what waits for the group, nor blows at another trap" % file)
		equal.call(await _cut_off_by_traps(module), [], "%s: and there is a way around the traps" % file)
		equal.call(_no_room_for_later(module), [],
				"%s: mannequins, seesaw, high altar, plates and their door fit where they go" % file)
		later.append_array(LATER.keys().filter(func(group: StringName) -> bool:
			return not _in_group(module, group).is_empty()))
		module.free()
		equal.call(await SolidAsSeen.unlike(tree, FOLDER + file), [], "%s: what is seen is solid" % file)
	equal.call(LATER.keys().filter(func(group: StringName) -> bool: return later.count(group) != 1), [],
			"One module waits for the mannequins and one for each puzzle")


## The solids that stop a wizard and not the view, where no glass or ice is seen.
func _see_through(module: Node3D) -> Array:
	var glass: PackedVector3Array = SolidAsSeen.faces_of(module, SolidAsSeen.is_glass)
	return module.find_children("*", "CollisionShape3D", true, false).filter(func(node: Node) -> bool:
		var solid: CollisionShape3D = node as CollisionShape3D
		var body: StaticBody3D = solid.get_parent() as StaticBody3D
		if body == null or (body.collision_layer & FreeRoom.WORLD_STATIC_AND_LOS
				== FreeRoom.WORLD_STATIC_AND_LOS):
			return false
		var fills: AABB = solid.global_transform * solid.shape.get_debug_mesh().get_aabb()
		return not Array(glass).any(fills.has_point)
	).map(func(solid: Node) -> String: return module.get_path_to(solid))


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


## The lamps that no shadow stops and that reach where the next room starts.
func _shining_next_door(module: Node3D) -> Array:
	return module.find_children("*", "Light3D", true, false).filter(func(light: Light3D) -> bool:
		if light.shadow_enabled:
			return false
		for side: int in 4:
			for along: int in range(-8, 9):
				for up: int in 10:
					var there: Vector3 = Vector3(along, up * 0.5, NEXT_ROOM_M).rotated(Vector3.UP, side * PI * 0.5)
					var ray: Vector3 = light.to_local(module.to_global(there))
					if ray.length() < light.get_param(Light3D.PARAM_RANGE) and (light is OmniLight3D
							or rad_to_deg(ray.angle_to(Vector3.FORWARD)) < light.get_param(Light3D.PARAM_SPOT_ANGLE)):
						return true
		return false).map(module.get_path_to)


## The places of the module that a wizard who comes in by its first connector cannot walk
## to: what is in reach of the hands from somewhere on the floor.
func _out_of_reach(module: Node3D) -> Array:
	var places: Array = module.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool:
		return PLACES.any(node.is_in_group))
	var ways_in: Array = places.filter(func(node: Node) -> bool: return node.is_in_group(PLACES[0]))
	var floor_there: Array[Vector3] = FreeRoom.walked_from(module, (ways_in[0] as Node3D).global_position)
	return places.filter(func(node: Node) -> bool:
		var there: Vector3 = (node as Node3D).global_position
		var reach_m: float = FreeRoom.STEP_M if node in ways_in else SpellAltar.REACH_M
		return floor_there.all(func(here: Vector3) -> bool: return here.distance_to(there) > reach_m)
	).map(func(node: Node) -> String: return module.get_path_to(node))


func _empty_groups(module: Node3D) -> Array:
	return [&"loot_spots", &"spell_altars", &"trap_spots", &"nest_spots"].filter(
			func(group: StringName) -> bool: return _in_group(module, group).is_empty())


func _in_group(module: Node3D, group: StringName) -> Array:
	return module.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool:
		return node.is_in_group(group))


## The places where a trap, a pigeon or whoever stands in front of an altar would be inside
## something, or in the air.
func _misplaced(module: Node3D) -> Array:
	var walked: Array[Vector3] = FreeRoom.walked_from(module,
			(_in_group(module, PLACES[0])[0] as Node3D).global_position)
	return _in_group(module, &"trap_spots").filter(func(spot: Node3D) -> bool:
		return (TRAPS.values().any(func(size: Vector3) -> bool: return not FreeRoom.fits(spot, size))
				or walked.all(func(here: Vector3) -> bool:
					return here.distance_to(spot.global_position) > FreeRoom.STRIDE_M))
	).map(module.get_path_to) + _in_group(module, &"nest_spots").filter(func(spot: Node3D) -> bool:
		return not FreeRoom.fits(spot, PIGEON) or spot.position.y < NEST_M
	).map(module.get_path_to) + _in_group(module, PLACES[2]).filter(func(altar: Node3D) -> bool:
		return not FreeRoom.is_free(module, READER,
				altar.global_transform.translated_local(Vector3(0.0, 0.05, READER_M)))
	).map(module.get_path_to)


## The places where something of LATER would be inside something, in the air or, on the
## floor, away from whoever walks. And the way of whoever the seesaw throws, up and over to
## the high altar, and the plates on the other side of the door.
func _no_room_for_later(module: Node3D) -> Array:
	var walked: Array[Vector3] = FreeRoom.walked_from(module,
			(_in_group(module, PLACES[0])[0] as Node3D).global_position)
	var wrong: Array = []
	for group: StringName in LATER:
		wrong += _in_group(module, group).filter(func(spot: Node3D) -> bool:
			return not FreeRoom.fits(spot, LATER[group]) or (group != &"high_altar_spots"
					and walked.all(func(here: Vector3) -> bool:
						return here.distance_to(spot.global_position) > FreeRoom.STRIDE_M)))
	for seesaw: Node3D in _in_group(module, &"seesaw_spots"):
		wrong += _in_group(module, &"high_altar_spots").filter(_is_shut_from.bind(seesaw))
	wrong += _ways_to_the_office(module).filter(func(way: Node3D) -> bool:
		return not FreeRoom.is_free(module, ON_PLATES,
				way.global_transform.translated_local(Vector3(0.0, 0.05, ON_PLATES.z * 0.5))))
	return wrong.map(module.get_path_to)


## Any room with a way north may have the office there.
func _ways_to_the_office(module: Node3D) -> Array:
	return _in_group(module, PLACES[0]).filter(func(way: Node3D) -> bool: return way.position.z < -7.0)


func _is_shut_from(altar: Node3D, seesaw: Node3D) -> bool:
	var from: Vector3 = seesaw.global_position + Vector3.UP
	var top: Vector3 = Vector3(from.x, altar.global_position.y + NEST_M, from.z)
	var over: Vector3 = Vector3(altar.global_position.x, top.y, altar.global_position.z)
	return [[from, top], [top, over]].any(func(way: Array) -> bool:
		var length: Vector3 = (way[1] - way[0]).abs()
		return not FreeRoom.is_free(altar, length + Vector3(0.8, 1.7, 0.8),
				Transform3D(Basis.IDENTITY, (way[0] + way[1]) * 0.5 - Vector3.UP * length.y * 0.5)))


## The places of loot and carts that a trap would empty before anybody comes, those where a
## mannequin would wait in the wind, and those of another trap: a fan there would blow whoever
## flies off a mine back onto it. And the traps that would move whoever is busy with a puzzle.
func _moved_by_traps(module: Node3D) -> Array:
	var traps: Array = _in_group(module, &"trap_spots")
	var puzzles: Array = _ways_to_the_office(module).map(func(way: Node3D) -> AABB:
		return way.global_transform * _standing(ON_PLATES, ON_PLATES.z * 0.5))
	puzzles += _in_group(module, &"seesaw_spots").map(func(seesaw: Node3D) -> AABB:
		return seesaw.global_transform * _standing(ON_SEESAW, 0.0))
	return (_in_group(module, &"loot_spots") + _in_group(module, &"cart_spots")
			+ _in_group(module, &"mannequin_spots") + traps).filter(
			func(there: Node3D) -> bool: return traps.any(
					func(spot: Marker3D) -> bool: return spot != there and TRAP_REACH.has_point(
							there.global_position * TrapSync.into_the_room(spot)))
	).map(module.get_path_to) + traps.filter(func(spot: Marker3D) -> bool:
		return puzzles.any((TrapSync.into_the_room(spot) * TRAP_REACH).intersects)
	).map(module.get_path_to)


func _standing(size: Vector3, middle_z: float) -> AABB:
	return AABB(Vector3(-size.x * 0.5, 0.0, middle_z - size.z * 0.5), size)


## What is out of reach on foot with the same trap in every place, for each of them.
func _cut_off_by_traps(module: Node3D) -> Array:
	var cut_off: Array = []
	for trap: PackedScene in TRAPS:
		var traps: Array[Node3D] = []
		for spot: Node in _in_group(module, &"trap_spots"):
			traps.append(trap.instantiate() as Node3D)
			spot.add_child(traps[-1])
		await module.get_tree().physics_frame
		await module.get_tree().physics_frame
		cut_off.append_array(_out_of_reach(module))
		for placed: Node3D in traps:
			placed.free()
	return cut_off
