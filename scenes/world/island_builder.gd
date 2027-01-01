@static_unload
class_name IslandBuilder
extends Node3D
## Instantiates the BFS-validated layout from IslandLayout north of module_01_parking_lot
## with an east-bypass walkway clear of PowerDoor, LootSpot1..10, and the module_02 doorway.
##
## Tree: Route > GeneratedModules (IslandBuilder)
##       |- Walkway (walkway.tscn), from the lot (x=19, z=-14) around the shop to the door of module_02
##       '- Module02Entrance .. Module10LoadingDock (instantiated module scenes)

const WALKWAY: PackedScene = preload("res://scenes/world/walkway.tscn")
## How far the pieces of the island are drawn (docs/CONTRACTS.md 10): their scenes say it.
const DRAW_RANGE_M: float = 90.0

## Modules made before the arena, for the island that is built next.
static var ready_made: Dictionary[StringName, Node3D] = {}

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
	add_child(WALKWAY.instantiate())
	for mod_id: StringName in IslandLayout.MODULE_SCENES:
		var instance: Node3D = ready_made[mod_id] if ready_made.has(mod_id) else make(mod_id)
		ready_made.erase(mod_id)
		add_child(instance)
		built_modules.append(instance)
	arrange(seed_value)


static func make(mod_id: StringName) -> Node3D:
	var instance: Node3D = (load(IslandLayout.MODULE_SCENES[mod_id]) as PackedScene).instantiate() as Node3D
	MeshMerge.merge(instance)
	return instance


## Frees what no island took.
static func discard() -> void:
	for instance: Node3D in ready_made.values():
		instance.free()
	ready_made.clear()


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
