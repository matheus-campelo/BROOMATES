class_name NetworkManagerNode
extends Node
## Rooms for 2 to 4 players: who is in, on which slot, and the world seed.
## The host decides everything; a client only shows what the host sent.
##
## Tree: NetworkManager (Node, autoload)
##       '- JoinTimer (Timer, one shot)
## Entering a room goes state, seed, players, match; leaving goes players, state. The
## local player is in the roster too, so its own peer_connected_game fires as well.
## Whoever drops out of a match keeps the slot, and gets it back with a new peer id.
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

const MAX_PLAYERS: int = RoomSlots.COUNT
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
const ERROR_WRONG_VERSION: StringName = &"wrong_version"
const ERROR_HOST_LEFT: StringName = &"host_left"
const ERROR_CONNECTION_LOST: StringName = &"connection_lost"
const ERROR_NETWORK_LOST: StringName = &"network_lost"

## Steam when it is running, the local network otherwise or when asked for with
## `-- --lan`. Whoever sets it before _ready chooses instead.
var transport: NetworkTransport = null:
	set(value):
		transport = value
		door.transport = value
		transport.invite_accepted.connect(join_room)

var state: StringName = OFFLINE
## Why the last room ended or never opened; empty when the player chose to leave.
var last_error: StringName = ERROR_NONE
## Address of the room this player dropped out of, until entering a room again.
var lost_room: String = ""
var door: RoomDoor = RoomDoor.new()
var world_seed: int = 0
var playing: bool = false

var _slots: RoomSlots = RoomSlots.new()
var _address: String = ""
var _join_timer: Timer = Timer.new()


func _ready() -> void:
	_join_timer.name = &"JoinTimer"
	_join_timer.one_shot = true
	_join_timer.timeout.connect(_end_room.bind(ERROR_UNREACHABLE))
	add_child(_join_timer)
	if transport == null:
		var steam: bool = SteamTransport.is_available() and not EnetTransport.is_requested()
		transport = SteamTransport.new() if steam else EnetTransport.new()
	door.watch(multiplayer as SceneMultiplayer)
	door.refused.connect(_end_room.bind(ERROR_WRONG_VERSION))
	door.unanswered.connect(_end_room.bind(ERROR_UNREACHABLE))
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_end_room.bind(ERROR_UNREACHABLE))
	multiplayer.server_disconnected.connect(_on_server_disconnected)


## Quitting the game closes the window before anyone calls leave_room.
func _exit_tree() -> void:
	_say_goodbye()


func create_room() -> void:
	leave_room()
	_set_state(CONNECTING)
	# More connections than seats: an extra guest is told that the room is full, and
	# who dropped can be back before the old connection is given up.
	var peer: MultiplayerPeer = transport.open_room(MAX_PLAYERS * 2)
	if peer == null:
		_end_room(ERROR_CANNOT_HOST)
		return
	multiplayer.multiplayer_peer = peer
	var host: String = transport.person_of(peer, HOST_ID, transport.credential())
	_apply_room(HOSTING, randi(), RoomSlots.new([HOST_ID], [host]), false)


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
	_address = target
	multiplayer.multiplayer_peer = peer
	_join_timer.start(transport.join_timeout_sec)


func leave_room() -> void:
	_end_room(ERROR_NONE)


## Called by the host once its own arena is up, so nobody gets there before it.
func start_match() -> void:
	_share_room(_slots, true)


## Peer id on a slot, 0 when it is free or its player dropped out.
func peer_at(slot: int) -> int:
	return _slots.peers[slot]


## -1 when that peer is not in the room.
func slot_of(peer_id: int) -> int:
	return _slots.peers.find(peer_id) if peer_id > 0 else -1


## Who a player in the room is, the same every time they come back (CONTRACTS 7).
func person_of(peer_id: int) -> String:
	return _slots.people[slot_of(peer_id)]


func has_person(person: String) -> bool:
	return _slots.people.has(person)


@rpc("authority", "call_remote", "reliable")
func sync_room(new_seed: int, peers: PackedInt32Array, people: PackedStringArray,
		starts: bool) -> void:
	_join_timer.stop()
	var slots: RoomSlots = RoomSlots.new(peers, people)
	transport.meet_guests(multiplayer.multiplayer_peer, slots.guests())
	_apply_room(CONNECTED, new_seed, slots, starts)


@rpc("authority", "call_remote", "reliable")
func refuse_join(reason: StringName) -> void:
	_end_room(reason)


## Host to guests: this room ends now. Sent more than once, since nobody is left to
## send again what gets lost: ordered, because Steam then sends it reliably.
@rpc("authority", "call_remote", "unreliable_ordered")
func close_room() -> void:
	_end_room(ERROR_HOST_LEFT)


func _on_peer_connected(peer_id: int) -> void:
	if state != HOSTING:
		transport.check_guest(multiplayer.multiplayer_peer, peer_id)
		return
	var person: String = door.take_person(peer_id)
	var slot: int = _slots.slot_for(person)
	if slot < 0:
		refuse_join.rpc_id(peer_id, ERROR_ROOM_FULL)
		transport.drop_connection(multiplayer.multiplayer_peer, peer_id)
		return
	var before: int = _slots.peers[slot]
	_share_room(_slots.with(slot, peer_id, person), playing)
	if before != 0:  # back before anyone noticed that the old connection was dead
		transport.drop_connection(multiplayer.multiplayer_peer, before)


func _on_peer_disconnected(peer_id: int) -> void:
	var slot: int = slot_of(peer_id)
	if state == HOSTING and slot >= 0:
		var person: String = _slots.people[slot] if playing else ""
		_share_room(_slots.with(slot, 0, person), playing)


## A host hears this too: ENet closes the whole room when this computer loses its
## network. Before the host let us in there was no room to lose.
func _on_server_disconnected() -> void:
	var lost: StringName = ERROR_NETWORK_LOST if state == HOSTING else ERROR_CONNECTION_LOST
	_end_room(ERROR_UNREACHABLE if state == CONNECTING else lost)


func _share_room(slots: RoomSlots, starts: bool) -> void:
	for guest: int in slots.guests():
		sync_room.rpc_id(guest, world_seed, slots.peers, slots.people, starts)
	_apply_room(HOSTING, world_seed, slots, starts)


func _apply_room(new_state: StringName, new_seed: int, slots: RoomSlots, starts: bool) -> void:
	var entering: bool = state != new_state
	world_seed = new_seed
	lost_room = ""
	_set_state(new_state)
	if entering:
		seed_synced.emit(world_seed)
	_apply_slots(slots)
	if starts and not playing:
		playing = true
		match_started.emit()


func _apply_slots(new_slots: RoomSlots) -> void:
	var old_slots: RoomSlots = _slots
	_slots = new_slots
	for peer_id: int in old_slots.peers_missing_in(new_slots):
		peer_disconnected_game.emit(peer_id)
	for peer_id: int in new_slots.peers_missing_in(old_slots):
		peer_connected_game.emit(peer_id)


func _end_room(reason: StringName) -> void:
	last_error = reason
	_join_timer.stop()
	_say_goodbye()
	if reason == ERROR_CONNECTION_LOST:
		lost_room = _address
	transport.meet_guests(multiplayer.multiplayer_peer, {})
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	door.guard()
	world_seed = 0
	playing = false
	_apply_slots(RoomSlots.new())
	_set_state(OFFLINE)


func _say_goodbye() -> void:
	var is_up: bool = (multiplayer.multiplayer_peer.get_connection_status()
			== MultiplayerPeer.CONNECTION_CONNECTED)
	if state == HOSTING and is_up and not multiplayer.get_peers().is_empty():
		transport.say_goodbye(multiplayer.multiplayer_peer, multiplayer.get_peers(), close_room.rpc)


func _set_state(new_state: StringName) -> void:
	if state == new_state:
		return
	state = new_state
	transport.share_room(state == HOSTING or state == CONNECTED)
	connection_state_changed.emit(state)
