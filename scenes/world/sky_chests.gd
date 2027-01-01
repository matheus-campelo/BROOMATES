class_name SkyChests
extends Node
## Host only: the chests that hang from balloons beside the way to the island (GDD 4.3), whole
## and somewhere else each night. The hook of the winch takes one off its balloon, and from
## then on it is loot like any other (LootSync, NightSale). One that is lost on the way hangs
## again: falling is no way to deliver it.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, Broom > Winch
##       |- Crates > LootItem in the group sky_chests, after all the others; CrateSync
##       |- LootSync, which empties every LootItem as the island changes
##       '- Crossing > SkyChests (this)

const GROUP: StringName = &"sky_chests"
const CHEST: ItemData = preload("res://data/items/balloon_chest.tres")
## Loot looks at -Z, and the broom comes from +Z on its way to the island.
const TO_THE_BROOM: Basis = Basis(Vector3.UP, PI)
const BOB_M: float = 0.25
const BOB_RAD_PER_S: float = 1.3

var _chests: Array[LootItem] = []
var _spots: Array[Vector3] = []
## The ones on a balloon, and where.
var _hanging: Dictionary[LootItem, Vector3] = {}
var _time_s: float = 0.0

@onready var _arena: GreyboxArena = $"../../GreyboxArena"
@onready var _broom: Broom = $"../../Broom"
@onready var _crates: CrateSync = $"../../CrateSync"


func _ready() -> void:
	_chests.assign(get_tree().get_nodes_in_group(GROUP))
	set_physics_process(multiplayer.is_server())
	if multiplayer.is_server():
		_arena.body_placed.connect(_on_body_placed)


## All of them, on new balloons. The last island's are in LootSync's hands until then.
func hang(spots: Array[Vector3]) -> void:
	_spots = spots
	_hanging.clear()
	for index: int in mini(_chests.size(), _spots.size()):
		_hang(_chests[index])


func _physics_process(delta: float) -> void:
	_time_s += delta
	for chest: LootItem in _hanging.keys():
		if _broom.get_winch().get_load() == chest:
			_let_go(chest)
		else:
			chest.global_position = (_hanging[chest]
					+ Vector3.UP * BOB_M * sin(_time_s * BOB_RAD_PER_S))


func _hang(chest: LootItem) -> void:
	var spot: Vector3 = _spots[_chests.find(chest)]
	_crates.take_back(chest)
	chest.mend()
	chest.dress(CHEST)
	_arena.place(chest, spot, BodySnapshot.Move.LAID_OUT, TO_THE_BROOM)
	chest.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	chest.freeze = true
	chest.press(true)
	_hanging[chest] = spot


func _let_go(chest: LootItem) -> void:
	_hanging.erase(chest)
	chest.freeze = false
	chest.press(false)


func _on_body_placed(body: Node3D, _at: Vector3, reason: BodySnapshot.Move) -> void:
	var chest: LootItem = body as LootItem
	if chest in _hanging:
		_let_go(chest)  # somebody traded places with it
	elif reason == BodySnapshot.Move.FELL and chest in _chests and not _broom.is_anchored():
		_hang(chest)
