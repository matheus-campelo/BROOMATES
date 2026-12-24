class_name BroomSync
extends Node
## Keeps the broom of a room in step (CONTRACTS 7.3). Only the host flies it: every
## player, the host's own too, asks for a seat, a swap or a verb and sends what the
## hands do; the host answers with the crew list and with where the broom is.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- GreyboxArena, AudioDirector, VfxDirector, WizardPlayer, WizardCrew, Broom
##       '- BroomSync (Node, after all of them)
##            '- BaitLauncher (Node)

enum Hit { WOBBLE, BLOCKED, HARD_LANDING }
## What the broom's BodySnapshot.flags say above the two bits of the landing state.
enum Flag { TURBO = 4, OVERHEATED = 8, SHIELD = 16 }

const LANDING_BITS: int = 3

## Peer id by seat, 0 for a free one; empty until the host tells it.
var _seats: PackedInt32Array = []
var _wanted: PackedInt32Array = []
var _launcher: BaitLauncher = null
## Host only.
var _swaps: SeatSwaps = null
var _referee: BroomReferee = null
var _teleports: int = 0
## Guests only.
var _mirror: BodyMirror = null
var _shown_teleports: int = 0
var _gauges: PackedByteArray = [255, 255]

@onready var _net: NetworkManagerNode = get_node(^"/root/NetworkManager")
@onready var _arena: GreyboxArena = $"../GreyboxArena"
@onready var _audio: AudioDirector = $"../AudioDirector"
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
	_arena.prompts = CrewPrompts.new(self)
	if not multiplayer.is_server():
		_mirror = BodyMirror.new(_broom)
		_broom.set_physics_process(false)
		_broom.get_shield().set_physics_process(false)
		return
	_swaps = SeatSwaps.new(_broom)
	_swaps.changed.connect(_share_crew)
	_referee = BroomReferee.new(_broom, _swaps, _launcher)
	_crew.guest_entered.connect(_tell_crew)
	_arena.body_returned.connect(_on_body_returned)
	_broom.impact_wobble.connect(_tell_hit.bind(Hit.WOBBLE))
	_broom.get_shield().blocked.connect(_tell_hit.bind(Hit.BLOCKED))
	_broom.hard_landing.connect(_tell_hit.bind(Hit.HARD_LANDING))


## The slot of whoever wants the seat of this computer's player, or -1.
func get_asker_slot() -> int:
	var asker: int = _wanted.find(_seat.get_seat_index()) if _seat.is_seated() else -1
	return _net.slot_of(_seats[asker]) if asker >= 0 else -1


## The slot of whoever this computer's player is waiting for, or -1.
func get_asked_slot() -> int:
	var mine: int = _seat.get_seat_index()
	var asked: int = _wanted[mine] if mine >= 0 and mine < _wanted.size() else -1
	return _net.slot_of(_seats[asked]) if asked >= 0 else -1


func is_bait_out() -> bool:
	return _launcher.is_out()


func _physics_process(delta: float) -> void:
	if _net.state == NetworkManagerNode.OFFLINE:
		return
	var is_send_tick: bool = Engine.get_physics_frames() % WizardCrew.TICKS_PER_SEND == 0
	if multiplayer.is_server():
		_swaps.tick(delta)
		_referee.fit_group(range(NetworkManagerNode.MAX_PLAYERS).filter(
				func(slot: int) -> bool: return _net.peer_at(slot) != 0).size())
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
	var wizard: CharacterBody3D = _crew.wizard_of(peer_id) if multiplayer.is_server() else null
	if wizard == null or bool(wizard.call(&"is_tumbled")):
		return
	var denial: StringName = _referee.answer(wizard, act, aim)
	if denial != &"":
		refuse.rpc_id(peer_id, denial)


## Guest to host: what my hands do with the controls. Which of them count, the seat
## decides.
@rpc("any_peer", "call_remote", "unreliable")
func request_fly(tick: int, axes: Vector2, turbo: bool, brake: bool) -> void:
	var remote: RemoteWizard = _crew.wizard_of(multiplayer.get_remote_sender_id()) as RemoteWizard
	if remote != null:
		remote.fly(tick, axes, turbo, brake)


## Host to whoever asked: no, and why.
@rpc("authority", "call_local", "reliable")
func refuse(reason: StringName) -> void:
	_seat.notify_board_denied(reason)


## Host to guest: who sits where, and which seat each of them asked for.
@rpc("authority", "call_remote", "reliable")
func share_crew(seats: PackedInt32Array, wanted: PackedInt32Array) -> void:
	_seats = seats
	_wanted = wanted
	_match_crew()


## Host to guest: where the broom and the bait are, and how full the gauges are.
@rpc("authority", "call_remote", "unreliable")
func share_broom(broom: PackedByteArray, gauges: PackedByteArray, bait: PackedByteArray) -> void:
	var now: float = WizardCrew.real_clock()
	if not _mirror.receive(BodySnapshot.from_bytes(broom), now):
		return
	_gauges = gauges
	_launcher.receive(bait, now)


## Host to guest: the broom hit something.
@rpc("authority", "call_remote", "reliable")
func show_hit(speed: float, hit: Hit) -> void:
	match hit:
		Hit.WOBBLE:
			_broom.impact_wobble.emit(speed)
		Hit.BLOCKED:
			_broom.get_shield().blocked.emit(speed)
		Hit.HARD_LANDING:
			_broom.hard_landing.emit(speed)


func _send_broom() -> void:
	var flags: int = (_broom.get_landing_state()
			| Flag.TURBO * int(_broom.is_turbo_active())
			| Flag.OVERHEATED * int(_broom.is_turbo_overheated())
			| Flag.SHIELD * int(_broom.get_shield().is_up()))
	var broom: BodySnapshot = BodyMirror.snapshot_of(
			_broom, _crew.get_clock(), flags, _teleports)
	var gauges: PackedByteArray = [roundi(_broom.get_turbo_charge() * 255.0),
			roundi(_broom.get_shield().get_charge() * 255.0)]
	var bait: PackedByteArray = _launcher.to_bytes(_crew.get_clock())
	for guest: int in _crew.get_guests():
		share_broom.rpc_id(guest, broom.to_bytes(), gauges, bait)


func _share_crew() -> void:
	_seats.clear()
	for seat: int in _broom.get_seat_count():
		_seats.append(_crew.peer_of(_broom.get_crew().occupant_of(seat)))
	_wanted = _swaps.wanted()
	for guest: int in _crew.get_guests():
		_tell_crew(guest)


func _tell_crew(guest: int) -> void:
	share_crew.rpc_id(guest, _seats, _wanted)


func _tell_hit(speed: float, hit: Hit) -> void:
	for guest: int in _crew.get_guests():
		show_hit.rpc_id(guest, speed, hit)


func _on_body_returned(body: Node3D, _at: Vector3) -> void:
	if body == _broom:
		_teleports = (_teleports + 1) % 256


## Seats whoever the host says. A wizard that this computer has not heard of yet
## is missing until it shows up, and seats change only once the broom has landed.
func _match_crew() -> void:
	if _seats.is_empty() or (_seats.size() != _broom.get_seat_count()
			and not _broom.set_group_size(_seats.size())):
		return
	var crew: Array[Node] = []
	var is_new: bool = false
	for seat: int in _seats.size():
		crew.append(_crew.wizard_of(_seats[seat]))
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
	if shown.teleports != _shown_teleports:
		_shown_teleports = shown.teleports
		_arena.body_returned.emit(_broom, shown.position)
	_launcher.advance(now, delta)
