class_name WizardSecondaryModifier
extends SkeletonModifier3D
## Movimento secundario aditivo do mago: ponta do chapeu + estrela pendurada
## (mesh 100% HatBone, alavanca ~0,8 m a partir da cabeca) e barba
## (100% BeardBone) balancam com atraso e overshoot; barra do manto/bolsa
## nao tem osso proprio, entao o lag entra contido via spine + roll do hips.
##
## Springs angulares subamortecidos (pitch+roll, em graus nos eixos do
## modelo, frente -Z) dirigidos por aceleracao do corpo, yaw_rate, vento
## relativo e bob da marcha. X+ = ponta do chapeu p/ tras e ponta da barba
## p/ frente; Z+ = ponta do chapeu p/ esquerda e ponta da barba p/ direita.
## Camada aditiva: soma delta sobre a pose que a animacao ja escreveu.
## Convencao do feed: yaw_rate positivo = virando p/ esquerda (rotation.y+).

const BONE_NAMES: Array[String] = ["HatBone", "BeardBone", "spine", "hips"]
const HAT: int = 0
const BEARD: int = 1
const SPINE: int = 2
const HIPS: int = 3
# Fallbacks caso setup receba data null (espelham os defaults esperados).
const FALLBACK_HAT_STIFFNESS: float = 95.0
const FALLBACK_HAT_DAMPING: float = 7.5
const FALLBACK_HAT_ACCEL_GAIN: float = 1.15
const FALLBACK_HAT_YAW_GAIN: float = 4.5
const FALLBACK_HAT_MAX: float = 26.0
const FALLBACK_BEARD_STIFFNESS: float = 70.0
const FALLBACK_BEARD_DAMPING: float = 6.5
const FALLBACK_BEARD_ACCEL_GAIN: float = 0.95
const FALLBACK_BEARD_YAW_GAIN: float = 3.5
const FALLBACK_BEARD_MAX: float = 20.0
const FALLBACK_ROBE_LAG: float = 1.6
const FALLBACK_IDLE_SWAY: float = 1.4
# Ganhos internos sem export: vento, vertical, marcha e spring do manto.
const HAT_WIND_GAIN: float = 0.55  # graus por m/s de vento frontal
const BEARD_WIND_GAIN: float = 0.85
const HAT_VERT_GAIN: float = 0.7  # graus por m/s de queda (vy negativo)
const BEARD_VERT_GAIN: float = 1.1
const GAIT_HAT_AMP: float = 2.2  # bob por passo, com atraso de fase
const GAIT_BEARD_AMP: float = 3.2
const ROBE_STIFFNESS: float = 70.0
const ROBE_DAMPING: float = 7.0
const ACCEL_CLAMP: float = 30.0  # m/s2 por eixo; pouso/teleporte nao explode
const ACCEL_SMOOTH_RATE: float = 16.0
const MAX_SUBSTEP: float = 1.0 / 120.0

var _skeleton: Skeleton3D = null
var _data: WizardLifeData = null
var _phase_offset: float = 0.0
var _bone_idx: Array[int] = [-1, -1, -1, -1]
var _axis_x: Array[Vector3] = [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT]
var _axis_z: Array[Vector3] = [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]
# Estado dos springs: Vector2(pitch, roll) em graus e graus/s.
var _hat_ang: Vector2 = Vector2.ZERO
var _hat_vel: Vector2 = Vector2.ZERO
var _beard_ang: Vector2 = Vector2.ZERO
var _beard_vel: Vector2 = Vector2.ZERO
var _robe_ang: Vector2 = Vector2.ZERO
var _robe_vel: Vector2 = Vector2.ZERO
var _hat_target: Vector2 = Vector2.ZERO
var _beard_target: Vector2 = Vector2.ZERO
var _robe_target: Vector2 = Vector2.ZERO
# Feed de movimento (mundo) e derivados locais suavizados.
var _velocity: Vector3 = Vector3.ZERO
var _prev_velocity: Vector3 = Vector3.ZERO
var _has_prev_velocity: bool = false
var _accel_local: Vector3 = Vector3.ZERO
var _vel_local: Vector3 = Vector3.ZERO
var _yaw_rate: float = 0.0
var _speed: float = 0.0
var _grounded: bool = true
var _hold_weight: int = 0
var _seated: bool = false
var _tumbled: bool = false
var _time: float = 0.0
var _gait_phase: float = 0.0

func setup(skeleton: Skeleton3D, data: WizardLifeData, phase_offset: float) -> void:
	_skeleton = skeleton
	_data = data
	_phase_offset = phase_offset
	_gait_phase = phase_offset
	if _skeleton == null:
		return
	for slot: int in BONE_NAMES.size():
		var idx: int = _skeleton.find_bone(BONE_NAMES[slot])
		_bone_idx[slot] = idx
		if idx < 0:
			continue
		var global_basis: Basis = _skeleton.get_bone_global_rest(idx).basis
		_axis_x[slot] = (global_basis.inverse() * Vector3.RIGHT).normalized()
		_axis_z[slot] = (global_basis.inverse() * Vector3.BACK).normalized()

func feed_motion(velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool) -> void:
	_velocity = velocity
	if not _has_prev_velocity:
		_prev_velocity = velocity
		_has_prev_velocity = true
	_yaw_rate = yaw_rate
	_speed = speed
	_grounded = grounded
	_hold_weight = hold_weight
	_seated = seated
	_tumbled = tumbled

func _process_modification() -> void:
	# Godot 4.7: o virtual nao recebe delta; usa o delta de processo.
	var delta: float = get_process_delta_time()
	_advance(delta if delta > 0.0 else 1.0 / 60.0)

func _advance(delta: float) -> void:
	if _skeleton == null:
		var parent_skeleton: Skeleton3D = get_skeleton()
		if parent_skeleton == null:
			return
		setup(parent_skeleton, _data, _phase_offset)
	if delta <= 0.0:
		return
	var frame_delta: float = minf(delta, 0.1)
	_update_drive(frame_delta)
	var steps: int = clampi(int(ceil(frame_delta / MAX_SUBSTEP)), 1, 12)
	var step: float = frame_delta / float(steps)
	for i: int in steps:
		_time += step
		_advance_gait(step)
		_compute_targets()
		_hat_vel = _integrate(_hat_ang, _hat_vel, _hat_target,
			_hat_stiffness(), _hat_damping(), step)
		_hat_ang += _hat_vel * step
		_beard_vel = _integrate(_beard_ang, _beard_vel, _beard_target,
			_beard_stiffness(), _beard_damping(), step)
		_beard_ang += _beard_vel * step
		_robe_vel = _integrate(_robe_ang, _robe_vel, _robe_target,
			ROBE_STIFFNESS, ROBE_DAMPING, step)
		_robe_ang += _robe_vel * step
	_apply(HAT, _hat_ang)
	_apply(BEARD, _beard_ang)
	if _robe_lag() > 0.01:
		_apply(SPINE, Vector2(_robe_ang.x, _robe_ang.y * 0.6))
		_apply(HIPS, Vector2(0.0, _robe_ang.y * 0.5))

func _update_drive(delta: float) -> void:
	# Aceleracao derivada do feed, p/ espaco local do skeleton, suavizada.
	var basis_inv: Basis = _skeleton.global_transform.basis.orthonormalized().inverse()
	_vel_local = basis_inv * _velocity
	var raw_accel: Vector3 = (_velocity - _prev_velocity) / delta
	_prev_velocity = _velocity
	raw_accel.x = clampf(raw_accel.x, -ACCEL_CLAMP, ACCEL_CLAMP)
	raw_accel.y = clampf(raw_accel.y, -ACCEL_CLAMP, ACCEL_CLAMP)
	raw_accel.z = clampf(raw_accel.z, -ACCEL_CLAMP, ACCEL_CLAMP)
	var weight: float = 1.0 - exp(-delta * ACCEL_SMOOTH_RATE)
	_accel_local = _accel_local.lerp(basis_inv * raw_accel, weight)

func _advance_gait(delta: float) -> void:
	if _grounded and not _seated and not _tumbled and _speed > 0.3:
		var bob_hz: float = clampf(_speed / 0.9, 0.0, 3.2)
		_gait_phase += delta * TAU * bob_hz

func _compute_targets() -> void:
	var accel: Vector3 = _accel_local
	var forward_speed: float = -_vel_local.z
	var wind_factor: float = 1.0 if _seated else (0.7 if not _grounded else 0.25)
	var wind: float = clampf(forward_speed, -4.0, 16.0) * wind_factor
	var fall_speed: float = clampf(-_velocity.y, -6.0, 8.0)
	var ay: float = clampf(accel.y, -12.0, 25.0)
	var rising: bool = _velocity.y > 1.0
	# Vertical: queda levanta chapeu/barba; pouso (ay alto, vy baixo) joga a
	# ponta p/ frente e a barba p/ frente; subida pressiona os dois p/ tras.
	var hat_vert: float = fall_speed * HAT_VERT_GAIN \
		+ ay * (0.32 if rising else -0.45)
	var beard_vert: float = fall_speed * BEARD_VERT_GAIN
	if ay < 0.0:
		beard_vert += -ay * 0.45
	elif rising:
		beard_vert -= ay * 0.25
	else:
		beard_vert += ay * 0.80
	# Sway idle continuo (estrela nunca 100% morta) + bob da marcha atrasado.
	var idle_scale: float = clampf(1.0 - _speed / 4.0, 0.25, 1.0)
	if _tumbled:
		idle_scale *= 0.3
	idle_scale *= 1.0 - 0.15 * float(clampi(_hold_weight, 0, 2))
	var sway: float = _idle_sway() * idle_scale
	var gait_weight: float = 0.0
	if _grounded and not _seated and not _tumbled:
		gait_weight = clampf(_speed / 5.0, 0.0, 1.0)
	var hat_pitch: float = -accel.z * _hat_accel_gain() + wind * HAT_WIND_GAIN \
		+ hat_vert + sway * sin(_time * 1.7 + _phase_offset) \
		+ GAIT_HAT_AMP * gait_weight * sin(_gait_phase - 0.5)
	var hat_roll: float = accel.x * _hat_accel_gain() \
		- _yaw_rate * _hat_yaw_gain() \
		+ sway * 0.7 * sin(_time * 1.13 + _phase_offset * 1.7)
	var beard_pitch: float = accel.z * _beard_accel_gain() \
		- wind * BEARD_WIND_GAIN + beard_vert \
		+ sway * 1.3 * sin(_time * 1.45 + _phase_offset + 1.3) \
		+ GAIT_BEARD_AMP * gait_weight * sin(_gait_phase - 1.1)
	var beard_roll: float = -accel.x * _beard_accel_gain() \
		+ _yaw_rate * _beard_yaw_gain() \
		+ sway * 0.9 * sin(_time * 1.31 + _phase_offset * 1.7 + 0.8)
	_hat_target = _clamp_angle(Vector2(hat_pitch, hat_roll), _hat_max())
	_beard_target = _clamp_angle(Vector2(beard_pitch, beard_roll), _beard_max())
	var robe_max: float = _robe_lag()
	_robe_target = Vector2(
		clampf(-accel.z * 0.30 + wind * 0.12, -robe_max, robe_max),
		clampf(accel.x * 0.30 - _yaw_rate * 1.2, -robe_max, robe_max))

func _integrate(ang: Vector2, vel: Vector2, target: Vector2,
		stiffness: float, damping: float, step: float) -> Vector2:
	# Semi-implicito subamortecido: overshoot visivel, assenta sem eternizar.
	return vel + ((target - ang) * stiffness - vel * damping) * step

func _clamp_angle(ang: Vector2, max_deg: float) -> Vector2:
	return Vector2(clampf(ang.x, -max_deg, max_deg),
		clampf(ang.y, -max_deg, max_deg))

func _apply(slot: int, ang_deg: Vector2) -> void:
	var idx: int = _bone_idx[slot]
	if idx < 0:
		return
	var delta_q: Quaternion = Quaternion(_axis_x[slot], deg_to_rad(ang_deg.x)) \
		* Quaternion(_axis_z[slot], deg_to_rad(ang_deg.y))
	_skeleton.set_bone_pose_rotation(idx,
		_skeleton.get_bone_pose_rotation(idx) * delta_q)

func _hat_stiffness() -> float: return _data.hat_spring_stiffness if _data != null else FALLBACK_HAT_STIFFNESS

func _hat_damping() -> float: return _data.hat_spring_damping if _data != null else FALLBACK_HAT_DAMPING

func _hat_accel_gain() -> float: return _data.hat_accel_gain_deg if _data != null else FALLBACK_HAT_ACCEL_GAIN

func _hat_yaw_gain() -> float: return _data.hat_yaw_gain_deg if _data != null else FALLBACK_HAT_YAW_GAIN

func _hat_max() -> float: return _data.hat_max_deg if _data != null else FALLBACK_HAT_MAX

func _beard_stiffness() -> float: return _data.beard_spring_stiffness if _data != null else FALLBACK_BEARD_STIFFNESS

func _beard_damping() -> float: return _data.beard_spring_damping if _data != null else FALLBACK_BEARD_DAMPING

func _beard_accel_gain() -> float: return _data.beard_accel_gain_deg if _data != null else FALLBACK_BEARD_ACCEL_GAIN

func _beard_yaw_gain() -> float: return _data.beard_yaw_gain_deg if _data != null else FALLBACK_BEARD_YAW_GAIN

func _beard_max() -> float: return _data.beard_max_deg if _data != null else FALLBACK_BEARD_MAX

func _robe_lag() -> float: return _data.robe_lag_deg if _data != null else FALLBACK_ROBE_LAG

func _idle_sway() -> float: return _data.secondary_idle_sway_deg if _data != null else FALLBACK_IDLE_SWAY
