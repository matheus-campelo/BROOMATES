class_name WizardSecondaryModifier
extends SkeletonModifier3D
## Movimento secundario aditivo do mago: ponta do chapeu + estrela pendurada
## (mesh 100% HatBone, alavanca ~0,8 m a partir da cabeca) e barba
## (100% BeardBone) balancam com atraso e overshoot. O corpo inteiro se inclina
## p/ onde acelera (arranque, freada, curva) e passa do ponto ao voltar.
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
const MAX_SUBSTEP: float = 1.0 / 120.0
## The box in the hands and the broom under him do not lean with him: this much is what they forgive.
const LEAN_CARRYING: float = 0.3
const LEAN_SEATED: float = 0.13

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
var _lean_ang: Vector2 = Vector2.ZERO
var _lean_vel: Vector2 = Vector2.ZERO
var _hat_target: Vector2 = Vector2.ZERO
var _beard_target: Vector2 = Vector2.ZERO
var _lean_target: Vector2 = Vector2.ZERO
# Feed de movimento (mundo) e derivados locais suavizados.
var _velocity: Vector3 = Vector3.ZERO
var _accel: WizardFeedAccel = WizardFeedAccel.new(30.0, 16.0, 16.0)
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
	_lean_ang = Vector2.ZERO; _lean_vel = Vector2.ZERO
	_hat_target = Vector2.ZERO; _beard_target = Vector2.ZERO; _lean_target = Vector2.ZERO
	_accel.reset()
	_velocity = Vector3.ZERO; _vel_local = Vector3.ZERO
	_yaw_rate = 0.0; _speed = 0.0; _gait_phase = 0.0; _phase_locked = false

## `delta`: tempo desde o feed anterior.
func feed_motion(delta: float, velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool, gait_phase: float = -1.0) -> void:
	# Fase real do clip manda no bob (2 bobs por ciclo de marcha).
	_phase_locked = gait_phase >= 0.0
	if _phase_locked:
		_gait_phase = 2.0 * gait_phase
	_velocity = velocity
	if _skeleton != null:
		_accel.add(delta, velocity, _to_local())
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
	_vel_local = _to_local() * _velocity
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
		var lean: Array[Vector2] = _step_spring(_lean_ang, _lean_vel, _lean_target,
			_data.lean_spring_stiffness, _data.lean_spring_damping, step, _data.lean_max_deg)
		_lean_ang = lean[0]; _lean_vel = lean[1]
	_apply(HAT, _hat_ang * influence)
	_apply(BEARD, _beard_ang * influence)
	_apply_lean(_lean_ang * influence)

func _to_local() -> Basis:
	return _skeleton.global_transform.basis.orthonormalized().inverse()

func _advance_gait(delta: float) -> void:
	if _phase_locked:
		return  # fase veio do clip; nao avanca por relogio proprio
	if _grounded and not _seated and not _tumbled and _speed > 0.3:
		_gait_phase += delta * TAU * 2.0 \
			* WizardAnimations.stride_freq_hz(_speed, _hold_weight)

func _compute_targets() -> void:
	var accel: Vector3 = _accel.value()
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
	var lean_gain: float = _data.lean_gain_deg
	if _tumbled:
		lean_gain = 0.0
	elif _seated:
		lean_gain *= LEAN_SEATED
	elif _hold_weight > 0:
		lean_gain *= LEAN_CARRYING
	_lean_target = _clamp_angle(Vector2(accel.z, -accel.x) * lean_gain, _data.lean_max_deg)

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

## Half from the floor, so that the feet stay where they are, and half from the waist.
func _apply_lean(ang_deg: Vector2) -> void:
	if _bone_idx[HIPS] < 0:
		return
	var half: Vector2 = ang_deg * 0.5
	var tip: Basis = Basis.from_euler(Vector3(deg_to_rad(half.x), 0.0, deg_to_rad(half.y)))
	_skeleton.set_bone_global_pose(_bone_idx[HIPS],
		Transform3D(tip) * _skeleton.get_bone_global_pose(_bone_idx[HIPS]))
	_apply(SPINE, half)
