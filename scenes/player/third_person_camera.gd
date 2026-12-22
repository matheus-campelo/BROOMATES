class_name ThirdPersonCamera
extends Node3D
## Rig de camera em terceira pessoa sobre o ombro (sem modo FPS no MVP).
##
## Suporta mouse (`InputEventMouseMotion`) e stick direito (`camera_*`) com
## clamp vertical e transicao suave para aproximacao diegetica (M2).

@export var mouse_sensitivity: float = 0.0028
@export var gamepad_sensitivity: float = 2.4
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 55.0
@export var default_length: float = 3.4
@export var inspect_length: float = 1.65
@export var zoom_speed: float = 10.0
@export var capture_mouse_on_ready: bool = true

var _yaw: float = 0.0
var _pitch: float = -0.22
var _inspect_zoom: bool = false

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	rotation.y = _yaw
	if _spring_arm != null:
		_spring_arm.rotation.x = _pitch
		_spring_arm.spring_length = default_length
	if capture_mouse_on_ready and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_menu"):
		if DisplayServer.get_name() != "headless":
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		apply_look_delta(-mm.relative.x * mouse_sensitivity, -mm.relative.y * mouse_sensitivity)


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")
	if stick.length_squared() > 0.0:
		apply_look_delta(-stick.x * gamepad_sensitivity * delta, -stick.y * gamepad_sensitivity * delta)

	if _spring_arm != null:
		var target_length: float = inspect_length if _inspect_zoom else default_length
		var weight: float = clampf(zoom_speed * delta, 0.0, 1.0)
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_length, weight)


func apply_look_delta(delta_yaw: float, delta_pitch: float) -> void:
	_yaw = wrapf(_yaw + delta_yaw, -PI, PI)
	var min_rad: float = deg_to_rad(min_pitch_deg)
	var max_rad: float = deg_to_rad(max_pitch_deg)
	_pitch = clampf(_pitch + delta_pitch, min_rad, max_rad)
	rotation.y = _yaw
	if _spring_arm != null:
		_spring_arm.rotation.x = _pitch


func get_yaw() -> float:
	return _yaw


func get_pitch() -> float:
	return _pitch


func get_aim_basis() -> Basis:
	if _camera != null:
		return _camera.global_basis
	return global_basis


func get_forward_flat() -> Vector3:
	var forward: Vector3 = -global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3.FORWARD
	return forward.normalized()


func set_inspect_zoom(enabled: bool) -> void:
	_inspect_zoom = enabled
