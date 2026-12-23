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
## `hat_max_deg`/`beard_max_deg` limitam a SAIDA (overshoot incluso): o
## estado do spring e clampado e a velocidade p/ fora e zerada no teto.
## Bob da marcha em fase com o clip: feed traz gait_phase do animator;
## sem ele, avanca a 2x a frequencia do passo (tabela WizardAnimations).

const BONE_NAMES: Array[String] = ["HatBone", "BeardBone", "spine", "hips"]
const HAT: int = 0
const BEARD: int = 1
const SPINE: int = 2
const HIPS: int = 3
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
var _phase_locked: bool = false

func setup(skeleton: Skeleton3D, data: WizardLifeData, phase_offset: float) -> void:
	_skeleton = skeleton
	_data = data if data != null else WizardLifeData.new()
	_phase_offset = phase_offset
	reset()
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

## Respawn/teleporte/setup duplo: springs e derivados zerados.
func reset() -> void:
	_hat_ang = Vector2.ZERO; _hat_vel = Vector2.ZERO
	_beard_ang = Vector2.ZERO; _beard_vel = Vector2.ZERO
	_robe_ang = Vector2.ZERO; _robe_vel = Vector2.ZERO
	_hat_target = Vector2.ZERO; _beard_target = Vector2.ZERO; _robe_target = Vector2.ZERO
	_velocity = Vector3.ZERO; _prev_velocity = Vector3.ZERO
	_has_prev_velocity = false
	_accel_local = Vector3.ZERO; _vel_local = Vector3.ZERO
	_yaw_rate = 0.0; _speed = 0.0; _gait_phase = 0.0; _phase_locked = false

func feed_motion(velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool, gait_phase: float = -1.0) -> void:
	# Fase real do clip manda no bob (2 bobs por ciclo de marcha).
	_phase_locked = gait_phase >= 0.0
	if _phase_locked:
		_gait_phase = 2.0 * gait_phase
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
	if _data == null:
		_data = WizardLifeData.new()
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
		var hat: Array[Vector2] = _step_spring(_hat_ang, _hat_vel, _hat_target,
			_data.hat_spring_stiffness, _data.hat_spring_damping, step, _data.hat_max_deg)
		_hat_ang = hat[0]; _hat_vel = hat[1]
		var beard: Array[Vector2] = _step_spring(_beard_ang, _beard_vel, _beard_target,
			_data.beard_spring_stiffness, _data.beard_spring_damping, step, _data.beard_max_deg)
		_beard_ang = beard[0]; _beard_vel = beard[1]
		var robe: Array[Vector2] = _step_spring(_robe_ang, _robe_vel, _robe_target,
			_data.robe_spring_stiffness, _data.robe_spring_damping, step, _data.robe_lag_deg)
		_robe_ang = robe[0]; _robe_vel = robe[1]
	_apply(HAT, _hat_ang * influence)
	_apply(BEARD, _beard_ang * influence)
	if _data.robe_lag_deg > 0.01 and influence > 0.001:
		_apply(SPINE, Vector2(_robe_ang.x, _robe_ang.y * 0.6) * influence)
		_apply(HIPS, Vector2(0.0, _robe_ang.y * 0.5) * influence)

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
	if _phase_locked:
		return  # fase veio do clip; nao avanca por relogio proprio
	if _grounded and not _seated and not _tumbled and _speed > 0.3:
		_gait_phase += delta * TAU * 2.0 \
			* WizardAnimations.stride_freq_hz(_speed, _hold_weight)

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
	var hat_vert: float = fall_speed * _data.hat_vert_gain_deg \
		+ ay * (0.32 if rising else -0.45)
	var beard_vert: float = fall_speed * _data.beard_vert_gain_deg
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
	var sway: float = _data.secondary_idle_sway_deg * idle_scale
	var gait_weight: float = 0.0
	if _grounded and not _seated and not _tumbled:
		gait_weight = clampf(_speed / 5.0, 0.0, 1.0)
	var hat_pitch: float = -accel.z * _data.hat_accel_gain_deg + wind * _data.hat_wind_gain_deg \
		+ hat_vert + sway * sin(_time * 1.7 + _phase_offset) \
		+ _data.gait_hat_amp_deg * gait_weight * sin(_gait_phase - 0.5)
	var hat_roll: float = accel.x * _data.hat_accel_gain_deg \
		- _yaw_rate * _data.hat_yaw_gain_deg \
		+ sway * 0.7 * sin(_time * 1.13 + _phase_offset * 1.7)
	var beard_pitch: float = accel.z * _data.beard_accel_gain_deg \
		- wind * _data.beard_wind_gain_deg + beard_vert \
		+ sway * 1.3 * sin(_time * 1.45 + _phase_offset + 1.3) \
		+ _data.gait_beard_amp_deg * gait_weight * sin(_gait_phase - 1.1)
	var beard_roll: float = -accel.x * _data.beard_accel_gain_deg \
		+ _yaw_rate * _data.beard_yaw_gain_deg \
		+ sway * 0.9 * sin(_time * 1.31 + _phase_offset * 1.7 + 0.8)
	_hat_target = _clamp_angle(Vector2(hat_pitch, hat_roll), _data.hat_max_deg)
	_beard_target = _clamp_angle(Vector2(beard_pitch, beard_roll), _data.beard_max_deg)
	var robe_max: float = _data.robe_lag_deg
	_robe_target = Vector2(
		clampf(-accel.z * 0.30 + wind * 0.12, -robe_max, robe_max),
		clampf(accel.x * 0.30 - _yaw_rate * 1.2, -robe_max, robe_max))

## Spring semi-implicito subamortecido com teto de SAIDA: estado
## clampado por eixo em max_deg e velocidade p/ fora zerada no teto
## (overshoot existe abaixo do teto, nunca acima dele).
func _step_spring(ang: Vector2, vel: Vector2, target: Vector2,
		stiffness: float, damping: float, step: float, max_deg: float) -> Array[Vector2]:
	var new_vel: Vector2 = vel + ((target - ang) * stiffness - vel * damping) * step
	var new_ang: Vector2 = ang + new_vel * step
	var cap: float = maxf(max_deg, 0.0)
	if new_ang.x > cap or new_ang.x < -cap:
		new_ang.x = clampf(new_ang.x, -cap, cap)
		if signf(new_vel.x) == signf(new_ang.x):
			new_vel.x = 0.0
	if new_ang.y > cap or new_ang.y < -cap:
		new_ang.y = clampf(new_ang.y, -cap, cap)
		if signf(new_vel.y) == signf(new_ang.y):
			new_vel.y = 0.0
	return [new_ang, new_vel]

func _clamp_angle(ang: Vector2, max_deg: float) -> Vector2:
	return Vector2(clampf(ang.x, -max_deg, max_deg), clampf(ang.y, -max_deg, max_deg))

func _apply(slot: int, ang_deg: Vector2) -> void:
	var idx: int = _bone_idx[slot]
	if idx < 0:
		return
	var delta_q: Quaternion = Quaternion(_axis_x[slot], deg_to_rad(ang_deg.x)) \
		* Quaternion(_axis_z[slot], deg_to_rad(ang_deg.y))
	_skeleton.set_bone_pose_rotation(idx,
		_skeleton.get_bone_pose_rotation(idx) * delta_q)
