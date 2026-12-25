class_name LootSync
extends Node
## The loot of the night (GDD 3.3): each night it is whole and back at its place on the
## island, and every computer shows what a hit cost. Who holds an item and where it is
## belong to CrateSync, and its integrity travels there too (CONTRACTS 7.5).
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, VfxDirector
##       |- Crates > LootItem, any number; CrateSync
##       |- Route > Island > Marker3D in the group loot_spots, one for each LootItem
##       '- LootSync (Node, after all of them)

const SPOTS: StringName = &"loot_spots"
const LOST_VALUE: PackedScene = preload("res://scenes/vfx/lost_value.tscn")

var loot: Array[LootItem] = []

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crates: CrateSync = $"../CrateSync"


func _ready() -> void:
	loot.assign($"../Crates".get_children().filter(
			func(crate: Node) -> bool: return crate is LootItem))
	for item: LootItem in loot:
		item.chipped.connect(_show_loss.bind(item))
	if multiplayer.is_server():
		(get_node(^"/root/GameManager") as GameManagerNode).night_started.connect(
				_lay_out.unbind(2))
		_lay_out()


## Host only: all of it, sold or not, from wherever it is.
func _lay_out() -> void:
	var spots: Array[Node] = get_tree().get_nodes_in_group(SPOTS)
	for index: int in loot.size():
		_crates.take_back(loot[index])
		loot[index].mend()
		_arena.place_body(loot[index], (spots[index] as Node3D).global_position)


func _show_loss(coins: int, item: LootItem) -> void:
	(_vfx.spawn(LOST_VALUE, item.global_position) as LostValue).show_coins(coins)
	_audio.play_at(&"fragile_impact", item.global_position)
