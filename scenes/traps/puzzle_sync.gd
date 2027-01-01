class_name PuzzleSync
extends Node3D
## The two puzzles that take a group (GDD 4.4). Every computer puts them where tonight's
## island waits for them; the host weighs them, keeps the time of the door and tells the
## others (CONTRACTS 7.14).
##
## Tree: OnlineWorld (online_world.tscn)
##       |- VfxDirector, WizardCrew, Route > Marker3D of each group in PLACES
##       |- PuzzleSync (Node3D) > WeightPlateDoor, LaunchSeesaw, HighAltar (SpellAltar)
##       '- GrimoireSync, which has to find the high altar

const PLACES: Dictionary[StringName, NodePath] = {
	&"plate_door_spots": ^"WeightPlateDoor",
	&"seesaw_spots": ^"LaunchSeesaw",
	&"high_altar_spots": ^"HighAltar",
}
## From the high altar, where whoever flies lands: a tumble slides one more metre.
const LANDING_M: float = 1.35

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _door: WeightPlateDoor = $WeightPlateDoor
@onready var _seesaw: LaunchSeesaw = $LaunchSeesaw
@onready var _altar: SpellAltar = $HighAltar


func _ready() -> void:
	_place()
	# After Route, which moves the places by then.
	(get_node(^"/root/GameManager") as GameManagerNode).phase_changed.connect(_place.unbind(1))
	if multiplayer.is_server():
		_crew.guest_entered.connect(func(guest: int) -> void:
			share_door.rpc_id(guest, _door.pressed, _door.left_s)
			share_seesaw.rpc_id(guest, _seesaw.is_tipped))


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	var was_open: bool = _door.left_s > 0.0
	_door.run(delta)
	if not multiplayer.is_server():
		return
	var pressed: int = _door.weigh()
	if pressed != _door.pressed or (was_open and _door.left_s == 0.0):
		for guest: int in _crew.get_guests():
			share_door.rpc_id(guest, pressed, _door.left_s)
		share_door(pressed, _door.left_s)
	var is_tipped: bool = _seesaw.weigh(delta)
	if is_tipped != _seesaw.is_tipped:
		# Before it throws, so that a guest's plank is out of the way of its own wizard.
		for guest: int in _crew.get_guests():
			share_seesaw.rpc_id(guest, is_tipped)
		share_seesaw(is_tipped)


## Host to guest: which plates are down, and how long the door stays open.
@rpc("authority", "call_remote", "reliable")
func share_door(pressed: int, left_s: float) -> void:
	_door.show_state(pressed, left_s)


## Host to guest: which end of the seesaw is down.
@rpc("authority", "call_remote", "reliable")
func share_seesaw(is_tipped: bool) -> void:
	if is_tipped == _seesaw.is_tipped:
		return
	_seesaw.tip(is_tipped)
	_audio.play_at(&"seesaw", _seesaw.global_position, 1.4 if is_tipped else 0.6)
	if is_tipped:
		_vfx.play_dust_at(_seesaw.global_transform * Vector3(0.0, 0.1, -1.4), 1.4)


func _place() -> void:
	for group: StringName in PLACES:
		var piece: Node3D = get_node(PLACES[group]) as Node3D
		piece.global_transform = (get_tree().get_first_node_in_group(group) as Node3D).global_transform
		piece.reset_physics_interpolation()
	_altar.light_only(get_tree().get_first_node_in_group(&"high_altar_spots").owner as Node3D)
	var back: Vector3 = (_seesaw.global_position - _altar.global_position).slide(Vector3.UP)
	_seesaw.landing = _altar.global_position + back.normalized() * LANDING_M
