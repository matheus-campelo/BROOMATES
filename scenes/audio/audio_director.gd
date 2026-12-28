class_name AudioDirector
extends Node
## Listens to one arena and asks AudioManager for the sound of what happens there. It
## plays nothing itself.
##
## Tree: arena (arena_base.tscn)
##       |- GreyboxArena, WizardPlayer, WizardPlayerP2 (training only), Broom
##       '- AudioDirector (Node)
## GreyboxArena calls bind_world once; WizardCrew binds each wizard that arrives.

const THROW_MIN_SPEED: float = 3.0
## Without the turbo the music only hints at how fast the broom goes.
const DRIFT_EXCITEMENT: float = 0.4
## How hard a hat has to bounce (m/s) to sound at full strength.
const HARD_BOUNCE: float = 9.0
const BEARD_BOUNCE_PITCH: float = 0.75

var _broom: Broom = null
var _turbo: AudioTurboLoop = null
var _overheated: bool = false

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _feet: AudioLocomotionPoller = AudioLocomotionPoller.new(_audio)


func _process(delta: float) -> void:
	if _turbo == null:
		return
	_turbo.advance(delta)
	_audio.set_excitement(_turbo.speed_ratio()
			* (1.0 if _broom.is_turbo_active() else DRIFT_EXCITEMENT))


func _physics_process(delta: float) -> void:
	_feet.poll_all(delta)


func _exit_tree() -> void:
	_audio.set_excitement(0.0)
	_audio.set_zone(&"")


func bind_world(world: Node) -> void:
	for wizard_name: String in ["WizardPlayer", "WizardPlayerP2"]:
		var wizard: WizardPlayer = world.get_node_or_null(wizard_name) as WizardPlayer
		if wizard != null:
			bind_wizard(wizard)
			bind_hands(CarryHands.of(wizard), wizard)
			bind_seat(SeatController.of(wizard), wizard)
	_bind_broom(world.get_node(^"Broom") as Broom)
	_bind_arena(world.get_node(^"GreyboxArena") as GreyboxArena)
	var light: MarketLight = world.get_node_or_null(^"MarketLight") as MarketLight
	if light != null:
		light.cold_changed.connect(func(is_cold: bool) -> void:
			_audio.set_zone(&"cold_storage" if is_cold else &""))


## A WizardPlayer or a RemoteWizard: both have the same signals.
func bind_wizard(wizard: CharacterBody3D) -> void:
	_feet.register_wizard(wizard)
	wizard.connect(&"tumble_started", func(_duration: float, _direction: Vector3) -> void:
		_audio.play_at(&"tumble", wizard.global_position)
		_audio.play_at(&"effort_grunt", wizard.global_position, 0.8))
	wizard.connect(&"tumble_ended", func() -> void:
		_audio.play_at(&"land", wizard.global_position, 0.45, 1.1))
	wizard.connect(&"cosmetic_detached", _on_cosmetic_detached)


func bind_hands(hands: CarryHands, owner: Node3D) -> void:
	hands.item_grabbed.connect(func(body: RigidBody3D, weight: int) -> void:
		_audio.play_at(&"grab", body.global_position, 0.8 + 0.35 * weight)
		if weight >= 2:
			_audio.play_at(&"effort_grunt", owner.global_position, 0.9)
		else:
			_audio.play_at(&"effort_light", owner.global_position, 0.5))
	hands.item_released.connect(func(body: RigidBody3D) -> void:
		var speed: float = body.linear_velocity.length()
		if speed > THROW_MIN_SPEED:
			_audio.play_at(&"throw", owner.global_position, clampf(speed / 12.0, 0.5, 1.3))
			_audio.play_at(&"effort_light", owner.global_position, 0.7)
		else:
			_audio.play_at(&"grab", body.global_position, 0.5, 0.8))
	hands.raised.changed.connect(func() -> void:
		_audio.play_at(&"grab", owner.global_position, 0.5, 1.7))
	if hands is PlayerHands:
		(hands as PlayerHands).cosmetic_reattached.connect(func(_slot: StringName) -> void:
			_audio.play_at(&"grab", owner.global_position, 0.9, 1.35))


## The clicks are only for whoever plays on this computer; the rest is heard there.
func bind_seat(seat: SeatController, owner: Node3D) -> void:
	var is_ours: bool = not owner is RemoteWizard
	seat.boarded.connect(func(_index: int) -> void:
		_audio.play_at(&"board", owner.global_position)
		if is_ours: _audio.play_ui(&"ui_confirm", 0.7))
	seat.disembarked.connect(func() -> void:
		_audio.play_at(&"disembark", owner.global_position)
		if is_ours: _audio.play_ui(&"ui_click", 0.7))
	seat.seat_changed.connect(func(_index: int) -> void:
		_audio.play_at(&"seat_swap", owner.global_position))
	seat.settled.connect(func() -> void:
		_audio.play_at(&"board", owner.global_position, 0.8, 1.25))
	for denied: Signal in [seat.board_denied, seat.disembark_denied]:
		denied.connect(func(_reason: StringName) -> void: _audio.play_ui(&"ui_denied", 0.9))


func _bind_broom(broom: Broom) -> void:
	_broom = broom
	_turbo = AudioTurboLoop.new(broom, _audio)
	broom.turbo_state_changed.connect(_on_turbo_state_changed)
	broom.anchor_engaged.connect(func() -> void:
		_audio.play_at(&"anchor", broom.global_position))
	broom.anchor_released.connect(func() -> void:
		_audio.play_at(&"anchor_release", broom.global_position))
	broom.get_shield().raised.connect(func() -> void:
		_audio.play_at(&"shield_up", broom.global_position))
	broom.get_shield().blocked.connect(func(speed: float) -> void:
		_audio.play_at(&"shield_hit", broom.global_position, clampf(speed / 6.0, 0.7, 1.3)))
	broom.get_crane().locked.connect(func() -> void:
		_audio.play_at(&"crane_lock", broom.global_position))
	broom.get_crane().freed.connect(func() -> void:
		_audio.play_at(&"crane_lock", broom.global_position, 0.7, 0.75))
	broom.get_horn().blown.connect(func() -> void:
		_audio.play_at(&"arcane_horn", broom.global_position, 1.3))
	broom.get_cargo().cargo_slid.connect(func(held: bool) -> void:
		_audio.play_at(&"effort_grunt" if held else &"cargo_lost", broom.global_position))
	_bind_winch(broom.get_winch())


func _bind_winch(winch: Winch) -> void:
	winch.fired.connect(func() -> void:
		_audio.play_at(&"winch_fire", winch.get_muzzle_position()))
	winch.caught.connect(func() -> void:
		_audio.play_at(&"winch_catch", winch.get_hook_position()))
	winch.let_go.connect(func() -> void:
		_audio.play_at(&"anchor_release", winch.get_hook_position(), 0.9, 1.35))


func _bind_arena(arena: GreyboxArena) -> void:
	arena.ring_passed.connect(func(_index: int, body: Node3D) -> void:
		_audio.play_at(&"ring_success", body.global_position))
	arena.body_placed.connect(func(_body: Node3D, at: Vector3, reason: BodySnapshot.Move) -> void:
		if reason == BodySnapshot.Move.FELL:
			_audio.play_at(&"abyss_return", at))


func _on_cosmetic_detached(slot: StringName, prop: DetachedProp) -> void:
	var is_hat: bool = slot == &"hat"
	_audio.play_at(&"hat_detach" if is_hat else &"beard_detach", prop.global_position)
	prop.bounced.connect(func(speed: float) -> void:
		_audio.play_at(&"hat_bounce", prop.global_position, speed / HARD_BOUNCE,
				1.0 if is_hat else BEARD_BOUNCE_PITCH))


func _on_turbo_state_changed(_charge: float, _active: bool, overheated: bool) -> void:
	if overheated and not _overheated:
		_audio.play_ui(&"ui_denied", 0.8, 0.85)
	_overheated = overheated
