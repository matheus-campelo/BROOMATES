class_name WizardPlayer
extends CharacterBody3D
## Mago em 3a pessoa (M0.2 + visual/animacoes M0.5): locomocao, estamina,
## agachar, borda baixa, tombo (1,2-2,0s) soltando chapeu/barba, cor P1-P4,
## assento na vassoura (SEATED, M0.3). P1 e P2 sao o MESMO mago: muda
## o perfil do PlayerInput (local_player_index), quem e dono da
## camera/HUD (owns_presentation) e a referencia de movimento do P2
## (camera compartilhada do P1). Sem driver externo. Input so via
## snapshot do PlayerInput; interacao so via InteractionArbiter.
## Estamina/postura/cosmeticos sao componentes.

enum State { ACTIVE, TUMBLED, SEATED }

const SLOT_HAT: StringName = &"hat"
const SLOT_BEARD: StringName = &"beard"
const MIN_TUMBLE_SEC: float = 1.2
const MAX_TUMBLE_SEC: float = 2.0
const GLIDE_SPEED: float = 0.8
const CHUTE_BRAKE: float = 40.0  # m/s2

signal stamina_changed(current: float, max_value: float)
signal tumble_started(duration: float, impact_dir: Vector3)
signal tumble_ended()
signal cosmetic_detached(slot: StringName, prop: DetachedProp)

@export var walk_speed: float = 5.2
@export var sprint_speed: float = 8.2
@export var crouch_speed: float = 2.8
@export var jump_velocity: float = 6.2
@export var ledge_climb_up_velocity: float = 6.8
@export var gravity: float = 18.0
@export var turn_speed: float = 12.0
@export var max_stamina: float = 100.0
@export var stamina_drain_rate: float = 24.0
@export var stamina_regen_rate: float = 18.0
@export var stamina_regen_delay: float = 0.8
@export var sprint_recover_threshold: float = 15.0
@export var fall_tumble_speed: float = 10.5
@export var default_tumble_duration: float = 1.6
@export var cosmetic_detach_chance: float = 0.85
@export var detached_prop_scene: PackedScene = preload("res://scenes/player/detached_prop.tscn")
@export_range(0, 3) var color_variant: int = 0  # 0=P1 teal, 1=P2, 2=P3, 3=P4
## False = avatar sem device proprio.
@export var accepts_local_input: bool = true
## Perfil local: 0=P1 canonico/gamepad 0, 1=P2 p2_*/gamepad 1.
@export_range(0, 1) var local_player_index: int = 0
## Dono da camera/HUD da tela compartilhada (P2 joga sem os proprios).
## Tambem oculta o proprio NameLabel: nome so do parceiro em tela.
@export var owns_presentation: bool = true:
	set(value):
		owns_presentation = value
		_refresh_name_label()
## Mago cuja camera define a base de movimento (P2 -> P1); vazio = si.
@export var movement_reference_path: NodePath = NodePath("")
## Where the wizard looks; the body itself never turns, only what is drawn.
var facing_yaw: float:
	get: return _visual_root.rotation.y
	set(value): _visual_root.rotation.y = value

## Set by RescueSync.
var is_gliding: bool = false
var _state: State = State.ACTIVE
var _stamina: WizardStamina = WizardStamina.new()
var _posture: WizardPosture = WizardPosture.new()
var _tumble_timer: float = 0.0
var _assist_used: bool = false  # 1 ajuda/tombo

@onready var _collider: CollisionShape3D = $CollisionShape3D
@onready var _ceiling_ray: RayCast3D = $CeilingRay  # teto p/ levantar do agachar
@onready var _visual_root: WizardVisual = $VisualRoot
@onready var _tilt: TumbleTilt = TumbleTilt.new(_visual_root)
@onready var _ledge_low_ray: RayCast3D = $VisualRoot/LedgeLowRay
@onready var _ledge_high_ray: RayCast3D = $VisualRoot/LedgeHighRay
@onready var _head_anchor: Marker3D = $HeadAnchor
@onready var _camera_rig: ThirdPersonCamera = $CameraRig
@onready var _hands: PlayerHands = $HandsController
@onready var _hud: PlayerHud = $PlayerHud
@onready var _name_label: Label3D = $NameLabel
@onready var _input: PlayerInput = $PlayerInput
@onready var _seat: SeatController = $SeatController
@onready var _cosmetics: WizardCosmetics = $WizardCosmetics
var _movement_reference: WizardPlayer = null
var _locomotion: WizardLocomotion = WizardLocomotion.new()

func _refresh_name_label() -> void:
	if _name_label != null:
		_name_label.visible = not owns_presentation

func _ready() -> void:
	_refresh_name_label()
	if not is_in_group(&"players"):
		add_to_group(&"players")
	_stamina.setup(max_stamina, stamina_drain_rate, stamina_regen_rate,
		stamina_regen_delay, sprint_recover_threshold)
	_stamina.changed.connect(stamina_changed.emit)
	# Capsula por instancia (sub-recurso compartilhado vazaria o agachar p/ o 2P).
	_collider.shape = _collider.shape.duplicate() as Shape3D
	_posture.setup(_collider, _ceiling_ray, _visual_root)
	_visual_root.set_color_variant(color_variant)
	_input.local_player_index = local_player_index
	_input.gate = InputGate.new()
	_input.set_local_enabled(accepts_local_input)
	_seat.preferred_seat_index = local_player_index
	_seat.boarded.connect(_on_boarded)
	_seat.disembarked.connect(_on_disembarked)
	_seat.seat_changed.connect(func(_index: int) -> void:
		_input.gate.enter(InputGate.State.SEATED))
	if movement_reference_path != NodePath(""):
		_movement_reference = get_node_or_null(movement_reference_path) as WizardPlayer
	if not owns_presentation:
		_camera_rig.set_process(false)
		_camera_rig.set_process_unhandled_input(false)
		_hud.visible = false
	else:
		_camera_rig.bind_input(_input)
	_cosmetics.setup(_visual_root, detached_prop_scene, cosmetic_detach_chance)
	_cosmetics.cosmetic_detached.connect(cosmetic_detached.emit)
	var aim_rig: ThirdPersonCamera = _camera_rig
	if _movement_reference != null:
		aim_rig = _movement_reference.get_node_or_null(^"CameraRig") as ThirdPersonCamera
	_hands.setup(aim_rig, is_cosmetic_detached)
	_hands.set_input_enabled(_hands_input_allowed())
	_locomotion.setup(self, _input, _posture, _stamina, _hands,
		_camera_rig, _visual_root, _ledge_low_ray, _ledge_high_ray)
	_hands.item_grabbed.connect(_on_item_grabbed)
	_hands.raised.changed.connect(_on_raised_changed)
	stamina_changed.connect(_hud.set_stamina)
	_hands.throw_charge_changed.connect(_hud.set_throw_charge)
	_hands.interact_target_changed.connect(_hud.set_interact_hint)
	_hands.cosmetic_reattached.connect(reattach_cosmetic)
	stamina_changed.emit(_stamina.current(), _stamina.max_value())

func _physics_process(delta: float) -> void:
	_input.poll_if_stale(delta)
	_input.note_grounded(is_on_floor(), delta)
	if _state == State.SEATED:  # SeatController trava; sem locomocao ao pilotar
		var broom: Broom = _seat.get_broom()
		if owns_presentation:
			_camera_rig.set_mode(ThirdPersonCamera.Mode.CRANE if broom != null
				and broom.get_crane().is_on() else ThirdPersonCamera.Mode.FLIGHT)
			_camera_rig.set_flight_speed_factor(
				clampf(broom.linear_velocity.length() / 14.0, 0.0, 1.0) if broom != null else 0.0)
	elif _state == State.ACTIVE:
		_locomotion.process_active(delta)
	else:
		_process_tumbled(delta)
	var flat_speed: float = Vector2(velocity.x, velocity.z).length()
	var sliding: bool = _seat.is_sliding()
	_visual_root.update_animation(delta, flat_speed, is_on_floor() and not sliding, velocity.y,
		_posture.is_crouching(), int(_hands.get_hold_weight()), _state == State.TUMBLED,
		_state == State.SEATED and not sliding)
## One tick in the air: down it goes, and slowly under the parachute.
func fall(delta: float) -> void:
	if is_gliding and velocity.y < -GLIDE_SPEED:
		velocity.y = move_toward(velocity.y, -GLIDE_SPEED, CHUTE_BRAKE * delta)
	else:
		velocity.y -= gravity * delta
func _process_tumbled(delta: float) -> void:
	fall(delta)
	var drag_t: float = clampf((4.5 if is_on_floor() else 1.0) * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, 0.0, drag_t)
	velocity.z = lerpf(velocity.z, 0.0, drag_t)
	move_and_slide()
	_tumble_timer -= delta
	if _tumble_timer <= 0.0:
		_end_tumble()
func trigger_tumble(impact_impulse: Vector3, duration: float = 1.6, guaranteed_detach: bool = false) -> void:
	if _state == State.SEATED: return  # sentado nao tomba (integracao M0)
	var clamped: float = clampf(duration, MIN_TUMBLE_SEC, MAX_TUMBLE_SEC)
	_state = State.TUMBLED
	_input.gate.enter(InputGate.State.TUMBLED)
	_tumble_timer = clamped
	_assist_used = false
	_hands.set_input_enabled(false)
	_hands.force_drop()
	velocity.x = impact_impulse.x
	velocity.z = impact_impulse.z
	velocity.y = maxf(impact_impulse.y, 2.5 if is_on_floor() else velocity.y)
	if owns_presentation:
		_camera_rig.set_mode(ThirdPersonCamera.Mode.TUMBLE)
		_camera_rig.add_shake(0.35 + CameraJuice.DEFAULT_TUNING.trauma_of(impact_impulse.length()))
	_tilt.lie_down(clamped)
	_visual_root.play_tumble(clamped)
	_cosmetics.maybe_detach(SLOT_HAT, guaranteed_detach)
	_cosmetics.maybe_detach(SLOT_BEARD, guaranteed_detach)
	var impact_dir: Vector3 = impact_impulse.normalized() if impact_impulse.length_squared() > 0.001 else Vector3.BACK
	tumble_started.emit(clamped, impact_dir)
## Ajuda do parceiro (P2 com Enter perto, Onda 3): metade do tempo, 1x/tombo.
func assist_recovery() -> bool:
	if _state != State.TUMBLED or _assist_used: return false
	_assist_used = true
	_tumble_timer *= 0.5
	return true

func get_tumble_time_remaining() -> float: return maxf(0.0, _tumble_timer)
func is_tumbled() -> bool: return _state == State.TUMBLED
func is_grounded() -> bool: return is_on_floor()
func is_seated() -> bool: return _state == State.SEATED
func _on_boarded(_seat_index: int) -> void:
	if _state == State.TUMBLED: _end_tumble()  # hoisted while still dizzy
	_state = State.SEATED
	_input.gate.enter(InputGate.State.SEATED)
	velocity = Vector3.ZERO
	facing_yaw = 0.0  # seated, the body has the broom's heading
	_hands.set_input_enabled(false)
	_hands.force_drop()
func _on_disembarked() -> void:
	_state = State.ACTIVE
	_input.gate.enter(InputGate.State.ON_FOOT)
	# On foot only what is drawn turns: both keep looking where the broom left them.
	var heading: float = global_rotation.y
	global_rotation = Vector3.ZERO
	facing_yaw += heading
	_camera_rig.apply_look_delta(heading, 0.0)
	_hands.set_input_enabled(_hands_input_allowed())
func _hands_input_allowed() -> bool: return accepts_local_input and _state == State.ACTIVE
func get_movement_reference() -> WizardPlayer: return _movement_reference
func get_stamina() -> float: return _stamina.current()
func is_winded() -> bool: return _stamina.is_winded()
func is_crouching() -> bool: return _posture.is_crouching()
func is_cosmetic_detached(slot: StringName) -> bool: return _cosmetics.is_detached(slot)
## Solta chapeu/barba sem tombar (voo duro/colisao sentado, Onda 3).
func detach_cosmetic(slot: StringName, base_velocity: Vector3 = Vector3.ZERO) -> bool:
	return _cosmetics.detach(slot, base_velocity)

func get_head_anchor_position() -> Vector3: return _head_anchor.global_position

func set_color_variant(variant: int) -> void:
	color_variant = clampi(variant, 0, 3)
	_visual_root.set_color_variant(color_variant)

func _on_raised_changed() -> void:
	var is_reading: bool = _hands.raised.is_up()
	if _state == State.ACTIVE:
		_input.gate.enter(InputGate.State.READING if is_reading else InputGate.State.ON_FOOT)
	if owns_presentation:
		_camera_rig.set_inspect_zoom(is_reading)
		_hud.show_reticle(not is_reading)
func _on_item_grabbed(_b: RigidBody3D, _w: int) -> void: _visual_root.play_pickup()
func reattach_cosmetic(slot: StringName) -> void: _cosmetics.reattach(slot)

func _end_tumble() -> void:
	_state = State.ACTIVE
	_input.gate.enter(InputGate.State.ON_FOOT)
	_tumble_timer = 0.0
	if owns_presentation:
		_camera_rig.set_mode(ThirdPersonCamera.Mode.EXPLORE)
	_hands.set_input_enabled(_hands_input_allowed())
	_tilt.stand_up()
	tumble_ended.emit()
