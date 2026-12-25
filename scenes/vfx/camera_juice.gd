class_name CameraJuice
extends Node
## Contribuinte de shake/FOV — DONO UNICO da Camera3D e o rig
## (ThirdPersonCamera): ele compoe o alvo de enquadramento (modo/
## velocidade) e SOMA esta contribuicao por cima, escrevendo fov/
## h_offset/v_offset/rotation.z uma vez por frame. O juice nunca
## escreve na camera quando ha rig (bind descobre o rig ancestral e se
## registra via register_juice); sem rig (camera avulsa de teste/cutscene)
## ele vira o unico escritor, com o FOV base capturado no bind.
##
## API: add_shake(trauma) / set_shake_scale(s) / kick_fov(graus) /
## set_fov_boost(graus sustentado) / bind(camera) / unbind() /
## sample_juice(delta) -> Vector4(h, v, roll_rad, fov_extra) p/ o rig /
## is_rig_owned() / signal shake_finished. Tuning: VfxTuningData.

signal shake_finished

const DEFAULT_TUNING: VfxTuningData = preload("res://data/vfx/vfx_tuning.tres")

@export var tuning: VfxTuningData
@export var shake_scale: float = 1.0

var _shake_enabled: bool = true

var _camera: Camera3D = null
var _rig: Node = null  # dono unico quando presente (duck-typed)
var _base_fov: float = 75.0  # so p/ camera avulsa, sem rig
var _trauma: float = 0.0
var _time: float = 0.0
var _fov_kick: float = 0.0
var _fov_boost_target: float = 0.0
var _fov_extra: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	if tuning == null:
		tuning = DEFAULT_TUNING
	_shake_enabled = AccessibilitySettings.is_camera_shake_enabled()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0
	_noise.seed = 20261223
	var parent_camera: Camera3D = get_parent() as Camera3D
	if parent_camera != null:
		bind(parent_camera)
	if _rig != null:
		set_process(false)  # quem amostra e o rig, no _process dele


func _exit_tree() -> void:
	unbind()


## Liga numa camera: se ela vive sob um rig (ancestral com
## register_juice), o rig e o dono e o juice so contribui; senao o
## juice assume como unico escritor sobre o FOV base atual.
func bind(camera: Camera3D) -> void:
	unbind()
	_camera = camera
	if _camera == null:
		return
	_base_fov = _camera.fov
	_rig = _find_rig(_camera)
	if _rig != null:
		_rig.call(&"register_juice", self)
		set_process(false)
	else:
		_update_processing()


## Desliga: com rig, so se desregistra (o rig zera os offsets no
## proximo compose); avulso, restaura offsets/FOV que ele mesmo pos.
func unbind() -> void:
	if _rig != null and is_instance_valid(_rig):
		_rig.call(&"unregister_juice", self)
	elif _camera != null and is_instance_valid(_camera):
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		_camera.rotation.z = 0.0
		_camera.fov = _base_fov
	_camera = null
	_rig = null
	_trauma = 0.0
	_fov_kick = 0.0
	_fov_boost_target = 0.0
	_fov_extra = 0.0
	set_process(false)


func is_bound() -> bool:
	return _camera != null


## True quando o rig e o dono unico e este juice so soma sobre o alvo.
func is_rig_owned() -> bool:
	return _rig != null


func _find_rig(camera: Camera3D) -> Node:
	var node: Node = camera.get_parent()
	while node != null:
		if node.has_method(&"register_juice"):
			return node
		node = node.get_parent()
	return null


## Soma trauma (0..1, saturado). Shake ~ trauma^2: leve no toque,
## forte na pancada. Chamadas repetidas acumulam ate o teto.
func add_shake(trauma: float) -> void:
	if not _shake_enabled:
		return
	_trauma = clampf(_trauma + maxf(trauma, 0.0), 0.0, 1.0)
	_update_processing()


func is_shake_enabled() -> bool:
	return _shake_enabled


func set_shake_enabled(enabled: bool) -> void:
	_shake_enabled = enabled
	if not enabled:
		_trauma = 0.0
		if _rig == null and _camera != null and is_instance_valid(_camera):
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0
			_camera.rotation.z = 0.0
	_update_processing()


func get_trauma() -> float:
	return _trauma


func set_shake_scale(scale: float) -> void:
	shake_scale = clampf(scale, 0.0, 1.5)


## Pulso de FOV (graus, pode ser negativo p/ "soco" de impacto).
func kick_fov(degrees: float) -> void:
	_fov_kick = clampf(_fov_kick + degrees,
			-tuning.fov_max_extra_deg, tuning.fov_max_extra_deg)
	_update_processing()


## FOV extra sustentado enquanto durar a condicao (turbo, queda...).
func set_fov_boost(degrees: float) -> void:
	_fov_boost_target = clampf(degrees, 0.0, tuning.fov_max_extra_deg)
	_update_processing()


func get_fov_extra() -> float:
	return _fov_extra


## Avanca trauma/FOV e devolve a contribuicao deste frame:
## Vector4(h_offset, v_offset, roll_rad, fov_extra_graus). O rig soma
## sobre o alvo dele e escreve na camera; NAO chamar 2x por frame.
func sample_juice(delta: float) -> Vector4:
	_time += delta
	var offsets: Vector3 = Vector3.ZERO
	if _shake_enabled and _trauma > 0.0:
		var strength: float = _trauma * _trauma * shake_scale
		var t: float = _time * tuning.shake_frequency_hz
		offsets.x = _noise.get_noise_2d(t, 0.0) \
				* tuning.shake_max_offset * strength
		offsets.y = _noise.get_noise_2d(0.0, t) \
				* tuning.shake_max_offset * strength
		offsets.z = deg_to_rad(_noise.get_noise_2d(t, t) \
				* tuning.shake_max_roll_deg * strength)
		_trauma = maxf(_trauma - tuning.shake_decay_per_sec * delta, 0.0)
		if _trauma <= 0.0:
			shake_finished.emit()
	_fov_kick = move_toward(_fov_kick, 0.0, delta * 26.0)
	var target: float = clampf(_fov_boost_target + _fov_kick,
			-tuning.fov_max_extra_deg, tuning.fov_max_extra_deg)
	var weight: float = clampf(tuning.fov_smooth_speed * delta, 0.0, 1.0)
	_fov_extra = lerpf(_fov_extra, target, weight)
	if absf(_fov_extra - target) < 0.01:
		_fov_extra = target
	return Vector4(offsets.x, offsets.y, offsets.z, _fov_extra)


func _update_processing() -> void:
	# Com rig dono, o _process do juice fica desligado: o rig amostra.
	var active: bool = _rig == null and _camera != null and (_trauma > 0.0
			or absf(_fov_kick) > 0.01 or absf(_fov_boost_target) > 0.01
			or absf(_fov_extra) > 0.01)
	set_process(active)


## So camera avulsa (sem rig): aqui o juice e o unico escritor.
func _process(delta: float) -> void:
	if _rig != null:
		set_process(false)
		return
	if _camera == null or not is_instance_valid(_camera):
		_camera = null
		set_process(false)
		return
	var sample: Vector4 = sample_juice(delta)
	_camera.h_offset = sample.x
	_camera.v_offset = sample.y
	_camera.rotation.z = sample.z
	_camera.fov = _base_fov + sample.w
	_update_processing()
