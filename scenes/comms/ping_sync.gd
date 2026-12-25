class_name PingSync
extends Node
## Host-authoritative synchronization for accessible radial pings and salute (M2.13).
##
## Tree: OnlineWorld (online_world.tscn)
##       |- RescueSync, PingSync (Node, sibling after RescueSync)
##       |- PingWheelLayer (FittedLayer) > PingWheel
##       '- SubtitleLayer (FittedLayer) > SubtitleHud

const WORLD_PING_SCENE: PackedScene = preload("res://scenes/comms/world_ping.tscn")
const RATE_LIMIT_S: float = 1.0
const RAY_DISTANCE_M: float = 40.0
const RAY_MASK: int = 1 | 8 | 32 | 128  # world_static, grabbable, enemy, interactable
const SALUTE_PITCH: float = 1.45

var _last_ping_at: PackedFloat64Array = PackedFloat64Array()
var _active_pings: Array[WorldPing] = []

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _rescue: RescueSync = $"../RescueSync"
@onready var _wheel: PingWheel = $"../PingWheelLayer/PingWheel"
@onready var _subtitles: SubtitleHud = $"../SubtitleLayer/SubtitleHud"
@onready var _voice_panel: Control = get_node_or_null(^"../ArenaVoice/Screen/Panel") as Control


func _ready() -> void:
	_last_ping_at.resize(NetworkManagerNode.MAX_PLAYERS)
	_last_ping_at.fill(-RATE_LIMIT_S)
	_wheel.ping_chosen.connect(_on_ping_chosen)


func _process(_delta: float) -> void:
	var gliding: bool = false
	var mine: int = _crew.slot_of(_wizard)
	if mine >= 0 and _rescue != null:
		gliding = _rescue.fall_of(mine) == RescueSync.Fall.GLIDING
	var panel_open: bool = _voice_panel != null and _voice_panel.visible
	_wheel.set_blocked(gliding or panel_open)


func get_active_ping_count() -> int:
	_prune_pings()
	return _active_pings.size()


func _on_ping_chosen(kind: int) -> void:
	var world_pos: Vector3 = (_wizard.global_position
			if kind == WorldPing.Kind.SALUTE else _target_world_pos())
	if _net.state == NetworkManagerNode.OFFLINE:
		share_ping(0, kind, world_pos)
		return
	request_ping.rpc_id(NetworkManagerNode.HOST_ID, kind, world_pos)


func _target_world_pos() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var from: Vector3 = cam.global_position
		var to: Vector3 = from - cam.global_transform.basis.z * RAY_DISTANCE_M
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				from, to, RAY_MASK)
		var hit: Dictionary = _wizard.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			return hit["position"] as Vector3
	return _wizard.global_position - _wizard.global_transform.basis.z * 1.2


## Any player to host: request a ping at world_pos.
@rpc("any_peer", "call_local", "reliable")
func request_ping(kind: int, world_pos: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var slot: int = _crew.slot_of(_crew.wizard_of(sender))
	var now: float = RoomClock.real()
	if not _can_accept_ping(slot, kind, world_pos, now):
		return
	_last_ping_at[slot] = now
	share_ping(slot, kind, world_pos)
	for guest: int in _crew.get_guests():
		share_ping.rpc_id(guest, slot, kind, world_pos)


func _can_accept_ping(slot: int, kind: int, world_pos: Vector3, now: float) -> bool:
	if kind < 0 or kind >= WorldPing.KIND_COUNT or not world_pos.is_finite():
		return false
	if slot < 0 or slot >= _last_ping_at.size():
		return false
	return now - _last_ping_at[slot] >= RATE_LIMIT_S


## Host to guests (called directly on host): spawn WorldPing, play SFX and caption.
@rpc("authority", "call_remote", "reliable")
func share_ping(slot: int, kind: int, world_pos: Vector3) -> void:
	if kind < 0 or kind >= WorldPing.KIND_COUNT or not world_pos.is_finite():
		return
	var ping: WorldPing = WORLD_PING_SCENE.instantiate() as WorldPing
	get_parent().add_child(ping)
	ping.setup(slot, kind, world_pos)
	_active_pings.append(ping)
	_prune_pings()
	var is_salute: bool = kind == WorldPing.Kind.SALUTE
	var sfx_id: StringName = &"arcane_horn" if is_salute else &"ping_call"
	if _subtitles != null:
		_subtitles.suppress_next_sfx(sfx_id)
	if is_salute:
		WorldPing.play_salute_hat(_crew.wizard_at(slot))
		_audio.play_at(sfx_id, world_pos, 0.85, SALUTE_PITCH)
	else:
		_audio.play_at(sfx_id, world_pos, 0.9)
	if _subtitles != null:
		_subtitles.add_ping_caption(slot, kind)


func _prune_pings() -> void:
	var alive: Array[WorldPing] = []
	for ping: WorldPing in _active_pings:
		if ping != null and is_instance_valid(ping):
			alive.append(ping)
	_active_pings = alive
