class_name LootItem
extends SharedCrate
## A piece of loot, carried and stowed like any crate and sold at the end of the night
## (NightSale). What it is comes from its data, shape included. A hit above what the data
## bears takes integrity from it (GDD 3.3): only the host judges that, and the others
## hear of it with the item's place (CONTRACTS 7.5).
##
## Tree: LootItem (RigidBody3D, layers grabbable_loot and winch_target, group grabbable)
##       |- HookPoint (Marker3D)
##       '- the shape of its data (CollisionShape3D > MeshInstance3D joined by MeshMerge)

## It broke a little, and is worth this much less. On every computer.
signal chipped(coins: int)

## Integrity that each m/s above what it bears takes.
const LOSS_PER_MPS: float = 0.1
## From farther it is a few pixels, and seven of them cost a draw call for each color.
const SHOW_M: float = 60.0
## The integrity travels in percent, and the host has to sell what the others see.
const PERCENT: float = 0.01

@export var data: ItemData

## Host only: the peer id of whoever had it in hands last, 0 for nobody tonight.
var last_holder: int = 0

var _worth: int = 0
var _hits: FragileHits = null


func _ready() -> void:
	var shape: Node3D = data.mesh_scene.instantiate() as Node3D
	MeshMerge.merge(shape, [], SHOW_M)
	add_child(shape)
	mass = data.weight_kg / BroomCargo.CARGO_KG_PER_MASS
	set_meta(&"heavy", data.requires_two_hands)
	set_meta(&"score_value", data.base_value)
	_worth = worth()
	if multiplayer.is_server():
		_hits = FragileHits.new(data.impact_damage_speed)
		_hits.hit.connect(_on_hit)


func _physics_process(_delta: float) -> void:
	if _hits != null:
		last_holder = holder if holder != 0 else last_holder
		var loose: Array[Node] = []
		if is_in_group(&"grabbable"):
			loose.append(self)
		_hits.poll(loose)
	var worth_now: int = worth()
	if worth_now < _worth:
		chipped.emit(_worth - worth_now)
	_worth = worth_now


func worth() -> int:
	return ItemWorth.points_of(self)


## Host only: as good as new, for a new night.
func mend() -> void:
	last_holder = 0
	ItemWorth.set_integrity(self, 1.0)


func _on_hit(_at: Vector3, change: Vector3) -> void:
	var loss: float = (change.length() - data.impact_damage_speed) * LOSS_PER_MPS
	ItemWorth.set_integrity(self, snappedf(ItemWorth.integrity_of(self) - loss, PERCENT))
