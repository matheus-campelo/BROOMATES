class_name IslandGenerator
extends Node3D
## Builds the island of the night behind its landing: the nine modules of the market, joined
## door to door. Only the seed of the room travels. Every computer knows the night, and
## finds the same place for each module by itself (IslandLayout, CONTRACTS 7.12).
##
## Tree: Route > Island (Haven, module_01_parking_lot.tscn)
##       |- EntranceConnector (Marker3D), where the market begins
##       '- Market (IslandGenerator) > Module02Entrance..Module10LoadingDock, made here
##
## The modules are made once and only move from night to night. So the tree, which numbers
## the altars (GrimoireSync), is always in the same order.

const CONNECTORS: StringName = &"module_connectors"
const CELL_M: float = 16.0
## The entrance first, as in IslandLayout.
const MODULES: Array[PackedScene] = [
	preload("res://scenes/world/modules/module_02_entrance.tscn"),
	preload("res://scenes/world/modules/module_03_aisle_a.tscn"),
	preload("res://scenes/world/modules/module_04_aisle_b.tscn"),
	preload("res://scenes/world/modules/module_05_aisle_c.tscn"),
	preload("res://scenes/world/modules/module_06_cold_storage.tscn"),
	preload("res://scenes/world/modules/module_07_stockroom.tscn"),
	preload("res://scenes/world/modules/module_08_checkouts.tscn"),
	preload("res://scenes/world/modules/module_09_manager_office.tscn"),
	preload("res://scenes/world/modules/module_10_loading_dock.tscn"),
]

## The landing opens to the back, where the market is.
var _doors: Array[Array] = [[Vector2i.UP]]
var _layout: IslandLayout = null
## The one that _layout is of, or comes after.
var _number: int = 0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _entrance: Marker3D = $"../EntranceConnector"


func _ready() -> void:
	for scene: PackedScene in MODULES:
		var module: Node3D = scene.instantiate() as Node3D
		_doors.append(doors_in(module))
		MeshMerge.merge(module)
		add_child(module)
	_build()
	# On the host this comes before night_started, which lays the loot on the island.
	_game.phase_changed.connect(_build.unbind(1))


func get_layout() -> IslandLayout:
	return _layout


## No two nights of a room have the same one, not even after a lost cycle.
static func number_of(world_seed: int, nights: int) -> int:
	return hash([world_seed, nights])


## Which way each connector of a module leads. They are in the middle of its sides.
static func doors_in(module: Node3D) -> Array[Vector2i]:
	var ways: Array[Vector2i] = []
	for marker: Node in module.find_children("*", "Marker3D", true, false):
		if marker.is_in_group(CONNECTORS):
			var side: Vector3 = (marker as Marker3D).position / (CELL_M * 0.5)
			ways.append(Vector2i(roundi(side.x), roundi(side.z)))
	return ways


func _build() -> void:
	var number: int = number_of(_net.world_seed, _game.nights)
	if _layout != null and _number == number:
		return
	_number = number
	_layout = IslandLayout.of(number, _doors)
	position = _entrance.position + Vector3.FORWARD * CELL_M * 0.5
	for index: int in get_child_count():
		var module: Node3D = get_child(index) as Node3D
		var cell: Vector2i = _layout.cells[index + 1]
		module.position = Vector3(cell.x, 0.0, cell.y) * CELL_M
		module.rotation.y = _layout.turns[index + 1] * PI * 0.5
		module.reset_physics_interpolation()
