class_name WizardPlayer
extends CharacterBody3D
## Mago em 3a pessoa (M0.2 + visual/animacoes M0.5): locomocao, estamina,
## agachar, borda baixa, tombo (1,2-2,0s) soltando chapeu/barba, cor P1-P4,
## assento na vassoura (SEATED, M0.3) e avatar P2 sem input proprio (M0.4).

enum State { ACTIVE, TUMBLED, SEATED }

const SLOT_HAT: StringName = &"hat"; const SLOT_BEARD: StringName = &"beard"
const STAND_HEIGHT: float = 1.60; const CROUCH_HEIGHT: float = 1.05
const MIN_TUMBLE_SEC: float = 1.2; const MAX_TUMBLE_SEC: float = 2.0

signal stamina_changed(current: float, max_value: float)
signal tumble_started(duration: float, impact_dir: Vector3); signal tumble_ended()
signal cosmetic_detached(slot: StringName, prop: DetachedProp)

@export var walk_speed: float = 5.2; @export var sprint_speed: float = 8.2; @export var crouch_speed: float = 2.8
@export var jump_velocity: float = 6.2; @export var ledge_climb_up_velocity: float = 6.8; @export var gravity: float = 18.0; @export var turn_speed: float = 12.0
@export var max_stamina: float = 100.0; @export var stamina_drain_rate: float = 24.0; @export var stamina_regen_rate: float = 18.0
@export var stamina_regen_delay: float = 0.8; @export var sprint_recover_threshold: float = 15.0; @export var fall_tumble_speed: float = 10.5; @export var default_tumble_duration: float = 1.6
@export var cosmetic_detach_chance: float = 0.85
@export var accepts_local_input: bool = true  # False = P2 sem input proprio (M0.4)
@export var detached_prop_scene: PackedScene = preload("res://scenes/player/detached_prop.tscn")
@export_range(0, 3) var color_variant: int = 0  # 0=P1 teal, 1=P2, 2=P3, 3=P4

var _state: State = State.ACTIVE; var _stamina: float = 100.0; var _stamina_regen_timer: float = 0.0
var _sprint_exhausted: bool = false; var _is_crouching: bool = false
var _last_air_vy: float = 0.0; var _tumble_timer: float = 0.0
var _ledge_cooldown: float = 0.0; var _detached_slots: Dictionary = { SLOT_HAT: false, SLOT_BEARD: false }
var _tumble_tween: Tween = null

@onready var _collider: CollisionShape3D = $CollisionShape3D; @onready var _ceiling_ray: RayCast3D = $CeilingRay
@onready var _visual_root: WizardVisual = $VisualRoot
@onready var _ledge_low_ray: RayCast3D = $VisualRoot/LedgeLowRay
@onready var _ledge_high_ray: RayCast3D = $VisualRoot/LedgeHighRay; @onready var _head_anchor: Marker3D = $HeadAnchor
@onready var _camera_rig: ThirdPersonCamera = $CameraRig
@onready var _hands: PlayerHands = $HandsController; @onready var _hud: PlayerHud = $PlayerHud

func _ready() -> void:
	if not is_in_group(&"players"):
		add_to_group(&"players")
	# Capsula exclusiva por instancia (sub-recurso compartilhado encolheria o outro mago).
	if _collider.shape != null:
		_collider.shape = _collider.shape.duplicate() as Shape3D
	if not accepts_local_input:  # P2: sem camera/HUD/maos proprios
		_camera_rig.set_process(false); _camera_rig.set_process_unhandled_input(false)
		_hands.set_input_enabled(false); _hud.visible = false
	_stamina = max_stamina
	_visual_root.set_color_variant(color_variant)
	_hands.setup(_camera_rig, is_cosmetic_detached)
	_hands.item_grabbed.connect(_on_item_grabbed)
	stamina_changed.connect(_hud.set_stamina)
	_hands.throw_charge_changed.connect(_hud.set_throw_charge)
	_hands.interact_target_changed.connect(_hud.set_interact_hint)
	_hands.cosmetic_reattached.connect(reattach_cosmetic)
	stamina_changed.emit(_stamina, max_stamina)

func _physics_process(delta: float) -> void:
	if _ledge_cooldown > 0.0:
		_ledge_cooldown = maxf(0.0, _ledge_cooldown - delta)
	if _state == State.ACTIVE:
		_process_active(delta)
	elif _state == State.TUMBLED:
		_process_tumbled(delta)
	# SEATED: SeatController trava no assento; sem locomocao ao pilotar.
	var flat_speed: float = Vector2(velocity.x, velocity.z).length()
	_visual_root.update_animation(delta, flat_speed, is_on_floor(), velocity.y,
		_is_crouching, int(_hands.get_hold_weight()), _state == State.TUMBLED,
		_state == State.SEATED)

func _process_active(delta: float) -> void:
	var was_on_floor: bool = is_on_floor()
	var move_dir: Vector3 = _get_move_direction()
	var hold_weight: PlayerHands.HoldWeight = _hands.get_hold_weight()
	_update_crouch(delta, _action_pressed(&"crouch"))

	var speed: float = walk_speed
	var jump_mult: float = 1.0
	var allow_sprint: bool = (not _is_crouching) and (hold_weight != PlayerHands.HoldWeight.HEAVY)
	if hold_weight == PlayerHands.HoldWeight.HEAVY:
		speed *= 0.72
		jump_mult = 0.70

	var wants_sprint: bool = allow_sprint and move_dir.length_squared() > 0.01 and _action_pressed(&"sprint")
	if _update_stamina(delta, wants_sprint):
		speed = sprint_speed * (0.88 if hold_weight == PlayerHands.HoldWeight.LIGHT else 1.0)
	elif _is_crouching:
		speed = crouch_speed

	var accel_t: float = clampf((14.0 if is_on_floor() else 6.0) * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, move_dir.x * speed, accel_t)
	velocity.z = lerpf(velocity.z, move_dir.z * speed, accel_t)

	if is_on_floor():
		if _action_just_pressed(&"jump") and not _try_ledge_climb(move_dir):
			velocity.y = jump_velocity * jump_mult
	else:
		_try_ledge_climb(move_dir)
		velocity.y -= gravity * delta
		_last_air_vy = minf(_last_air_vy, velocity.y)

	move_and_slide()
	if not was_on_floor and is_on_floor():
		var impact_speed: float = -_last_air_vy
		_last_air_vy = 0.0
		if impact_speed >= fall_tumble_speed:
			trigger_tumble(Vector3(velocity.x, 0.0, velocity.z) * 0.5, default_tumble_duration, false)
			return
	elif is_on_floor():
		_last_air_vy = 0.0

	if move_dir.length_squared() > 0.01:
		var target_angle: float = atan2(-move_dir.x, -move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, clampf(turn_speed * delta, 0.0, 1.0))
func _process_tumbled(delta: float) -> void:
	velocity.y -= gravity * delta
	var drag_t: float = clampf((4.5 if is_on_floor() else 1.0) * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, 0.0, drag_t)
	velocity.z = lerpf(velocity.z, 0.0, drag_t)
	move_and_slide()
	_tumble_timer -= delta
	if _tumble_timer <= 0.0:
		_end_tumble()

func trigger_tumble(impact_impulse: Vector3, duration: float = 1.6, guaranteed_detach: bool = false) -> void:
	var clamped: float = clampf(duration, MIN_TUMBLE_SEC, MAX_TUMBLE_SEC)
	_state = State.TUMBLED
	_tumble_timer = clamped
	_hands.set_input_enabled(false)
	_hands.force_drop()
	velocity.x = impact_impulse.x
	velocity.z = impact_impulse.z
	velocity.y = maxf(impact_impulse.y, 2.5 if is_on_floor() else velocity.y)
	_play_tumble_tween(clamped)
	_visual_root.play_tumble(clamped)
	_maybe_detach_cosmetic(SLOT_HAT, guaranteed_detach)
	_maybe_detach_cosmetic(SLOT_BEARD, guaranteed_detach)
	var impact_dir: Vector3 = impact_impulse.normalized() if impact_impulse.length_squared() > 0.001 else Vector3.BACK
	tumble_started.emit(clamped, impact_dir)

func assist_recovery() -> void:
	if _state == State.TUMBLED: _tumble_timer *= 0.5

func get_tumble_time_remaining() -> float: return maxf(0.0, _tumble_timer)
func is_tumbled() -> bool: return _state == State.TUMBLED
func is_seated() -> bool: return _state == State.SEATED
func set_seated(seated: bool) -> void:
	_state = State.SEATED if seated else State.ACTIVE
	velocity = Vector3.ZERO
	_hands.set_input_enabled((not seated) and accepts_local_input)
	if seated: _hands.force_drop()
func is_cosmetic_detached(slot: StringName) -> bool: return bool(_detached_slots.get(slot, false))
func get_head_anchor_position() -> Vector3: return _head_anchor.global_position

func set_color_variant(variant: int) -> void:
	color_variant = clampi(variant, 0, 3)
	_visual_root.set_color_variant(color_variant)

func _on_item_grabbed(_b: RigidBody3D, _w: int) -> void: _visual_root.play_pickup()

func reattach_cosmetic(slot: StringName) -> void:
	if not _detached_slots.has(slot):
		return
	_detached_slots[slot] = false
	_visual_root.set_cosmetic_visible(slot, true)
	_visual_root.play_pickup()

func _action_pressed(action: StringName) -> bool: return accepts_local_input and Input.is_action_pressed(action)
func _action_just_pressed(action: StringName) -> bool: return accepts_local_input and Input.is_action_just_pressed(action)

func _get_move_direction() -> Vector3:
	if not accepts_local_input: return Vector3.ZERO
	var input_vec: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	if input_vec.length_squared() < 0.001:
		return Vector3.ZERO
	var forward: Vector3 = _camera_rig.get_forward_flat()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	return (right * input_vec.x + forward * (-input_vec.y)).normalized()

func _update_crouch(delta: float, wants_crouch: bool) -> void:
	if wants_crouch: _is_crouching = true
	elif _is_crouching and not _ceiling_ray.is_colliding(): _is_crouching = false
	var t: float = clampf(14.0 * delta, 0.0, 1.0)
	var capsule: CapsuleShape3D = _collider.shape as CapsuleShape3D
	if capsule != null:
		capsule.height = lerpf(capsule.height, CROUCH_HEIGHT if _is_crouching else STAND_HEIGHT, t)
		_collider.position.y = capsule.height * 0.5
	if not _visual_root.has_model():
		_visual_root.scale.y = lerpf(_visual_root.scale.y, 0.72 if _is_crouching else 1.0, t)

func _update_stamina(delta: float, wants_sprint: bool) -> bool:
	var prev: float = _stamina
	var sprinting: bool = wants_sprint and not _sprint_exhausted and _stamina > 0.0
	if sprinting:
		_stamina = maxf(0.0, _stamina - stamina_drain_rate * delta)
		_stamina_regen_timer = stamina_regen_delay
		_sprint_exhausted = _stamina <= 0.0
	else:
		_stamina_regen_timer = maxf(0.0, _stamina_regen_timer - delta)
		if _stamina_regen_timer <= 0.0:
			_stamina = minf(max_stamina, _stamina + stamina_regen_rate * delta)
		if _sprint_exhausted and _stamina >= sprint_recover_threshold:
			_sprint_exhausted = false
	if absf(_stamina - prev) > 0.001:
		stamina_changed.emit(_stamina, max_stamina)
	return sprinting

func _try_ledge_climb(move_dir: Vector3) -> bool:
	if _ledge_cooldown > 0.0 or _is_crouching or move_dir.length_squared() < 0.01:
		return false
	if _ledge_low_ray.is_colliding() and not _ledge_high_ray.is_colliding() and _action_pressed(&"jump"):
		velocity = Vector3(move_dir.x * walk_speed, ledge_climb_up_velocity, move_dir.z * walk_speed)
		_ledge_cooldown = 0.35
		return true
	return false

func _maybe_detach_cosmetic(slot: StringName, guaranteed: bool) -> void:
	if is_cosmetic_detached(slot) or (not guaranteed and randf() > cosmetic_detach_chance):
		return
	var parent_node: Node = get_parent() if get_parent() != null else get_tree().current_scene
	if parent_node == null or detached_prop_scene == null:
		return
	var prop: DetachedProp = detached_prop_scene.instantiate() as DetachedProp
	if prop == null:
		return
	_detached_slots[slot] = true
	_visual_root.set_cosmetic_visible(slot, false)
	parent_node.add_child(prop)
	prop.global_position = _visual_root.get_cosmetic_spawn_position(slot)
	var side: float = -1.0 if slot == SLOT_HAT else 1.0
	var launch: Vector3 = Vector3(side * randf_range(1.6, 3.0), randf_range(4.2, 5.8), randf_range(-2.2, 2.2))
	var spin: Vector3 = Vector3(randf_range(-9.0, 9.0), randf_range(-6.0, 6.0), randf_range(-9.0, 9.0))
	var radius: float = 0.38 if slot == SLOT_HAT else 0.26  # aba de 1,11 m
	prop.setup(slot, _visual_root.get_cosmetic_template(slot), launch, spin, radius)
	cosmetic_detached.emit(slot, prop)

func _play_tumble_tween(duration: float) -> void:
	if _tumble_tween != null and _tumble_tween.is_valid(): _tumble_tween.kill()
	_tumble_tween = create_tween()
	_tumble_tween.tween_property(_visual_root, "rotation:x", deg_to_rad(-82.0), 0.18).set_trans(Tween.TRANS_BACK)
	_tumble_tween.tween_property(_visual_root, "rotation:x", deg_to_rad(-72.0), maxf(0.1, duration * 0.25))

func _end_tumble() -> void:
	_state = State.ACTIVE
	_tumble_timer = 0.0
	_hands.set_input_enabled(accepts_local_input)
	if _tumble_tween != null and _tumble_tween.is_valid(): _tumble_tween.kill()
	_tumble_tween = create_tween()
	_tumble_tween.tween_property(_visual_root, "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD)
	tumble_ended.emit()
