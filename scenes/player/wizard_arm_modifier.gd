class_name WizardArmModifier
extends SkeletonModifier3D
## Camada aditiva de vida dos bracos (reescrita, design mantido):
## cotovelo flexionado pulsante EM FASE com o passo, lag/follow-through
## por springs (aceleracao local + yaw), maos com atraso extra, firmeza
## +tremor+bob ao carregar, braco livre compensando, vivo no ar, contido
## sentado (pose ja segura o cabo: soma pequena), solto no tombo.
## Graus nos eixos do modelo (frente -Z; X+ p/ frente; Z+ p/ fora no
## direito, espelhado no esquerdo).
## FASE: do clip real via feed (WizardAnimator.gait_phase; sin(fase) =
## swing da coxa direita, cotovelo direito maximo em sin=-1, igual a
## chave do forearm). Sem animator: tabela WizardAnimations.stride_freq_hz.
## RELOGIO: get_process_delta_time clampado, igual aos irmaos (sem
## relogio de parede). SAIDA LIMITADA: lag/mao em arm_output_max_deg,
## cotovelo em [3,5, arm_elbow_max_deg], velocidade zerada no teto.

const BONE_NAMES: Array[String] = ["upper_arm_r", "forearm_r", "hand_r",
	"upper_arm_l", "forearm_l", "hand_l"]
const SIDE_SIGN: Array[float] = [1.0, -1.0]  # 0 = direito, 1 = esquerdo
const SWING_SIGN: Array[float] = [-1.0, 1.0]  # pulso contralateral ao passo
const WALK_MIN_SPEED: float = 0.4

class ArmState:
	var firm: float = 0.0
	var lag_pitch: float = 0.0; var lag_pitch_vel: float = 0.0
	var lag_roll: float = 0.0; var lag_roll_vel: float = 0.0
	var hand_pitch: float = 0.0; var hand_pitch_vel: float = 0.0
	var hand_roll: float = 0.0; var hand_roll_vel: float = 0.0
	var prev_elbow: float = 0.0

var _data: WizardLifeData = null
var _skeleton: Skeleton3D = null
var _phase_offset: float = 0.0
var _bone_idx: Array[int] = []
var _axes: Array[Vector3] = []  # 3 por osso, eixos do modelo no local
var _out_deg: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO,
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _arms: Array[ArmState] = [ArmState.new(), ArmState.new()]
# Feed de movimento.
var _velocity: Vector3 = Vector3.ZERO
var _yaw_rate: float = 0.0; var _speed: float = 0.0; var _prev_feed_speed: float = 0.0
var _grounded: bool = true; var _seated: bool = false; var _tumbled: bool = false
var _hold_weight: int = 0; var _prev_feed_hold: int = 0; var _crouching: bool = false
# Simulacao.
var _time: float = 0.0
var _phase: float = 0.0  # fase do passo (rad), sincronizada ao clip
var _phase_locked: bool = false
var _accel_local: Vector3 = Vector3.ZERO
var _prev_vel_local: Vector3 = Vector3.ZERO
var _has_prev_vel: bool = false
var _yaw_smooth: float = 0.0
var _air_w: float = 0.0; var _seated_w: float = 0.0; var _tumble_w: float = 0.0

func setup(skeleton: Skeleton3D, data: WizardLifeData, phase_offset: float) -> void:
	_skeleton = skeleton if skeleton != null else get_skeleton()
	_data = data if data != null else WizardLifeData.new()
	_phase_offset = phase_offset
	reset()
	_bone_idx.clear()
	_axes.clear()
	if _skeleton == null:
		return
	for bone_name: String in BONE_NAMES:
		var idx: int = _skeleton.find_bone(bone_name)
		_bone_idx.append(idx)
		if idx < 0:
			_axes.append_array([Vector3.RIGHT, Vector3.UP, Vector3.BACK])
			continue
		var inv: Basis = _skeleton.get_bone_global_rest(idx).basis.inverse()
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			_axes.append((inv * axis).normalized())

## Respawn/teleporte/setup duplo: springs, fase e derivados zerados.
func reset() -> void:
	_arms = [ArmState.new(), ArmState.new()]
	_phase = 0.0; _phase_locked = false
	_accel_local = Vector3.ZERO; _prev_vel_local = Vector3.ZERO
	_has_prev_vel = false; _yaw_smooth = 0.0
	_air_w = 0.0; _seated_w = 0.0; _tumble_w = 0.0
	_prev_feed_speed = 0.0; _prev_feed_hold = 0

## `gait_phase` >= 0: fase real do clip (rad). `crouching` so alimenta o
## fallback de frequencia quando nao ha animator.
func feed_motion(velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool, gait_phase: float = -1.0,
		crouching: bool = false) -> void:
	_velocity = velocity; _yaw_rate = yaw_rate; _speed = speed
	_grounded = grounded; _seated = seated; _tumbled = tumbled
	_hold_weight = clampi(hold_weight, 0, 2); _crouching = crouching
	_phase_locked = gait_phase >= 0.0
	if _phase_locked:
		_phase = gait_phase
	elif grounded and _prev_feed_speed < WALK_MIN_SPEED and speed >= WALK_MIN_SPEED:
		_phase = 0.0  # clip de gait (re)comeca em 0; o pulso tambem
	_prev_feed_speed = speed
	_prev_feed_hold = _hold_weight

func _process_modification() -> void:
	if _skeleton == null or _data == null or _bone_idx.is_empty():
		return
	var delta: float = clampf(get_process_delta_time(), 0.0, 0.1)
	_step(delta if delta > 0.0 else 1.0 / 60.0)
	_apply()

func _step(delta: float) -> void:
	if delta <= 0.0 or _data == null:
		return
	_time += delta
	var t: float = _time + _phase_offset
	_update_accel(delta)
	_yaw_smooth = lerpf(_yaw_smooth, _yaw_rate, 1.0 - exp(-12.0 * delta))
	_air_w = _approach(_air_w, 1.0 if (not _grounded and not _seated and not _tumbled) else 0.0, 6.0, delta)
	_seated_w = _approach(_seated_w, 1.0 if _seated else 0.0, 5.0, delta)
	_tumble_w = _approach(_tumble_w, 1.0 if _tumbled else 0.0, 10.0, delta)
	var move_w: float = clampf((_speed - WALK_MIN_SPEED) / 4.5, 0.0, 1.0) \
		if _grounded else 0.0
	var run_w: float = clampf((_speed - 5.5) / 2.7, 0.0, 1.0) \
		if (_grounded and not _seated and not _tumbled) else 0.0
	if not _phase_locked and _grounded and not _seated \
			and _speed >= WALK_MIN_SPEED:
		_phase = fmod(_phase + TAU * WizardAnimations.stride_freq_hz(
			_speed, _hold_weight, _crouching) * delta, TAU)
	var global_w: float = (1.0 - 0.92 * _tumble_w) * influence
	for side: int in 2:
		_step_arm(side, delta, t, move_w, run_w, global_w)

## Aceleracao local (enxerga strafe/knockback); ataque rapido e
## decaimento lento: a parada empurra ~0,2 s e overshoota na volta.
func _update_accel(delta: float) -> void:
	var vel_local: Vector3 = _velocity
	if _skeleton != null and _skeleton.is_inside_tree():
		vel_local = _skeleton.global_transform.basis.orthonormalized() \
			.inverse() * _velocity
	if not _has_prev_vel:
		_prev_vel_local = vel_local
		_has_prev_vel = true
	var raw: Vector3 = (vel_local - _prev_vel_local) / delta
	_prev_vel_local = vel_local
	raw = raw.clamp(Vector3(-28.0, -28.0, -28.0), Vector3(28.0, 28.0, 28.0))
	var rate: float = 40.0 if raw.length() > _accel_local.length() else 5.5
	_accel_local = _accel_local.lerp(raw, 1.0 - exp(-rate * delta))

func _step_arm(side: int, delta: float, t: float, move_w: float,
		run_w: float, global_w: float) -> void:
	var arm: ArmState = _arms[side]
	var firm_target: float = 0.0
	if _hold_weight == 2:
		firm_target = 1.0
	elif _hold_weight == 1 and side == 0:  # caixa leve na mao direita
		firm_target = 0.85
	firm_target = maxf(firm_target, 0.7 * _seated_w)
	arm.firm = _approach(arm.firm, firm_target, 8.0, delta)
	var firm: float = arm.firm
	var free_boost: float = 1.35 if (_hold_weight == 1 and side == 1) else 1.0
	var follow: float = _data.arm_follow_deg
	# Acelerar p/ frente (accel z<0): braco p/ tras; parar: p/ frente.
	var pitch_target: float = clampf(_accel_local.z * follow / 6.0,
		-follow * 1.8, follow * 1.8)
	pitch_target += _air_w * clampf(-_velocity.y * 1.6, -10.0, 16.0)
	pitch_target *= 1.0 - 0.75 * firm
	var roll_target: float = clampf(_yaw_smooth * follow / 2.5
		- _accel_local.x * 0.8, -follow * 1.5, follow * 1.5)
	roll_target = roll_target * (1.0 - 0.7 * firm) \
		+ SIDE_SIGN[side] * 16.0 * _air_w
	# Damping 0,58x: subamortecido p/ follow-through passar do zero.
	var k: float = _data.arm_lag_stiffness * (1.0 + 2.2 * firm)
	var c: float = _data.arm_lag_damping * 0.58 * (1.0 + 1.6 * firm)
	var cap: float = _data.arm_output_max_deg
	var sp: Vector2 = _spring(arm.lag_pitch, arm.lag_pitch_vel, pitch_target, k, c, delta, cap)
	arm.lag_pitch = sp.x; arm.lag_pitch_vel = sp.y
	var sr: Vector2 = _spring(arm.lag_roll, arm.lag_roll_vel, roll_target, k, c, delta, cap)
	arm.lag_roll = sr.x; arm.lag_roll_vel = sr.y
	var elbow: float = _elbow_deg(side, t, move_w, run_w, firm, free_boost)
	var elbow_rate: float = (elbow - arm.prev_elbow) / delta
	arm.prev_elbow = elbow
	var tremor_w: float = 1.0 if _hold_weight == 2 else (
		0.35 if _hold_weight == 1 and side == 0 else 0.0)
	var tremor: float = _data.heavy_tremor_deg * tremor_w * (0.6 + 0.4 * move_w) \
		* sin(TAU * _data.heavy_tremor_hz * t + float(side) * 1.7)
	var bob: float = _data.carry_bob_deg * firm * move_w * sin(2.0 * _phase - 0.6)
	elbow = clampf(elbow + tremor + 0.4 * bob, 3.5, _data.arm_elbow_max_deg)
	var hand_k: float = _data.arm_lag_stiffness * 0.55 * (1.0 + 1.8 * firm)
	var hand_c: float = _data.arm_lag_damping * 0.7 * (1.0 + 1.4 * firm)
	var hand_cap: float = _data.hand_lag_deg * 2.0
	var hand_target: float = clampf(-arm.lag_pitch_vel * 0.10 - elbow_rate * 0.05,
		-_data.hand_lag_deg * 1.7, _data.hand_lag_deg * 1.7) * (1.0 - 0.6 * firm)
	var sh: Vector2 = _spring(arm.hand_pitch, arm.hand_pitch_vel, hand_target,
		hand_k, hand_c, delta, hand_cap)
	arm.hand_pitch = sh.x; arm.hand_pitch_vel = sh.y
	var hand_roll_target: float = clampf(-arm.lag_roll_vel * 0.10,
		-_data.hand_lag_deg, _data.hand_lag_deg) * (1.0 - 0.6 * firm)
	var shr: Vector2 = _spring(arm.hand_roll, arm.hand_roll_vel, hand_roll_target,
		hand_k, hand_c, delta, hand_cap)
	arm.hand_roll = shr.x; arm.hand_roll_vel = shr.y
	var micro: float = _data.idle_arm_micro_deg * 0.65 * (1.0 - move_w)
	var swing_extra: float = SWING_SIGN[side] * sin(_phase) * follow * 0.5 \
		* move_w * (1.0 - firm) * free_boost
	var upper_pitch: float = arm.lag_pitch + swing_extra + bob + 0.6 * tremor
	upper_pitch += _data.arm_seated_pitch_deg * _seated_w \
		+ 1.2 * _seated_w * sin(t * 1.3 + float(side) * 1.9)
	upper_pitch += micro * sin(t * 0.8 + float(side) * PI)
	var upper_roll: float = arm.lag_roll - SIDE_SIGN[side] * 3.0 * _seated_w
	upper_roll += SIDE_SIGN[side] * micro * 0.9 * sin(t * 0.7 + float(side) * 2.6)
	var upper_yaw: float = clampf(-_yaw_smooth * 2.0, -6.0, 6.0) * (1.0 - firm)
	var grip: float = 6.0 * (1.0 - firm) + 8.0 * firm + 4.0 * _seated_w
	var base: int = side * 3
	_out_deg[base] = Vector3(upper_pitch, upper_yaw, upper_roll) * global_w
	_out_deg[base + 1] = Vector3(elbow, 0.0, 0.0) * global_w
	_out_deg[base + 2] = Vector3(arm.hand_pitch + grip, 0.0, arm.hand_roll) * global_w

## Cotovelo: base menor parado (keyframe ja autora 8 graus), pulso em fase.
func _elbow_deg(side: int, t: float, move_w: float, run_w: float,
		firm: float, free_boost: float) -> float:
	var pulse: float = maxf(0.0, SWING_SIGN[side] * sin(_phase))
	var base_factor: float = lerpf(0.45, 1.0, move_w)
	var elbow: float = _data.arm_elbow_base_deg * base_factor \
		* (1.0 + 0.65 * run_w) * (1.0 - 0.55 * firm)
	elbow += _data.arm_elbow_swing_deg * (0.25 + 0.75 * move_w) \
		* (1.0 - 0.82 * firm) * free_boost * pulse
	elbow += 7.0 * _air_w + _data.arm_seated_elbow_deg * _seated_w
	elbow += (1.0 - move_w) * _data.idle_arm_micro_deg * 0.9 \
		* sin(t * 0.9 + float(side) * 2.1)
	return elbow

func _apply() -> void:
	for i: int in BONE_NAMES.size():
		var idx: int = _bone_idx[i]
		var deg: Vector3 = _out_deg[i]
		if idx < 0 or deg.is_zero_approx():
			continue
		var delta_q: Quaternion = Quaternion(_axes[i * 3], deg_to_rad(deg.x)) \
			* Quaternion(_axes[i * 3 + 1], deg_to_rad(deg.y)) \
			* Quaternion(_axes[i * 3 + 2], deg_to_rad(deg.z))
		_skeleton.set_bone_pose_rotation(idx,
			_skeleton.get_bone_pose_rotation(idx) * delta_q)

## Spring escalar com teto de saida. Retorna Vector2(angulo, velocidade).
func _spring(angle: float, vel: float, target: float, stiffness: float,
		damping: float, delta: float, cap: float) -> Vector2:
	var new_vel: float = vel + (stiffness * (target - angle) - damping * vel) * delta
	var new_angle: float = angle + new_vel * delta
	if new_angle > cap or new_angle < -cap:
		new_angle = clampf(new_angle, -cap, cap)
		if signf(new_vel) == signf(new_angle):
			new_vel = 0.0
	return Vector2(new_angle, new_vel)

func _approach(value: float, target: float, rate: float, delta: float) -> float:
	return lerpf(value, target, 1.0 - exp(-rate * delta))
