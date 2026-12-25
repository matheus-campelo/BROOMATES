class_name IslandBuilder
extends Node3D
## Instantiates the BFS-validated layout from IslandLayout north of module_01_parking_lot
## with an east-bypass walkway clear of PowerDoor, LootSpot1..10, and the module_02 doorway.
##
## Tree: Route > GeneratedModules (IslandBuilder)
##       |- Walkway (StaticBody3D, layer 513, mask 0: Deck/Shape/Rail meshes)
##       '- Module02Entrance .. Module10LoadingDock (instantiated module scenes)

const STATIC_AND_LOS_LAYER: int = 513
const DRAW_RANGE_M: float = 90.0

const ASPHALT_MAT: Material = preload("res://assets/materials/island_asphalt.tres")
const RAIL_MAT: Material = preload("res://assets/materials/arena_market_yellow.tres")

var base_seed: int = 0
var used_seed: int = 0
var used_fallback: bool = false
var layout: Dictionary[StringName, Vector2i] = {}
var bfs_reachable: int = 0
## In the order of IslandLayout.MODULE_SCENES.
var built_modules: Array[Node3D] = []
var _island: Haven = null
## Without any market.
var _lot_reach: AABB = AABB()


## Makes the walkway and modules 02-10, once: from night to night they only move. So the
## tree, which numbers the altars (GrimoireSync), has the same order on every computer.
func build(island: Haven, seed_value: int) -> void:
	_island = island
	_lot_reach = island.reach
	position = island.position
	_build_walkway()
	for mod_id: StringName in IslandLayout.MODULE_SCENES:
		var instance: Node3D = (load(IslandLayout.MODULE_SCENES[mod_id]) as PackedScene).instantiate() as Node3D
		MeshMerge.merge(instance)
		add_child(instance)
		built_modules.append(instance)
	arrange(seed_value)


## Joins the modules the way that seed says and lets the island reach around them.
func arrange(seed_value: int) -> void:
	if base_seed == seed_value and not layout.is_empty():
		return
	base_seed = seed_value
	var result: Dictionary = IslandLayout.compute_layout(seed_value)
	layout = result["layout"] as Dictionary[StringName, Vector2i]
	used_seed = int(result["used_seed"])
	used_fallback = bool(result["fallback"])
	bfs_reachable = int(result["reachable"])
	var ids: Array[StringName] = IslandLayout.MODULE_SCENES.keys()
	for index: int in ids.size():
		built_modules[index].position = IslandLayout.grid_to_local(layout[ids[index]])
		built_modules[index].reset_physics_interpolation()
	_island.reach = IslandLayout.expand_reach_safely(_lot_reach, layout)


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
	# Segment C: west apron covering X in [-2.5, 28.0] straight into module_02 Connector_South.
	_add_slab(walkway, &"EntryApron", Vector3(12.75, -0.2, -38.0), Vector3(30.5, 0.4, 4.0))
	# RailNorth spans X in [2.0, 28.0], leaving module_02 south doorway [-2.0, 2.0] unobstructed.
	_add_rail(walkway, &"RailNorth", Vector3(15.0, 0.14, -39.85), Vector3(26.0, 0.28, 0.3))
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
