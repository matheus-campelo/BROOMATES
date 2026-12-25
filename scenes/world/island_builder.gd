class_name IslandBuilder
extends Node3D
## Connects modules 02-10 north of module_01_parking_lot at runtime on a 16x16 m grid,
## deterministic from the room seed and validated by BFS (10/10 reachable, zero overlap).
## Never moves PowerDoor nor expands Haven.reach in +Z or lower min_y.
##
## Tree: Route > GeneratedModules (IslandBuilder)
##       |- Walkway (StaticBody3D, layer 513, mask 0: Deck/Shape/Rail meshes)
##       '- Module02Entrance .. Module10LoadingDock (instantiated module scenes)

const MODULE_SIZE_M: float = 16.0
const ANCHOR_OFFSET: Vector3 = Vector3(0.0, 0.0, -48.0)
const REACH_PAD_M: float = 8.0
const MAX_SEED_ATTEMPTS: int = 32
const TOTAL_MODULES: int = 10
const STATIC_AND_LOS_LAYER: int = 513
const DRAW_RANGE_M: float = 90.0

const ASPHALT_MAT: Material = preload("res://assets/materials/island_asphalt.tres")
const RAIL_MAT: Material = preload("res://assets/materials/arena_market_yellow.tres")

const ROOT_ID: StringName = &"module_01_parking_lot"
const ENTRY_ID: StringName = &"module_02_entrance"

const MODULE_SCENES: Dictionary[StringName, String] = {
	&"module_02_entrance": "res://scenes/world/modules/module_02_entrance.tscn",
	&"module_03_aisle_a": "res://scenes/world/modules/module_03_aisle_a.tscn",
	&"module_04_aisle_b": "res://scenes/world/modules/module_04_aisle_b.tscn",
	&"module_05_aisle_c": "res://scenes/world/modules/module_05_aisle_c.tscn",
	&"module_06_cold_storage": "res://scenes/world/modules/module_06_cold_storage.tscn",
	&"module_07_stockroom": "res://scenes/world/modules/module_07_stockroom.tscn",
	&"module_08_checkouts": "res://scenes/world/modules/module_08_checkouts.tscn",
	&"module_09_manager_office": "res://scenes/world/modules/module_09_manager_office.tscn",
	&"module_10_loading_dock": "res://scenes/world/modules/module_10_loading_dock.tscn",
}

const MODULE_CONNECTORS: Dictionary[StringName, Array] = {
	&"module_02_entrance": [&"N", &"S", &"E", &"W"],
	&"module_03_aisle_a": [&"N", &"S"],
	&"module_04_aisle_b": [&"N", &"S", &"E"],
	&"module_05_aisle_c": [&"N", &"S", &"W"],
	&"module_06_cold_storage": [&"S", &"E"],
	&"module_07_stockroom": [&"N", &"S", &"W"],
	&"module_08_checkouts": [&"N", &"S", &"E", &"W"],
	&"module_09_manager_office": [&"S"],
	&"module_10_loading_dock": [&"S", &"W"],
}

## Grid +Y goes north (-Z); gy >= 0 keeps every room clear of module_01 and PowerDoor.
const DIR_OFFSET: Dictionary[StringName, Vector2i] = {
	&"N": Vector2i(0, 1),
	&"S": Vector2i(0, -1),
	&"E": Vector2i(1, 0),
	&"W": Vector2i(-1, 0),
}

const DIR_OPPOSITE: Dictionary[StringName, StringName] = {
	&"N": &"S",
	&"S": &"N",
	&"E": &"W",
	&"W": &"E",
}

## Verified 10/10 connected layout (used only if all randomized seed attempts fail BFS).
const CANONICAL_LAYOUT: Dictionary[StringName, Vector2i] = {
	&"module_02_entrance": Vector2i(0, 0),
	&"module_03_aisle_a": Vector2i(0, 1),
	&"module_08_checkouts": Vector2i(0, 2),
	&"module_09_manager_office": Vector2i(0, 3),
	&"module_04_aisle_b": Vector2i(-1, 2),
	&"module_06_cold_storage": Vector2i(-1, 3),
	&"module_05_aisle_c": Vector2i(1, 2),
	&"module_10_loading_dock": Vector2i(1, 3),
	&"module_07_stockroom": Vector2i(1, 1),
}

var base_seed: int = 0
var used_seed: int = 0
var used_fallback: bool = false
var layout: Dictionary[StringName, Vector2i] = {}
var bfs_reachable: int = 0
var built_modules: Array[Node3D] = []


## Safe read of NetworkManager.local_training (works before or after training-dev merge).
static func is_local_training(net: Node) -> bool:
	if net == null:
		return false
	var value: Variant = net.get(&"local_training")
	return value is bool and (value as bool)


## Generates a deterministic, overlap-free 10/10 BFS-validated layout for a seed.
static func compute_layout(seed_value: int) -> Dictionary:
	for attempt: int in MAX_SEED_ATTEMPTS:
		var candidate_seed: int = seed_value + attempt
		var attempt_layout: Dictionary[StringName, Vector2i] = _try_generate(candidate_seed)
		if attempt_layout.size() == MODULE_SCENES.size():
			var count: int = bfs_reachable_count(attempt_layout)
			if count == TOTAL_MODULES and not has_overlap(attempt_layout):
				return {
					"layout": attempt_layout,
					"used_seed": candidate_seed,
					"fallback": false,
					"reachable": count,
				}
	var canonical: Dictionary[StringName, Vector2i] = CANONICAL_LAYOUT.duplicate()
	return {
		"layout": canonical,
		"used_seed": seed_value + MAX_SEED_ATTEMPTS,
		"fallback": true,
		"reachable": bfs_reachable_count(canonical),
	}


## Counts reachable modules starting from module_01_parking_lot via walkway -> module_02.
static func bfs_reachable_count(candidate: Dictionary[StringName, Vector2i]) -> int:
	if not candidate.has(ENTRY_ID):
		return 1
	var cell_to_id: Dictionary[Vector2i, StringName] = {}
	for mod_id: StringName in candidate:
		cell_to_id[candidate[mod_id]] = mod_id
	var visited: Dictionary[StringName, bool] = {ROOT_ID: true, ENTRY_ID: true}
	var queue: Array[StringName] = [ENTRY_ID]
	while not queue.is_empty():
		var current_id: StringName = queue.pop_front() as StringName
		var cell: Vector2i = candidate[current_id]
		var dirs: Array = MODULE_CONNECTORS.get(current_id, [])
		for raw_dir: Variant in dirs:
			var dir: StringName = raw_dir as StringName
			var neighbor_cell: Vector2i = cell + DIR_OFFSET[dir]
			if not cell_to_id.has(neighbor_cell):
				continue
			var neighbor_id: StringName = cell_to_id[neighbor_cell]
			if visited.has(neighbor_id):
				continue
			var neighbor_dirs: Array = MODULE_CONNECTORS.get(neighbor_id, [])
			if neighbor_dirs.has(DIR_OPPOSITE[dir]):
				visited[neighbor_id] = true
				queue.append(neighbor_id)
	return visited.size()


static func has_overlap(candidate: Dictionary[StringName, Vector2i]) -> bool:
	var seen: Dictionary[Vector2i, bool] = {}
	for mod_id: StringName in candidate:
		var cell: Vector2i = candidate[mod_id]
		if seen.has(cell):
			return true
		seen[cell] = true
	return false


static func grid_to_local(cell: Vector2i) -> Vector3:
	return ANCHOR_OFFSET + Vector3(float(cell.x) * MODULE_SIZE_M, 0.0, -float(cell.y) * MODULE_SIZE_M)


## Builds walkway + modules 02-10 aligned to island (module_01) and expands reach safely.
func build(island: Haven, seed_value: int) -> void:
	position = island.position
	base_seed = seed_value
	var result: Dictionary = compute_layout(seed_value)
	layout = result["layout"] as Dictionary[StringName, Vector2i]
	used_seed = int(result["used_seed"])
	used_fallback = bool(result["fallback"])
	bfs_reachable = int(result["reachable"])
	_build_walkway()
	for mod_id: StringName in layout:
		var packed: PackedScene = load(MODULE_SCENES[mod_id]) as PackedScene
		if packed == null:
			push_error("IslandBuilder: failed to load %s" % MODULE_SCENES[mod_id])
			continue
		var instance: Node3D = packed.instantiate() as Node3D
		instance.position = grid_to_local(layout[mod_id])
		add_child(instance)
		built_modules.append(instance)
	island.reach = expand_reach_safely(island.reach, layout)


## Expands reach ONLY in -Z and +-X (never +Z south or lower min_y).
static func expand_reach_safely(base_reach: AABB, placed: Dictionary[StringName, Vector2i]) -> AABB:
	var min_x: float = base_reach.position.x
	var max_x: float = maxf(base_reach.end.x, 30.0 + REACH_PAD_M)
	var min_z: float = minf(base_reach.position.z, -40.0 - REACH_PAD_M)
	var max_z: float = base_reach.end.z
	var min_y: float = base_reach.position.y
	var max_y: float = base_reach.end.y
	var half: float = MODULE_SIZE_M * 0.5
	for mod_id: StringName in placed:
		var center: Vector3 = grid_to_local(placed[mod_id])
		min_x = minf(min_x, center.x - half - REACH_PAD_M)
		max_x = maxf(max_x, center.x + half + REACH_PAD_M)
		min_z = minf(min_z, center.z - half - REACH_PAD_M)
	return AABB(Vector3(min_x, min_y, min_z), Vector3(max_x - min_x, max_y - min_y, max_z - min_z))


static func _try_generate(candidate_seed: int) -> Dictionary[StringName, Vector2i]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = candidate_seed
	var placed: Dictionary[StringName, Vector2i] = {ENTRY_ID: Vector2i(0, 0)}
	var occupied: Dictionary[Vector2i, StringName] = {Vector2i(0, 0): ENTRY_ID}
	var order: Array[StringName] = _ordered_ids(rng)
	for mod_id: StringName in order:
		var candidates: Array[Vector2i] = []
		var seen: Dictionary[Vector2i, bool] = {}
		var my_dirs: Array = MODULE_CONNECTORS[mod_id]
		for existing_id: StringName in placed:
			var base_cell: Vector2i = placed[existing_id]
			for raw_dir: Variant in MODULE_CONNECTORS[existing_id]:
				var dir: StringName = raw_dir as StringName
				if not my_dirs.has(DIR_OPPOSITE[dir]):
					continue
				var target: Vector2i = base_cell + DIR_OFFSET[dir]
				if target.y < 0 or occupied.has(target) or seen.has(target):
					continue
				seen[target] = true
				candidates.append(target)
		if candidates.is_empty():
			return placed
		var chosen: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		placed[mod_id] = chosen
		occupied[chosen] = mod_id
	return placed


static func _ordered_ids(rng: RandomNumberGenerator) -> Array[StringName]:
	var high: Array[StringName] = [&"module_08_checkouts"]
	var mid: Array[StringName] = [&"module_04_aisle_b", &"module_05_aisle_c", &"module_07_stockroom"]
	var low: Array[StringName] = [&"module_03_aisle_a", &"module_06_cold_storage", &"module_10_loading_dock"]
	var leaf: Array[StringName] = [&"module_09_manager_office"]
	_shuffle(mid, rng)
	_shuffle(low, rng)
	var result: Array[StringName] = []
	result.append_array(high)
	result.append_array(mid)
	result.append_array(low)
	result.append_array(leaf)
	return result


static func _shuffle(items: Array[StringName], rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: StringName = items[i]
		items[i] = items[j]
		items[j] = tmp


## East-bypass walkway from parking lot (x=19, z=-14) around Shop & Tree2 to module_02 south door.
func _build_walkway() -> void:
	var walkway: StaticBody3D = StaticBody3D.new()
	walkway.name = &"Walkway"
	walkway.collision_layer = STATIC_AND_LOS_LAYER
	walkway.collision_mask = 0
	# Segment A: exit east past parking lot edge (clear of LootSpot8 and Tree2).
	_add_slab(walkway, &"EastExit", Vector3(23.5, -0.2, -14.0), Vector3(9.0, 0.4, 4.0))
	# Segment B: north bridge east of Shop parapet (15.5) and Tree2 (22.8).
	_add_slab(walkway, &"NorthBridge", Vector3(26.0, -0.2, -26.0), Vector3(4.0, 0.4, 28.0))
	# Segment C: west apron connecting straight into module_02 Connector_South at (0, 0, -40).
	_add_slab(walkway, &"EntryApron", Vector3(13.0, -0.2, -38.0), Vector3(30.0, 0.4, 4.0))
	_add_rail(walkway, &"RailNorth", Vector3(12.0, 0.14, -39.85), Vector3(24.0, 0.28, 0.3))
	_add_rail(walkway, &"RailEast", Vector3(27.85, 0.14, -26.0), Vector3(0.3, 0.28, 28.0))
	add_child(walkway)


func _add_slab(parent: StaticBody3D, slab_name: StringName, center: Vector3, size: Vector3) -> void:
	var mesh_node: MeshInstance3D = MeshInstance3D.new()
	mesh_node.name = slab_name
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	mesh_node.material_override = ASPHALT_MAT
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_node.visibility_range_end = DRAW_RANGE_M
	mesh_node.position = center
	parent.add_child(mesh_node)
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	shape_node.name = StringName(String(slab_name) + "Shape")
	var col: BoxShape3D = BoxShape3D.new()
	col.size = size
	shape_node.shape = col
	shape_node.position = center
	parent.add_child(shape_node)


func _add_rail(parent: StaticBody3D, rail_name: StringName, center: Vector3, size: Vector3) -> void:
	var mesh_node: MeshInstance3D = MeshInstance3D.new()
	mesh_node.name = rail_name
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh_node.mesh = box
	mesh_node.material_override = RAIL_MAT
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh_node.visibility_range_end = DRAW_RANGE_M
	mesh_node.position = center
	parent.add_child(mesh_node)
