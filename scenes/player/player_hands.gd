class_name PlayerHands
extends Node3D
## Maos fisicas do mago: agarrar, soltar, carregar arremesso e recolher acessorios.
##
## Trabalha com `HoldWeight` leve (1 mao) e pesado (2 maos, via meta `&"heavy"`
## ate o `ItemData` do M2.6). Nao referencia `WizardPlayer` para evitar ciclo.

enum HoldWeight { NONE, LIGHT, HEAVY }

const PLAYER_LAYER_BIT: int = 2

signal item_grabbed(body: RigidBody3D, weight_mode: int)
signal item_released(body: RigidBody3D)
signal cosmetic_reattached(slot: StringName)
signal throw_charge_changed(ratio: float, charging: bool)
signal interact_target_changed(has_target: bool)

@export var hold_distance_light: float = 1.05
@export var hold_distance_heavy: float = 1.25
@export var hold_follow_speed: float = 18.0
@export var throw_charge_time: float = 0.85
@export var min_throw_speed_light: float = 5.5
@export var max_throw_speed_light: float = 14.5
@export var min_throw_speed_heavy: float = 3.5
@export var max_throw_speed_heavy: float = 9.0

var _camera_rig: ThirdPersonCamera = null
var _facing_node: Node3D = null  # VisualRoot: ancora do carry = frente do corpo
var _can_reattach_cb: Callable = Callable()
var _held_body: RigidBody3D = null
var _held_weight: HoldWeight = HoldWeight.NONE
var _held_original_mask: int = 0
var _held_original_freeze_mode: RigidBody3D.FreezeMode = RigidBody3D.FREEZE_MODE_STATIC
var _charging_throw: bool = false
var _throw_charge: float = 0.0
var _had_interact_target: bool = false
var _input_enabled: bool = true

@onready var _hold_point: Marker3D = $HoldPoint
@onready var _grab_area: Area3D = $GrabArea


func setup(camera_rig: ThirdPersonCamera, can_reattach_slot: Callable) -> void:
	_camera_rig = camera_rig
	_can_reattach_cb = can_reattach_slot
	# Carry ancora no facing do personagem, nao no yaw da camera (orbitar a
	# camera nao pode girar a caixa pra tras do torso). Throw segue a mira.
	_facing_node = get_parent().get_node_or_null(^"VisualRoot") as Node3D


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled and _charging_throw:
		_cancel_throw_charge()


func get_hold_weight() -> HoldWeight:
	return _held_weight


func is_holding() -> bool:
	return _held_body != null and is_instance_valid(_held_body)


func _physics_process(delta: float) -> void:
	if _facing_node != null and is_instance_valid(_facing_node):
		rotation.y = _facing_node.global_rotation.y
	elif _camera_rig != null:
		rotation.y = _camera_rig.get_yaw()

	if _held_body != null and not is_instance_valid(_held_body):
		_reset_held_state()

	if _input_enabled:
		if Input.is_action_just_pressed(&"grab_interact"):
			try_grab_or_release()
		_process_throw_input(delta)

	_update_held_transform(delta)
	_update_interact_hint()


func try_grab_or_release() -> bool:
	if is_holding():
		release_held(Vector3.ZERO)
		return true

	var cosmetic: DetachedProp = _find_closest_cosmetic()
	if cosmetic != null:
		var recovered_slot: StringName = cosmetic.collect()
		cosmetic_reattached.emit(recovered_slot)
		return true

	var item: RigidBody3D = _find_closest_grabbable()
	if item != null:
		grab_body(item)
		return true

	return false


func grab_body(rb: RigidBody3D) -> void:
	if rb == null or not is_instance_valid(rb):
		return
	if is_holding():
		release_held(Vector3.ZERO)

	_held_body = rb
	_held_original_mask = rb.collision_mask
	_held_original_freeze_mode = rb.freeze_mode

	var is_heavy: bool = bool(rb.get_meta(&"heavy", false))
	_held_weight = HoldWeight.HEAVY if is_heavy else HoldWeight.LIGHT

	rb.linear_velocity = Vector3.ZERO
	rb.angular_velocity = Vector3.ZERO
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	rb.freeze = true
	rb.collision_mask = _held_original_mask & ~PLAYER_LAYER_BIT
	item_grabbed.emit(rb, int(_held_weight))


func release_held(launch_velocity: Vector3) -> void:
	if _held_body == null:
		return
	var released: RigidBody3D = _held_body
	var original_mask: int = _held_original_mask
	var original_freeze: RigidBody3D.FreezeMode = _held_original_freeze_mode
	_reset_held_state()
	_cancel_throw_charge()

	if is_instance_valid(released):
		released.freeze = false
		released.freeze_mode = original_freeze
		released.collision_mask = original_mask
		released.linear_velocity = launch_velocity
		item_released.emit(released)


func force_drop() -> void:
	_cancel_throw_charge()
	release_held(Vector3.ZERO)


func _process_throw_input(delta: float) -> void:
	if not is_holding():
		if _charging_throw:
			_cancel_throw_charge()
		return

	if Input.is_action_just_pressed(&"throw_use"):
		_charging_throw = true
		_throw_charge = 0.0
		throw_charge_changed.emit(0.0, true)
		return

	if _charging_throw:
		if Input.is_action_pressed(&"throw_use"):
			_throw_charge = minf(1.0, _throw_charge + (delta / maxf(throw_charge_time, 0.05)))
			throw_charge_changed.emit(_throw_charge, true)
		else:
			var speed: float = _compute_throw_speed(_throw_charge)
			var dir: Vector3 = _get_throw_direction()
			release_held(dir * speed)


func _compute_throw_speed(charge: float) -> float:
	if _held_weight == HoldWeight.HEAVY:
		return lerpf(min_throw_speed_heavy, max_throw_speed_heavy, charge)
	return lerpf(min_throw_speed_light, max_throw_speed_light, charge)


func _get_throw_direction() -> Vector3:
	var aim_forward: Vector3 = -global_basis.z
	if _camera_rig != null:
		aim_forward = -_camera_rig.get_aim_basis().z
	return (aim_forward + Vector3(0.0, 0.25, 0.0)).normalized()


func _update_held_transform(delta: float) -> void:
	if not is_holding():
		return
	var dist: float = hold_distance_heavy if _held_weight == HoldWeight.HEAVY else hold_distance_light
	var pitch_offset: float = 0.0
	if _camera_rig != null:
		pitch_offset = clampf(_camera_rig.get_pitch() * 0.45, -0.35, 0.35)
	_hold_point.position = Vector3(0.0, 1.0 + pitch_offset, -dist)

	var weight: float = clampf(hold_follow_speed * delta, 0.0, 1.0)
	_held_body.global_position = _held_body.global_position.lerp(_hold_point.global_position, weight)
	_held_body.global_basis = _held_body.global_basis.slerp(_hold_point.global_basis, weight)


func _update_interact_hint() -> void:
	var has_target: bool = false
	if not is_holding():
		has_target = _find_closest_cosmetic() != null or _find_closest_grabbable() != null
	if has_target != _had_interact_target:
		_had_interact_target = has_target
		interact_target_changed.emit(has_target)


func _find_closest_cosmetic() -> DetachedProp:
	var best: DetachedProp = null
	var best_dist_sq: float = INF
	var bodies: Array[Node3D] = _grab_area.get_overlapping_bodies()
	for body: Node3D in bodies:
		var prop: DetachedProp = body as DetachedProp
		if prop == null or not prop.can_be_collected():
			continue
		if _can_reattach_cb.is_valid():
			var can_attach: bool = bool(_can_reattach_cb.call(prop.slot))
			if not can_attach:
				continue
		var dist_sq: float = global_position.distance_squared_to(prop.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = prop
	return best


func _find_closest_grabbable() -> RigidBody3D:
	var best: RigidBody3D = null
	var best_dist_sq: float = INF
	var bodies: Array[Node3D] = _grab_area.get_overlapping_bodies()
	for body: Node3D in bodies:
		if not body.is_in_group(&"grabbable"):
			continue
		var rb: RigidBody3D = body as RigidBody3D
		if rb == null:
			continue
		var dist_sq: float = global_position.distance_squared_to(rb.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = rb
	return best


func _cancel_throw_charge() -> void:
	if _charging_throw:
		_charging_throw = false
		_throw_charge = 0.0
		throw_charge_changed.emit(0.0, false)


func _reset_held_state() -> void:
	_held_body = null
	_held_weight = HoldWeight.NONE
	_held_original_mask = 0
	_held_original_freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
