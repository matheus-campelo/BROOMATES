class_name BroomSync
extends Node
## Keeps the broom in step (CONTRACTS 7.3). Host simulates; clients mirror.
## Tree: OnlineWorld > BroomSync > BaitLauncher

enum Hit { WOBBLE, BLOCKED, HARD_LANDING, CARGO_LOST, CARGO_HELD }
## What the broom's BodySnapshot.flags say above the two bits of the landing state.
enum Flag { TURBO = 4, OVERHEATED = 8, SHIELD = 16, CRANE = 32 }

const LANDING_BITS: int = 3

## Whose wizard is in each seat (-1 free).
var _seats: PackedInt32Array = []
var _wanted: PackedInt32Array = []
var _launcher: BaitLauncher = null
var _prompts: CrewPrompts = CrewPrompts.new()
## Host only: swaps, referee, teleports. Guests only: mirror.
var _swaps: SeatSwaps = null
var _referee: BroomReferee = null
var _teleports: int = 0
var _reason: BodySnapshot.Move = BodySnapshot.Move.LAID_OUT
## Guests only.
var _mirror: BodyMirror = null
var _shown_teleports: int = 0
## Turbo, shield, horn blows and pulls.
var _gauges: PackedByteArray = [255, 255, 0]
var _flight: BroomData.Flight = BroomData.Flight.CLASSIC

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _broom: Broom = $"../Broom"
@onready var _seat: SeatController = $"../WizardPlayer/SeatController"
@onready var _input: PlayerInput = $"../WizardPlayer/PlayerInput"
@onready var _camera: Camera3D = $"../WizardPlayer/CameraRig/SpringArm3D/Camera3D"


func _ready() -> void:
	process_physics_priority = 2  # after the room's clock
	_launcher = BaitLauncher.new(_audio, _vfx)
	add_child(_launcher)
	_seat.host_decides = true
	_seat.preferred_seat_index = -1
	_seat.asked.connect(_on_asked)
	_broom.get_winch().get_sight().watch(_seat, _camera)
	_arena.prompts = _prompts
	if not multiplayer.is_server():
		_mirror = BodyMirror.new(_broom)
		_broom.set_physics_process(false)
		for part: Node in [_broom.get_shield(), _broom.get_winch(), _broom.get_crane()]:
			part.set_physics_process(false)
		return
	_swaps = SeatSwaps.new(_broom)
	_swaps.changed.connect(_share_crew)
	_referee = BroomReferee.new(_broom, _swaps, _launcher)
	_crew.guest_entered.connect(_tell_crew)
	(get_node(^"/root/GameManager") as GameManagerNode).night_started.connect(_put_absent_off.unbind(2))
	_arena.body_placed.connect(_on_body_placed)
	_broom.impact_wobble.connect(_tell_hit.bind(Hit.WOBBLE))
	_broom.get_shield().blocked.connect(_tell_hit.bind(Hit.BLOCKED))
	_broom.hard_landing.connect(_tell_hit.bind(Hit.HARD_LANDING))
	_broom.get_cargo().cargo_slid.connect(func(held: bool) -> void:
		_tell_hit(0.0, Hit.CARGO_HELD if held else Hit.CARGO_LOST))


## A new night: drop absent remote riders (never local training P2).
func _put_absent_off() -> void:
	if _net.local_training:
		return
	for wizard: Node in _broom.get_crew().occupants():
		if _crew.peer_of(wizard) == 0:
			_broom.release_seat(wizard)


func _tell_prompts() -> void:
	var asker: int = _wanted.find(_seat.get_seat_index()) if _seat.is_seated() else -1
	_prompts.asker_slot = _seats[asker] if asker >= 0 else -1
	var mine: int = _seat.get_seat_index()
	var asked: int = _wanted[mine] if mine >= 0 and mine < _wanted.size() else -1
	_prompts.asked_slot = _seats[asked] if asked >= 0 else -1
	_prompts.bait_out = _launcher.is_out()


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	_tell_prompts()
	var is_send_tick: bool = Engine.get_physics_frames() % WizardCrew.TICKS_PER_SEND == 0
	if multiplayer.is_server():
		_swaps.tick(delta)
		_referee.fit_group(range(NetworkManagerNode.MAX_PLAYERS).filter(func(slot: int) -> bool:
			return _net.peer_at(slot) != 0 or _crew.wizard_at(slot) != null).size())
		if is_send_tick:
			_send_broom()
		return
	_match_crew()
	_show_broom(delta)
	if is_send_tick and _seat.is_seated():
		request_fly.rpc_id(NetworkManagerNode.HOST_ID, Engine.get_physics_frames(),
				Vector2(_input.seat_yaw_axis, _input.seat_alt_axis),
				_input.seat_turbo_held, _input.seat_brake_held)


func _on_asked(act: SeatController.Act) -> void:
	request_act.rpc_id(NetworkManagerNode.HOST_ID, act, -_camera.global_basis.z)


## Any player to the host: my wizard wants this. aim is where its camera looks.
@rpc("any_peer", "call_local", "reliable")
func request_act(act: SeatController.Act, aim: Vector3) -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	act_for(_crew.wizard_of(peer_id) if multiplayer.is_server() else null, act, aim)


## Host handler for broom acts (also called directly by local training P2).
func act_for(wizard: CharacterBody3D, act: SeatController.Act, aim: Vector3) -> void:
	if not multiplayer.is_server() or wizard == null or bool(wizard.call(&"is_tumbled")):
		return
	if act == SeatController.Act.SWAP and _net.local_training and _crew.wizard_at(1) != null:
		var seat: int = _broom.get_crew().seat_of(wizard)
		if seat >= 0 and _broom.get_seat_count() >= 2 and not SeatController.of(wizard).is_sliding():
			_broom.swap_seats(seat, (seat + 1) % _broom.get_seat_count())
			return
	var denial: StringName = _referee.answer(wizard, act, aim)
	if denial != &"":
		var peer: int = _crew.peer_of(wizard)
		if peer > 0:
			refuse.rpc_id(peer, denial)
		else:
			refuse(denial)


## Guest to host: seat controls.
@rpc("any_peer", "call_remote", "unreliable")
func request_fly(tick: int, axes: Vector2, turbo: bool, brake: bool) -> void:
	var remote: RemoteWizard = _crew.wizard_of(multiplayer.get_remote_sender_id()) as RemoteWizard
	if remote != null:
		remote.fly(tick, axes, turbo, brake)


## Host to whoever asked: no, and why.
@rpc("authority", "call_local", "reliable")
func refuse(reason: StringName) -> void:
	_seat.notify_board_denied(reason)


## Host to guest: seat list, swap requests and flight mode.
@rpc("authority", "call_remote", "reliable")
func share_crew(seats: PackedInt32Array, wanted: PackedInt32Array, flight: BroomData.Flight) -> void:
	_seats = seats
	_wanted = wanted
	_flight = flight
	_match_crew()


## Host to guest: broom, bait, hook and gauges.
@rpc("authority", "call_remote", "unreliable")
func share_broom(broom: PackedByteArray, gauges: PackedByteArray, bait: PackedByteArray,
		hook: PackedByteArray) -> void:
	var now: float = RoomClock.real()
	if not _mirror.receive(BodySnapshot.from_bytes(broom), now):
		return
	_gauges = gauges
	_launcher.receive(bait, now)
	_broom.get_winch().receive(hook, now)


## Host to guest: broom hit event.
@rpc("authority", "call_remote", "reliable")
func show_hit(speed: float, hit: Hit) -> void:
	match hit:
		Hit.WOBBLE:
			_broom.impact_wobble.emit(speed)
		Hit.BLOCKED:
			_broom.get_shield().blocked.emit(speed)
		Hit.HARD_LANDING:
			_broom.hard_landing.emit(speed)
		Hit.CARGO_LOST, Hit.CARGO_HELD:
			_broom.get_cargo().cargo_slid.emit(hit == Hit.CARGO_HELD)


func _send_broom() -> void:
	var flags: int = (_broom.get_landing_state()
			| Flag.TURBO * int(_broom.is_turbo_active()) | Flag.OVERHEATED * int(_broom.is_turbo_overheated())
			| Flag.SHIELD * int(_broom.get_shield().is_up()) | Flag.CRANE * int(_broom.get_crane().is_on()))
	var broom: BodySnapshot = BodyMirror.snapshot_of(_broom, _crew.get_clock(), flags, _teleports, _reason)
	var gauges: PackedByteArray = [roundi(_broom.get_turbo_charge() * 255.0), roundi(_broom.get_shield().get_charge() * 255.0), _broom.get_horn().get_blows()]
	gauges.append_array(_broom.get_crew().get_pulls().to_bytes())
	var bait: PackedByteArray = _launcher.to_bytes(_crew.get_clock())
	var hook: PackedByteArray = _broom.get_winch().to_bytes(_crew.get_clock())
	for guest: int in _crew.get_guests():
		share_broom.rpc_id(guest, broom.to_bytes(), gauges, bait, hook)


func _share_crew() -> void:
	_seats.clear()
	for seat: int in _broom.get_seat_count():
		_seats.append(_crew.slot_of(_broom.get_crew().occupant_of(seat)))
	_wanted = _swaps.wanted()
	for guest: int in _crew.get_guests():
		_tell_crew(guest)


func _tell_crew(guest: int) -> void:
	share_crew.rpc_id(guest, _seats, _wanted, _broom.flight)


func _tell_hit(speed: float, hit: Hit) -> void:
	for guest: int in _crew.get_guests():
		show_hit.rpc_id(guest, speed, hit)


func _on_body_placed(body: Node3D, _at: Vector3, reason: BodySnapshot.Move) -> void:
	if body == _broom:
		_teleports = (_teleports + 1) % 256
		_reason = reason


## Seats whoever the host says once anchored.
func _match_crew() -> void:
	var is_other: bool = _seats.size() != _broom.get_seat_count() or _flight != _broom.flight
	if _seats.is_empty() or (is_other and not _broom.set_group_size(_seats.size(), _flight)):
		return
	var crew: Array[Node] = []
	var is_new: bool = false
	for seat: int in _seats.size():
		crew.append(_crew.rider_at(_seats[seat]))
		is_new = is_new or crew[seat] != _broom.get_crew().occupant_of(seat)
	if is_new:
		_broom.set_crew(crew)


func _show_broom(delta: float) -> void:
	var now: float = _crew.get_clock()
	var shown: BodySnapshot = _mirror.advance(now, delta)
	if shown == null:
		return
	_broom.show_state(shown.flags & LANDING_BITS as Broom.LandingState, _gauges[0] / 255.0,
			shown.has_flag(Flag.TURBO), shown.has_flag(Flag.OVERHEATED))
	_broom.get_shield().show_state(shown.has_flag(Flag.SHIELD), _gauges[1] / 255.0)
	_broom.get_crane().show_state(shown.has_flag(Flag.CRANE))
	_broom.get_horn().show_blows(_gauges[2])
	_broom.get_crew().get_pulls().receive(_gauges.slice(3))
	_broom.get_winch().advance(now, delta)
	if shown.teleports != _shown_teleports:
		_shown_teleports = shown.teleports
		_arena.body_placed.emit(_broom, shown.position, shown.reason)
	_launcher.advance(now, delta)
