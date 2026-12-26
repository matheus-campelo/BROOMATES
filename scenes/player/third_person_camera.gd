class_name ThirdPersonCamera
extends Node3D
## Rig de camera em terceira pessoa sobre o ombro (sem FPS no MVP).
## Olhar humano (mouse/stick via PlayerInput) move um ALVO de yaw/pitch e a
## camera persegue com amortecimento exponencial; apply_look_delta() e
## snap p/ demo/teste. Modos: EXPLORE, SPRINT (FOV+), FLIGHT (afasta, FOV
## por velocidade, olhar pesado, segue o heading da vassoura quando o
## olhar esta ocioso e recentraliza ao embarcar), CRANE (FLIGHT looking down at the
## hook), TUMBLE (afasta/amortece) e inspect (Grimorio e Contrato, prioridade maxima).
## DONO UNICO da Camera3D: so este rig escreve position (CameraBoom), fov,
## h_offset, v_offset e rotation.z, uma vez por frame em _compose_camera(). O CameraJuice e
## contribuinte (register_juice): o rig amostra sample_juice() e SOMA
## shake/FOV-extra sobre o alvo de enquadramento do modo — sem os dois
## sistemas brigando pelo mesmo campo. Sem juice ligado, add_shake()
## usa o trauma interno de fallback (mesmo compose, um escritor so).

enum Mode { EXPLORE, SPRINT, FLIGHT, TUMBLE, CRANE }

## How heavily the camera turns aboard, as a part of look_smoothing.
const LOOK_WEIGHT: Dictionary[Mode, float] = {Mode.FLIGHT: 0.55, Mode.CRANE: 0.25}
## Yaw and pitch the camera rests at. The crane's comes from the side and above:
## from behind, the riders hide what it lifts.
const FLIGHT_VIEW: Vector2 = Vector2(0.0, -0.18)
const CRANE_VIEW: Vector2 = Vector2(0.8, -0.75)
## How much higher the shoulder is while reading, to see the page past the brim.
const INSPECT_RISE_M: float = 0.38

@export var mouse_sensitivity: float = 0.0028
@export var gamepad_sensitivity: float = 2.6
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 55.0
@export var default_length: float = 3.4
@export var inspect_length: float = 0.35
@export var base_fov: float = 72.0
@export var shoulder_offset: float = 0.48
## Rigidez da perseguicao do alvo (1/s): maior = mais colado no mouse.
@export var look_smoothing: float = 22.0
## Rigidez das transicoes de FOV/comprimento/ombro entre modos.
@export var mode_smoothing: float = 5.0
@export var capture_mouse_on_ready: bool = true

var _yaw: float = 0.0
var _pitch: float = -0.22
var _target_yaw: float = 0.0
var _target_pitch: float = -0.22
var _inspect_zoom: bool = false
var _mode: Mode = Mode.EXPLORE
var _flight_speed_factor: float = 0.0
var _trauma: float = 0.0  # fallback sem juice; com juice, trauma e dele
var _shake_time: float = 0.0
var _framing_fov: float = 72.0  # alvo suavizado do modo (sem juice)
var _juice: Node = null  # CameraJuice contribuinte (duck-typed)
var _input: PlayerInput = null
var _look_idle_sec: float = 99.0  # tempo sem olhar manual (heading follow)

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D

func _ready() -> void:
	rotation.y = _yaw
	if _spring_arm != null:
		_spring_arm.rotation.x = _pitch
		_spring_arm.spring_length = default_length
		_spring_arm.position.x = shoulder_offset
	_framing_fov = base_fov
	_compose_camera(0.0)  # a new scene is drawn once before its first _process
	if capture_mouse_on_ready and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Liga a costura de input (o mago chama no _ready). Sem ligacao a camera
## nao le Input nenhum: so responde a apply_look_delta()/modos/shake.
func bind_input(player_input: PlayerInput) -> void:
	_input = player_input

func _unhandled_input(event: InputEvent) -> void:
	# Captura/pause sao apresentacao da camera; gameplay le do PlayerInput.
	if event.is_action_pressed(&"pause_menu"):
		if DisplayServer.get_name() != "headless":
			var is_captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_captured else Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_input.gate.skip_click(_input)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_read_look_input(delta)
	_follow_flight_heading(delta)
	_smooth_look(delta)
	_smooth_framing(delta)
	_compose_camera(delta)

func _read_look_input(delta: float) -> void:
	if _input == null:
		return
	var damp: float = 0.35 if _mode == Mode.TUMBLE else 1.0
	var mouse_px: Vector2 = _input.consume_mouse_look()
	if mouse_px.length_squared() > 0.0:
		_look_idle_sec = 0.0
		queue_look_delta(-mouse_px.x * mouse_sensitivity * damp,
			-mouse_px.y * mouse_sensitivity * damp)
	var stick: Vector2 = _input.look_vector
	if stick.length_squared() > 0.0:
		_look_idle_sec = 0.0
		# Curva extra no stick direito: centro fino p/ mira, borda rapida.
		var shaped: Vector2 = stick.normalized() * pow(stick.length(), 1.5)
		queue_look_delta(-shaped.x * gamepad_sensitivity * delta * damp,
			-shaped.y * gamepad_sensitivity * delta * damp)

## Olhar humano: move so o alvo; _smooth_look persegue com curva.
func queue_look_delta(delta_yaw: float, delta_pitch: float) -> void:
	_target_yaw = wrapf(_target_yaw + delta_yaw, -PI, PI)
	_target_pitch = clampf(_target_pitch + delta_pitch,
		deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))

## Recentraliza atras do heading (yaw local 0 = atras da frente -Z da
## vassoura; chamado ao embarcar, senao o olhar residual vira voo de
## costas). Suave: so move o alvo, _smooth_look persegue.
func recenter_to_heading() -> void:
	_target_yaw = _rest_view().x
	_target_pitch = _rest_view().y
	_look_idle_sec = 99.0

func _is_flying() -> bool: return _mode in [Mode.FLIGHT, Mode.CRANE]
func _rest_view() -> Vector2: return CRANE_VIEW if _mode == Mode.CRANE else FLIGHT_VIEW

## Em voo sem olhar manual por >1s, o alvo desliza p/ tras do heading.
func _follow_flight_heading(delta: float) -> void:
	_look_idle_sec += delta
	if not _is_flying() or _inspect_zoom or _look_idle_sec < 1.0:
		return
	_target_yaw = lerp_angle(_target_yaw, _rest_view().x, 1.0 - exp(-0.9 * delta))

## Snap imediato (demo/teste/teleporte): alvo e camera juntos, com clamp.
func apply_look_delta(delta_yaw: float, delta_pitch: float) -> void:
	queue_look_delta(delta_yaw, delta_pitch)
	_yaw = _target_yaw
	_pitch = _target_pitch
	_apply_rotation()

func _smooth_look(delta: float) -> void:
	var weight: float = 1.0 - exp(-look_smoothing * LOOK_WEIGHT.get(_mode, 1.0) * delta)
	_yaw = lerp_angle(_yaw, _target_yaw, weight)
	_pitch = lerpf(_pitch, _target_pitch, weight)
	_apply_rotation()

func _apply_rotation() -> void:
	rotation.y = _yaw
	if _spring_arm != null: _spring_arm.rotation.x = _pitch

func set_mode(mode: Mode) -> void:
	var is_new_view: bool = mode != _mode and (mode == Mode.CRANE or _mode == Mode.CRANE)
	_mode = mode
	if is_new_view and _is_flying(): recenter_to_heading()
func get_mode() -> Mode: return _mode

## 0 = parado, 1 = a vassoura mais rapida no turbo: escala FOV/comprimento do modo FLIGHT.
func set_flight_speed_factor(factor: float) -> void:
	_flight_speed_factor = clampf(factor, 0.0, 1.0)

func set_inspect_zoom(enabled: bool) -> void: _inspect_zoom = enabled

## Alvos de enquadramento por modo: [comprimento, fov, ombro].
func framing_targets() -> Vector3:
	if _inspect_zoom:
		return Vector3(inspect_length, base_fov - 14.0, shoulder_offset * 1.3)
	match _mode:
		Mode.SPRINT:
			return Vector3(default_length + 0.45, base_fov + 6.0, shoulder_offset)
		Mode.FLIGHT:
			return Vector3(default_length + 1.5 + 0.7 * _flight_speed_factor,
				base_fov + 4.0 + 8.0 * _flight_speed_factor, shoulder_offset * 0.5)
		Mode.CRANE:
			return Vector3(default_length + 2.6, base_fov + 4.0, 0.0)
		Mode.TUMBLE:
			return Vector3(default_length + 1.1, base_fov - 5.0, shoulder_offset * 0.4)
		_:
			return Vector3(default_length, base_fov, shoulder_offset)

func _smooth_framing(delta: float) -> void:
	if _spring_arm == null or _camera == null:
		return
	var targets: Vector3 = framing_targets()
	var weight: float = 1.0 - exp(-mode_smoothing * delta)
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, targets.x, weight)
	# FOV do modo suaviza no ALVO interno; quem escreve na camera e o
	# _compose_camera (alvo + juice), nunca dois escritores no fov.
	_framing_fov = lerpf(_framing_fov, targets.y, weight)
	var shoulder: Vector3 = Vector3(targets.z, INSPECT_RISE_M if _inspect_zoom else 0.0, 0.0)
	_spring_arm.position = _spring_arm.position.lerp(shoulder, weight)

## Registra o contribuinte de juice (CameraJuice.bind descobre o rig).
## Um contribuinte por vez: o novo substitui o anterior.
func register_juice(juice: Node) -> void: _juice = juice
func unregister_juice(juice: Node) -> void:
	if _juice == juice: _juice = null
func get_juice_contributor() -> Node: return _juice

## Acumula trauma de shake (0..1), proporcional ao impacto (VfxTuningData.trauma_of).
## Com juice ligado o trauma vive nele (pool unico); sem juice, fallback
## interno — nos dois casos quem escreve na camera e o compose abaixo.
func add_shake(amount: float) -> void:
	if _juice != null and is_instance_valid(_juice):
		_juice.call(&"add_shake", amount)
	else:
		_trauma = clampf(_trauma + amount, 0.0, 1.0)

func get_shake_trauma() -> float:
	if _juice != null and is_instance_valid(_juice):
		return float(_juice.call(&"get_trauma"))
	return _trauma

## UNICO escritor de position/fov/h_offset/v_offset/rotation.z da Camera3D:
## alvo de enquadramento do modo + contribuicao do juice por cima.
func _compose_camera(delta: float) -> void:
	if _camera == null:
		return
	var extra: Vector4 = Vector4.ZERO
	if _juice != null and is_instance_valid(_juice):
		var sampled: Variant = _juice.call(&"sample_juice", delta)
		if sampled is Vector4: extra = sampled
	else:
		_trauma = maxf(0.0, _trauma - delta * 1.6)
		_shake_time += delta * 34.0
		var amp: float = _trauma * _trauma  # quadratico: shake pequeno some
		extra = Vector4(amp * 0.14 * sin(_shake_time * 1.13),
				amp * 0.11 * sin(_shake_time * 1.71 + 1.3),
				amp * 0.035 * sin(_shake_time * 0.87 + 2.1), 0.0)
	_camera.position = CameraBoom.camera_spot(_spring_arm, _is_flying())
	_camera.h_offset = extra.x
	_camera.v_offset = extra.y
	_camera.rotation.z = extra.z
	_camera.fov = clampf(_framing_fov + extra.w, 35.0, 115.0)

func get_yaw() -> float: return _yaw
func get_pitch() -> float: return _pitch
func get_target_yaw() -> float: return _target_yaw

func get_aim_basis() -> Basis:
	return _camera.global_basis if _camera != null else global_basis

func get_forward_flat() -> Vector3:
	var forward: Vector3 = -global_basis.z * Vector3(1.0, 0.0, 1.0)
	return Vector3.FORWARD if forward.length_squared() < 0.0001 else forward.normalized()
