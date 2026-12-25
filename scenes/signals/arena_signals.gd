class_name ArenaSignals
extends Node
## What players tell each other without a microphone (CONTRACTS 7.8): one picks a signal
## in the wheel, the host lets it through, and every screen shows who said what and where.
##
## Tree: ArenaSignals (arena_signals.tscn, in online_world.tscn before RescueSync)
##       |- Marks (FittedLayer, under the texts of PlayerHud) > Bubbles (SignalMarks)
##       '- Screen (FittedLayer) > Wheel (SignalWheel)

const WAIT_SEC: float = 0.6
## How far a player can point at something.
const SIGHT_M: float = 300.0
## Where "there" is when it is a piece of sky.
const SKY_M: float = 60.0
## Everything that can be seen and hit, but the wizards.
const SIGHT_MASK: int = 0b1111101
## How much further than on its own screen a guest's place may be on the host's.
const LATE_M: float = 20.0

## Clockwise from the top, the same on every computer: only the number travels.
@export var choices: Array[SignalData] = []

## Where the player looked when the wheel opened.
var _aimed_at: Vector3 = Vector3.ZERO
## Host only, by slot.
var _again_at: PackedFloat32Array = []

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _vfx: VfxDirector = $"../VfxDirector"
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _wizard: WizardPlayer = $"../WizardPlayer"
@onready var _broom: Broom = $"../Broom"
@onready var _marks: SignalMarks = $Marks/Bubbles
@onready var _wheel: SignalWheel = $Screen/Wheel


func _ready() -> void:
	_again_at.resize(NetworkManagerNode.MAX_PLAYERS)
	_wheel.setup(_wizard, choices)
	_wheel.opened.connect(func() -> void: _aimed_at = _place_ahead())
	_wheel.chosen.connect(func(index: int) -> void:
		request_signal.rpc_id(NetworkManagerNode.HOST_ID, index, _aimed_at))


## Any player to the host: my wizard signals this. The place only counts for a signal
## that marks one.
@rpc("any_peer", "call_local", "reliable")
func request_signal(index: int, place: Vector3) -> void:
	var wizard: CharacterBody3D = _crew.wizard_of(multiplayer.get_remote_sender_id())
	var slot: int = _crew.slot_of(wizard)
	var now: float = RoomClock.real()
	if (not multiplayer.is_server() or slot < 0 or index < 0 or index >= choices.size()
			or now < _again_at[slot] or not place.is_finite()):
		return
	if (choices[index].marks_place
			and wizard.global_position.distance_to(place) > SIGHT_M + LATE_M):
		return
	_again_at[slot] = now + WAIT_SEC
	share_signal(slot, index, place)
	for guest: int in _crew.get_guests():
		share_signal.rpc_id(guest, slot, index, place)


## Host to guest: this player signals that.
@rpc("authority", "call_remote", "reliable")
func share_signal(slot: int, index: int, place: Vector3) -> void:
	var wizard: CharacterBody3D = _crew.wizard_at(slot)
	if wizard == null:
		return
	var said: SignalData = choices[index]
	show_signal(wizard, said, place if said.marks_place else Vector3.INF)
	if said.greets:
		WizardGreeting.perform(wizard)
		_audio.play_at(&"pocket_horn", wizard.global_position)
		return
	# On the screen and not in the world: whoever is far away has to notice it too.
	_audio.play_ui(&"ping_call", 1.0, said.pitch)
	if said.marks_place:
		_vfx.play_ring_glow_at(place, 1.2)


## Without a place it goes along over the head of its wizard.
func show_signal(wizard: CharacterBody3D, said: SignalData, place: Vector3 = Vector3.INF) -> void:
	_marks.show_signal(wizard, said, place)


func _place_ahead() -> Vector3:
	var eye: Transform3D = get_viewport().get_camera_3d().global_transform
	var ahead: Vector3 = -eye.basis.z
	var unseen: Array[RID] = []
	if _wizard.is_seated():
		unseen = [_broom.get_rid()]
	var hit: Dictionary = _wizard.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(
					eye.origin, eye.origin + ahead * SIGHT_M, SIGHT_MASK, unseen))
	return hit["position"] if not hit.is_empty() else eye.origin + ahead * SKY_M
