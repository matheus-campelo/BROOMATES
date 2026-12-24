class_name WizardCrew
extends Node
## Keeps the wizards of a room in step (CONTRACTS 7). Each computer moves its own
## wizard at once and tells the host where it went; the host judges that and tells
## the others. Only the resulting place travels: nothing here reads input, so one
## key press stays one jump.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, AudioDirector, VfxDirector
##       |- WizardPlayer (this computer's)
##       '- WizardCrew (Node)
##            '- one RemoteWizard for each other player

## On the host: this player's arena is up.
signal guest_entered(peer_id: int)
## Another player's wizard is standing in this computer's arena.
signal wizard_arrived(peer_id: int, wizard: RemoteWizard)

const MENU_PATH: String = "res://scenes/main/main_menu.tscn"
const REMOTE_SCENE: PackedScene = preload("res://scenes/player/remote_wizard.tscn")
const TICKS_PER_SEND: int = 2
## Two ticks: how far the clock lags inside a frame that runs three of them.
const CLOCK_LAG_SEC: float = 2.0 / 60.0
const CLOCK_SLEW: float = 0.1
const CLOCK_SNAP_SEC: float = 0.25

## Seconds, one even step per physics tick: a slow frame runs several ticks in a
## row, and stamps from the real clock would bunch up with them. Never ahead of
## the real clock, because SnapshotBuffer trusts the most advanced stamp it saw.
var _clock: float = 0.0
## How many times the host has put this computer's wizard somewhere.
var _teleports: int = 0
var _remotes: Dictionary[int, RemoteWizard] = {}
## Host only: the guests whose arena is up, the only ones it sends anything to.
var _referees: Dictionary[int, MovementReferee] = {}
## Host only: the newest move of each player that the guests have not been told.
var _fresh: Dictionary[int, PackedByteArray] = {}

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _audio: AudioDirector = $"../AudioDirector"
@onready var _vfx: VfxDirector = $"../VfxDirector"


func _ready() -> void:
	process_physics_priority = 1  # after this computer's wizard has moved
	_net.connection_state_changed.connect(_on_state_changed)
	_net.peer_disconnected_game.connect(_on_peer_left)
	_on_state_changed(_net.state)
	var slot: int = _net.slot_of(multiplayer.get_unique_id())
	if slot < 0:
		return  # the room ended while the arena was loading
	_wizard.global_position = _arena.get_spawn_point(slot)
	_wizard.set_color_variant(slot)
	# Standing on somebody's hat must not carry this wizard along.
	_wizard.platform_floor_layers &= ~RemoteWizard.PLAYER_LAYER_BIT
	if multiplayer.is_server():
		_arena.body_returned.connect(_on_body_returned)
		_net.start_match()
	else:
		request_enter.rpc_id(NetworkManagerNode.HOST_ID)


func _physics_process(delta: float) -> void:
	_tick_clock(delta)
	for remote: RemoteWizard in _remotes.values():
		remote.advance(_clock, delta)
		remote.give_way_to(_wizard)
	if Engine.get_physics_frames() % TICKS_PER_SEND == 0:
		_send_moves()


func get_clock() -> float: return _clock
## Host only: the players it can send things to.
func get_guests() -> Array[int]: return _referees.keys()


## Null while this computer has not heard of that player's wizard.
func wizard_of(peer_id: int) -> CharacterBody3D:
	if peer_id == multiplayer.get_unique_id():
		return _wizard
	return _remotes.get(peer_id) as CharacterBody3D


## 0 for a wizard whose player left.
func peer_of(wizard: Node) -> int:
	if wizard == _wizard:
		return multiplayer.get_unique_id()
	var peer_id: Variant = _remotes.find_key(wizard)
	return peer_id if peer_id != null else 0


func _tick_clock(delta: float) -> void:
	var real: float = real_clock()
	_clock += delta
	if real - _clock > CLOCK_SNAP_SEC:
		_clock = real
	elif real - _clock > CLOCK_LAG_SEC:  # a stall dropped ticks
		_clock += delta * CLOCK_SLEW
	_clock = minf(_clock, real)


static func real_clock() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _send_moves() -> void:
	var mine: BodySnapshot = RemoteWizard.snapshot_of(_wizard)
	mine.time = _clock
	mine.teleports = _teleports
	if not multiplayer.is_server():
		request_move.rpc_id(NetworkManagerNode.HOST_ID, mine.to_bytes())
		return
	_fresh[NetworkManagerNode.HOST_ID] = mine.to_bytes()
	for guest: int in _referees:
		var moves: Dictionary[int, PackedByteArray] = _fresh.duplicate()
		moves.erase(guest)
		share_moves.rpc_id(guest, moves)
	_fresh.clear()


## Guest to host: my arena is up, start telling me.
@rpc("any_peer", "call_remote", "reliable")
func request_enter() -> void:
	var guest: int = multiplayer.get_remote_sender_id()
	var slot: int = _net.slot_of(guest)
	if not multiplayer.is_server() or slot < 0 or _referees.has(guest):
		return
	var referee: MovementReferee = MovementReferee.new(_arena.get_spawn_point(slot), real_clock())
	_referees[guest] = referee
	_add_remote(guest, referee.accepted)
	_remotes[guest].tumble_ordered.connect(
			func(impulse: Vector3, duration: float) -> void:
				tumble_wizard.rpc_id(guest, impulse, duration))
	_remotes[guest].cosmetic_ordered.connect(
			func(cosmetic: StringName, velocity: Vector3) -> void:
				knock_cosmetic.rpc_id(guest, cosmetic, velocity))
	guest_entered.emit(guest)


## Guest to host: my wizard went here. It can only ever speak for the sender's own
## wizard, and only the host has referees, so sent to anyone else it does nothing.
@rpc("any_peer", "call_remote", "unreliable")
func request_move(move: PackedByteArray) -> void:
	var guest: int = multiplayer.get_remote_sender_id()
	var referee: MovementReferee = _referees.get(guest)
	var claim: BodySnapshot = BodySnapshot.from_bytes(move)
	if referee == null or claim == null or referee.is_stale(claim):
		return
	var remote: RemoteWizard = _remotes[guest]
	var now: float = real_clock()
	if remote.is_seated():
		referee.carry(claim, remote.global_position, now)
		remote.receive(claim, now)
		_fresh[guest] = move
	elif claim.has_flag(RemoteWizard.Flag.SEATED):
		return  # not told yet that it left the broom
	elif referee.accepts(claim, now, remote.get_world_3d().direct_space_state):
		remote.receive(claim, now)
		_fresh[guest] = move
	else:
		_arena.place_wizard(remote, referee.accepted.position)


## Host to guest: where the others went, by peer id.
@rpc("authority", "call_remote", "unreliable")
func share_moves(moves: Dictionary[int, PackedByteArray]) -> void:
	for peer_id: int in moves:
		var move: BodySnapshot = BodySnapshot.from_bytes(moves[peer_id])
		if move == null or _net.slot_of(peer_id) < 0:
			continue
		if not _remotes.has(peer_id):
			_add_remote(peer_id, move)
		_remotes[peer_id].receive(move, real_clock())


## Host to guest: your wizard is here now, whatever it was doing.
@rpc("authority", "call_remote", "reliable")
func place_wizard(teleports: int, position: Vector3) -> void:
	_teleports = teleports
	_arena.place_wizard(_wizard, position)


## Host to guest: the broom threw your wizard off.
@rpc("authority", "call_remote", "reliable")
func tumble_wizard(impulse: Vector3, duration: float) -> void:
	_wizard.trigger_tumble(impulse, duration, true)


## Host to guest: the flight took your hat or beard.
@rpc("authority", "call_remote", "reliable")
func knock_cosmetic(slot: StringName, velocity: Vector3) -> void:
	_wizard.detach_cosmetic(slot, velocity)


func _add_remote(peer_id: int, first: BodySnapshot) -> void:
	var remote: RemoteWizard = REMOTE_SCENE.instantiate() as RemoteWizard
	add_child(remote)
	remote.put(first)
	remote.wear_slot(_net.slot_of(peer_id))
	remote.placed.connect(func(at: Vector3) -> void: _arena.body_returned.emit(remote, at))
	_audio.bind_wizard(remote)
	_audio.bind_seat(SeatController.of(remote), remote)
	_audio.bind_hands(CarryHands.of(remote), remote)
	_vfx.bind_wizard(remote)
	_vfx.bind_hands(CarryHands.of(remote))
	_remotes[peer_id] = remote
	wizard_arrived.emit(peer_id, remote)


## On the host, which has just put a wizard somewhere: its computer has to follow,
## and what it sent before hearing about it no longer counts.
func _on_body_returned(body: Node3D, at: Vector3) -> void:
	if body == _wizard:
		_teleports = (_teleports + 1) % 256
	elif body is RemoteWizard:
		var guest: int = _remotes.find_key(body)
		var referee: MovementReferee = _referees[guest]
		referee.put(at)
		_remotes[guest].put(referee.accepted)
		place_wizard.rpc_id(guest, referee.accepted.teleports, at)


func _on_peer_left(peer_id: int) -> void:
	_referees.erase(peer_id)
	if not _remotes.has(peer_id):
		return
	var remote: RemoteWizard = _remotes[peer_id]
	_remotes.erase(peer_id)
	CarryHands.of(remote).force_drop()
	_vfx.play_dust_at(remote.global_position, 1.4)
	remote.queue_free()


func _on_state_changed(state: StringName) -> void:
	if state == NetworkManagerNode.OFFLINE:
		_referees.clear()
		set_physics_process(false)
		get_tree().change_scene_to_file.call_deferred(MENU_PATH)
