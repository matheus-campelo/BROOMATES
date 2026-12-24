class_name NetworkManagerNode
extends Node
## Rooms for 2 to 4 players: who is in, on which slot, and the world seed.
## The host decides everything; a client only shows what the host sent.
##
## Tree: NetworkManager (Node, autoload)
##       '- JoinTimer (Timer, one shot)
## Entering a room goes state, seed, players, match; leaving goes players, state. The
## local player is in the roster too, so its own peer_connected_game fires as well.
##
## CI checks each script alone, where autoload names do not exist: reach this node
## with get_node(^"/root/NetworkManager"), typed by the class name.

signal peer_connected_game(peer_id: int)
signal peer_disconnected_game(peer_id: int)
signal seed_synced(world_seed: int)
signal connection_state_changed(state: StringName)
## The host is in the arena and everyone else follows. A player who enters the room
## later hears it on entering.
signal match_started

const MAX_PLAYERS: int = 4
const HOST_ID: int = 1

const OFFLINE: StringName = &"offline"
const CONNECTING: StringName = &"connecting"
const HOSTING: StringName = &"hosting"
const CONNECTED: StringName = &"connected"

const ERROR_NONE: StringName = &""
const ERROR_CANNOT_HOST: StringName = &"cannot_host"
const ERROR_BAD_ADDRESS: StringName = &"bad_address"
const ERROR_UNREACHABLE: StringName = &"unreachable"
const ERROR_ROOM_FULL: StringName = &"room_full"
const ERROR_HOST_LEFT: StringName = &"host_left"

## Steam when it is running, the local network otherwise or when asked for with
## `-- --lan`. Whoever sets it before _ready chooses instead.
var transport: NetworkTransport = null:
	set(value):
		transport = value
		transport.invite_accepted.connect(join_room)

var state: StringName = OFFLINE
## Why the last room ended or never opened; empty when the player chose to leave.
var last_error: StringName = ERROR_NONE
var world_seed: int = 0
var playing: bool = false

## Index is the slot (0 is the host), value is the peer id, 0 is a free slot.
var _slots: PackedInt32Array = _empty_slots()
var _join_timer: Timer = Timer.new()


func _ready() -> void:
	_join_timer.name = &"JoinTimer"
	_join_timer.one_shot = true
	_join_timer.timeout.connect(_end_room.bind(ERROR_UNREACHABLE))
	add_child(_join_timer)
	if transport == null:
		transport = (SteamTransport.new() if SteamTransport.is_available() and not lan_requested()
				else EnetTransport.new())
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_end_room.bind(ERROR_UNREACHABLE))
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func create_room() -> void:
	leave_room()
	_set_state(CONNECTING)
	# One connection more than there are seats: the extra guest is told the room
	# is full instead of waiting for a timeout.
	var peer: MultiplayerPeer = transport.open_room(MAX_PLAYERS)
	if peer == null:
		_end_room(ERROR_CANNOT_HOST)
		return
	multiplayer.multiplayer_peer = peer
	var slots: PackedInt32Array = _empty_slots()
	slots[0] = HOST_ID
	_apply_room(HOSTING, randi(), slots, false)


func join_room(address: String) -> void:
	leave_room()
	_set_state(CONNECTING)
	var target: String = address.strip_edges()
	if not transport.is_valid_address(target):
		_end_room(ERROR_BAD_ADDRESS)
		return
	var peer: MultiplayerPeer = transport.connect_to_room(target)
	if peer == null:
		_end_room(ERROR_UNREACHABLE)
		return
	multiplayer.multiplayer_peer = peer
	_join_timer.start(transport.join_timeout_sec)


func leave_room() -> void:
	_end_room(ERROR_NONE)


## Called by the host once its own arena is up, so nobody gets there before it.
func start_match() -> void:
	_share_room(_slots, true)


static func lan_requested() -> bool:
	return OS.get_cmdline_user_args().has("--lan")


## Peer id on a slot, 0 when it is free.
func peer_at(slot: int) -> int:
	return _slots[slot]


## -1 when that peer is not in the room.
func slot_of(peer_id: int) -> int:
	return _slots.find(peer_id) if peer_id > 0 else -1


@rpc("authority", "call_remote", "reliable")
func sync_room(new_seed: int, new_slots: PackedInt32Array, guests: Dictionary[int, String],
		new_playing: bool) -> void:
	_join_timer.stop()
	transport.meet_guests(multiplayer.multiplayer_peer, guests)
	_apply_room(CONNECTED, new_seed, new_slots, new_playing)


@rpc("authority", "call_remote", "reliable")
func refuse_join(reason: StringName) -> void:
	_end_room(reason)


func _on_peer_connected(peer_id: int) -> void:
	if state != HOSTING:
		transport.check_guest(multiplayer.multiplayer_peer, peer_id)
		return
	transport.tune_connection(multiplayer.multiplayer_peer, peer_id)
	var free_slot: int = _slots.find(0)
	if free_slot < 0:
		refuse_join.rpc_id(peer_id, ERROR_ROOM_FULL)
		transport.drop_connection(multiplayer.multiplayer_peer, peer_id)
		return
	_replace_slot(free_slot, peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	var slot: int = slot_of(peer_id)
	if state == HOSTING and slot >= 0:
		_replace_slot(slot, 0)


## Before the host let us in there was no room to lose, only one we never reached.
func _on_server_disconnected() -> void:
	_end_room(ERROR_HOST_LEFT if state == CONNECTED else ERROR_UNREACHABLE)


func _replace_slot(slot: int, peer_id: int) -> void:
	var slots: PackedInt32Array = _slots.duplicate()
	slots[slot] = peer_id
	_share_room(slots, playing)


func _share_room(slots: PackedInt32Array, new_playing: bool) -> void:
	var guests: Dictionary[int, String] = {}
	for guest: int in slots:
		if guest > HOST_ID:
			guests[guest] = transport.guest_address(multiplayer.multiplayer_peer, guest)
	for guest: int in guests:
		sync_room.rpc_id(guest, world_seed, slots, guests, new_playing)
	_apply_room(HOSTING, world_seed, slots, new_playing)


func _apply_room(new_state: StringName, new_seed: int, new_slots: PackedInt32Array,
		new_playing: bool) -> void:
	var entering: bool = state != new_state
	world_seed = new_seed
	_set_state(new_state)
	if entering:
		seed_synced.emit(world_seed)
	_apply_slots(new_slots)
	if new_playing and not playing:
		playing = true
		match_started.emit()


func _apply_slots(new_slots: PackedInt32Array) -> void:
	var old_slots: PackedInt32Array = _slots
	_slots = new_slots
	for peer_id: int in old_slots:
		if peer_id > 0 and not new_slots.has(peer_id):
			peer_disconnected_game.emit(peer_id)
	for peer_id: int in new_slots:
		if peer_id > 0 and not old_slots.has(peer_id):
			peer_connected_game.emit(peer_id)


func _end_room(reason: StringName) -> void:
	last_error = reason
	_join_timer.stop()
	transport.meet_guests(multiplayer.multiplayer_peer, {})
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	world_seed = 0
	playing = false
	_apply_slots(_empty_slots())
	_set_state(OFFLINE)


func _set_state(new_state: StringName) -> void:
	if state == new_state:
		return
	state = new_state
	transport.share_room(state == HOSTING or state == CONNECTED)
	connection_state_changed.emit(state)


static func _empty_slots() -> PackedInt32Array:
	var slots: PackedInt32Array = []
	slots.resize(MAX_PLAYERS)
	return slots
