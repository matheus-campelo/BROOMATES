class_name TrapSync
extends Node3D
## The traps of the night (GDD 5.2). Every computer deals the same ones to the same places,
## out of the number that also joins the island. The host moves the mines with the crates
## (CONTRACTS 7.5) and tells everybody what time it is for the fans and the clouds on the way.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, VfxDirector, WizardCrew
##       |- Crates > SpringMine, in the group mines; CrateSync
##       |- Route > Marker3D in the group trap_spots, in every module
##       '- TrapSync (Node3D, after all of them) > IndustrialFan and Conveyor, by turns, one
##          for each place that is left

const SPOTS: StringName = &"trap_spots"
const FAN: PackedScene = preload("res://scenes/traps/industrial_fan.tscn")
const CONVEYOR: PackedScene = preload("res://scenes/traps/conveyor.tscn")
const MINES: StringName = &"mines"
const BEAT_TICKS: int = 120
const SPRING_LOUD: float = 1.6

## What time it is for whatever repeats itself, on every computer: the fans and the clouds of
## the Crossing.
var beat_s: float = 0.0
## Where each trap is tonight.
var places: Dictionary[Node3D, Transform3D] = {}

var _traps: Array[Node3D] = []
var _fans: Array[IndustrialFan] = []
var _dealt_seed: int = 0

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _builder: IslandBuilder = ($"../Route" as Route).island_builder


func _ready() -> void:
	for mine: SpringMine in get_tree().get_nodes_in_group(MINES):
		mine.sprung.connect(_show_spring.bind(mine))
		_traps.append(mine)
	while _traps.size() < get_tree().get_nodes_in_group(SPOTS).size():
		var trap: Node3D = (FAN if get_child_count() % 2 == 0 else CONVEYOR).instantiate() as Node3D
		add_child(trap)
		_traps.append(trap)
		if trap is IndustrialFan:
			_fans.append(trap)
	_deal()
	# After Route, which moves the places by then.
	(get_node(^"/root/GameManager") as GameManagerNode).phase_changed.connect(_deal.unbind(1))


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	beat_s += delta
	for index: int in _fans.size():
		_fans[index].run(beat_s + IndustrialFan.CYCLE_S * index / _fans.size(), delta)
	if not multiplayer.is_server():
		return
	for trap: Node3D in _traps:
		if trap is SpringMine and not _arena.is_position_inside_bounds(trap.global_position):
			_put(trap)
	if Engine.get_physics_frames() % BEAT_TICKS == 0:
		for guest: int in _crew.get_guests():
			share_beat.rpc_id(guest, beat_s)


## Host to guest: what time it is.
@rpc("authority", "call_remote", "reliable")
func share_beat(host_beat_s: float) -> void:
	beat_s = host_beat_s


## Once a night, when the island has other places.
func _deal() -> void:
	if not places.is_empty() and _dealt_seed == _builder.base_seed:
		return
	_dealt_seed = _builder.base_seed
	var spots: Array[Node] = get_tree().get_nodes_in_group(SPOTS)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = _dealt_seed
	IslandLayout.shuffle(spots, dice)
	for index: int in _traps.size():
		places[_traps[index]] = into_the_room(spots[index] as Marker3D)
		_put(_traps[index])


## A place has two ways along it: the one to the middle of its module never sends anybody
## out of a door that opens to the abyss.
static func into_the_room(spot: Marker3D) -> Transform3D:
	var to_middle: Vector3 = (spot.owner as Node3D).global_position - spot.global_position
	var place: Transform3D = spot.global_transform
	return place if to_middle.dot(-place.basis.z) >= 0.0 else place.rotated_local(Vector3.UP, PI)


func _put(trap: Node3D) -> void:
	if not trap is SpringMine:
		trap.global_transform = places[trap]
		trap.reset_physics_interpolation()
	elif multiplayer.is_server():
		_arena.place(trap as RigidBody3D, places[trap] * (Vector3.UP * SpringMine.MIDDLE_M),
				BodySnapshot.Move.LAID_OUT, places[trap].basis)


func _show_spring(mine: SpringMine) -> void:
	_audio.play_at(&"spring", mine.global_position, SPRING_LOUD)
	_vfx.play_dust_at(mine.global_position, 1.4)
