class_name WizardArmModifier
extends SkeletonModifier3D
## Camada aditiva de vida dos bracos (passe de vida do M0.5): cotovelo
## sempre flexionado e pulsante com o passo, lag/follow-through por
## springs angulares (aceleracao + yaw), maos com atraso extra, firmeza
## ao carregar (leve/pesado + tremor + bob), bracos vivos no ar,
## segurando sentado e soltos no tombo. Roda sobre as animacoes de
## `WizardAnimations` sem edita-las; o orquestrador adiciona este no
## como filho do Skeleton3D, chama `setup()` e alimenta `feed_motion()`
## a cada frame. Graus nos eixos do modelo (frente -Z; X+ membro p/
## frente; Z+ p/ fora no braco direito, espelhado no esquerdo).

const BONE_NAMES: Array[String] = ["upper_arm_r", "forearm_r", "hand_r",
	"upper_arm_l", "forearm_l", "hand_l"]
const SIDE_SIGN: Array[float] = [1.0, -1.0]  # indice 0 = direito, 1 = esquerdo
const SWING_SIGN: Array[float] = [-1.0, 1.0]  # swing contralateral da animacao
const WALK_MIN_SPEED: float = 0.4
const RUN_MIN_SPEED: float = 6.4

var _data: WizardLifeData = null
var _skeleton: Skeleton3D = null
var _phase_offset: float = 0.0
var _bone_idx: Array[int] = []
var _axis_x: Array[Vector3] = []; var _axis_y: Array[Vector3] = []
var _axis_z: Array[Vector3] = []
var _out_deg: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO,
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]

# Estado alimentado por feed_motion().
var _velocity: Vector3 = Vector3.ZERO
var _yaw_rate: float = 0.0; var _speed: float = 0.0; var _prev_feed_speed: float = 0.0
var _grounded: bool = true; var _seated: bool = false; var _tumbled: bool = false
var _hold_weight: int = 0; var _prev_feed_hold: int = 0

# Estado interno da simulacao.
var _time: float = 0.0; var _phase: float = 0.0  # fase do passo (rad), sync c/ a animacao
var _prev_speed: float = 0.0; var _accel: float = 0.0  # aceleracao p/ frente suavizada
var _yaw_smooth: float = 0.0; var _last_tick_usec: int = 0
var _air_w: float = 0.0; var _seated_w: float = 0.0; var _tumble_w: float = 0.0
var _firm: Array[float] = [0.0, 0.0]  # 0 livre, 1 firme (carregando)
var _lag_pitch: Array[float] = [0.0, 0.0]; var _lag_pitch_vel: Array[float] = [0.0, 0.0]
var _lag_roll: Array[float] = [0.0, 0.0]; var _lag_roll_vel: Array[float] = [0.0, 0.0]
var _hand_pitch: Array[float] = [0.0, 0.0]; var _hand_pitch_vel: Array[float] = [0.0, 0.0]
var _hand_roll: Array[float] = [0.0, 0.0]; var _hand_roll_vel: Array[float] = [0.0, 0.0]
var _prev_elbow: Array[float] = [0.0, 0.0]


func setup(skeleton: Skeleton3D, data: WizardLifeData, phase_offset: float) -> void:
	_skeleton = skeleton if skeleton != null else get_skeleton()
	_data = data if data != null else WizardLifeData.new()
	_phase_offset = phase_offset
	_phase = phase_offset
	_bone_idx.clear(); _axis_x.clear(); _axis_y.clear(); _axis_z.clear()
	if _skeleton == null:
		return
	for bone_name: String in BONE_NAMES:
		var idx: int = _skeleton.find_bone(bone_name)
		_bone_idx.append(idx)
		if idx < 0:
			_axis_x.append(Vector3.RIGHT)
			_axis_y.append(Vector3.UP)
			_axis_z.append(Vector3.BACK)
			continue
		var inv: Basis = _skeleton.get_bone_global_rest(idx).basis.inverse()
		_axis_x.append((inv * Vector3.RIGHT).normalized())
		_axis_y.append((inv * Vector3.UP).normalized())
		_axis_z.append((inv * Vector3.BACK).normalized())


func feed_motion(velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool) -> void:
	_velocity = velocity
	_yaw_rate = yaw_rate
	_speed = speed
	_grounded = grounded
	_hold_weight = hold_weight
	_seated = seated
	_tumbled = tumbled
	# A animacao reinicia o ciclo ao comecar a andar/correr ou trocar o
	# modo de carregar; realinha a fase do passo nesses momentos.
	var started: bool = _prev_feed_speed < WALK_MIN_SPEED and speed >= WALK_MIN_SPEED
	var crossed_run: bool = (_prev_feed_speed < RUN_MIN_SPEED) != (speed < RUN_MIN_SPEED)
	var hold_changed: bool = hold_weight != _prev_feed_hold and speed >= WALK_MIN_SPEED
	if grounded and (started or crossed_run or hold_changed):
		_phase = _phase_offset
	_prev_feed_speed = speed
	_prev_feed_hold = hold_weight


func _process_modification() -> void:
	if _skeleton == null or _data == null or _bone_idx.is_empty():
		return
	var now: int = Time.get_ticks_usec()
	var delta: float = 1.0 / 60.0
	if _last_tick_usec > 0:
		delta = clampf(float(now - _last_tick_usec) / 1000000.0, 0.0, 1.0 / 30.0)
	_last_tick_usec = now
	_step(delta)
	_apply()


func _step(delta: float) -> void:
	if delta <= 0.0 or _data == null:
		return
	_time += delta
	var t: float = _time + _phase_offset
	# Aceleracao p/ frente a partir da velocidade escalar (independe do
	# referencial de `velocity`); vy vem do vetor p/ o flutuar no ar.
	var accel_raw: float = clampf((_speed - _prev_speed) / delta, -28.0, 28.0)
	_prev_speed = _speed
	# Ataque rapido e decaimento lento: a parada vira um empurrao que
	# dura ~0,2 s, tempo da mola responder e overshootar na volta.
	var accel_rate: float = 40.0 if absf(accel_raw) > absf(_accel) else 5.5
	_accel = lerpf(_accel, accel_raw, 1.0 - exp(-accel_rate * delta))
	_yaw_smooth = lerpf(_yaw_smooth, _yaw_rate, 1.0 - exp(-12.0 * delta))
	_air_w = _approach(_air_w, 1.0 if (not _grounded and not _seated and not _tumbled)
		else 0.0, 6.0, delta)
	_seated_w = _approach(_seated_w, 1.0 if _seated else 0.0, 5.0, delta)
	_tumble_w = _approach(_tumble_w, 1.0 if _tumbled else 0.0, 10.0, delta)
	var move_w: float = clampf((_speed - WALK_MIN_SPEED) / 4.5, 0.0, 1.0) \
		if _grounded else 0.0
	var run_w: float = clampf((_speed - 5.5) / 3.0, 0.0, 1.0)
	if _grounded and _speed >= WALK_MIN_SPEED and not _seated:
		_phase = fmod(_phase + TAU * _stride_freq() * delta, TAU)
	var global_w: float = (1.0 - 0.92 * _tumble_w) * influence
	for side: int in 2:
		_step_arm(side, delta, t, move_w, run_w, global_w)


func _step_arm(side: int, delta: float, t: float, move_w: float, run_w: float,
		global_w: float) -> void:
	var firm_target: float = 0.0
	if _hold_weight == 2:
		firm_target = 1.0
	elif _hold_weight == 1 and side == 0:  # caixa leve vai na mao direita
		firm_target = 0.85
	firm_target = maxf(firm_target, 0.7 * _seated_w)
	_firm[side] = _approach(_firm[side], firm_target, 8.0, delta)
	var firm: float = _firm[side]
	var free_boost: float = 1.35 if (_hold_weight == 1 and side == 1) else 1.0
	# Springs de lag: acelerar joga o braco p/ tras, parar joga p/ frente
	# com overshoot; virar arrasta os dois bracos p/ o lado oposto.
	var follow: float = _data.arm_follow_deg
	var pitch_target: float = clampf(-_accel * follow / 6.0, -follow * 1.8, follow * 1.8)
	pitch_target += _air_w * clampf(-_velocity.y * 1.6, -10.0, 16.0)
	pitch_target *= 1.0 - 0.75 * firm
	var roll_target: float = clampf(_yaw_smooth * follow / 2.5, -follow * 1.5, follow * 1.5)
	roll_target = roll_target * (1.0 - 0.7 * firm) + SIDE_SIGN[side] * 16.0 * _air_w
	# Damping efetivo 0,58x o do dado: subamortecido de proposito p/
	# o braco passar do zero na volta (follow-through, nao so atraso).
	var k: float = _data.arm_lag_stiffness * (1.0 + 2.2 * firm)
	var c: float = _data.arm_lag_damping * 0.58 * (1.0 + 1.6 * firm)
	var sp: Vector2 = _spring(_lag_pitch[side], _lag_pitch_vel[side], pitch_target, k, c, delta)
	_lag_pitch[side] = sp.x
	_lag_pitch_vel[side] = sp.y
	var sr: Vector2 = _spring(_lag_roll[side], _lag_roll_vel[side], roll_target, k, c, delta)
	_lag_roll[side] = sr.x
	_lag_roll_vel[side] = sr.y
	# Cotovelo vivo: base sempre flexionada (nunca reto), pulso no passo
	# quando o braco vem p/ frente, mais flexao correndo/no ar/sentado.
	var pulse: float = maxf(0.0, SWING_SIGN[side] * sin(_phase))
	var elbow: float = _data.arm_elbow_base_deg * (1.0 + 0.65 * run_w) * (1.0 - 0.55 * firm)
	elbow += _data.arm_elbow_swing_deg * (0.25 + 0.75 * move_w) \
		* (1.0 - 0.82 * firm) * free_boost * pulse
	elbow += 7.0 * _air_w + 16.0 * _seated_w
	elbow += (1.0 - move_w) * 2.2 * sin(t * 0.9 + float(side) * 2.1)
	var tremor_w: float = 0.0
	if _hold_weight == 2:
		tremor_w = 1.0
	elif _hold_weight == 1 and side == 0:
		tremor_w = 0.35
	var tremor: float = _data.heavy_tremor_deg * tremor_w * (0.6 + 0.4 * move_w) \
		* sin(TAU * _data.heavy_tremor_hz * t + float(side) * 1.7)
	var bob: float = _data.carry_bob_deg * firm * move_w * sin(2.0 * _phase - 0.6)
	elbow = maxf(elbow + tremor + 0.4 * bob, 3.5)
	var elbow_rate: float = (elbow - _prev_elbow[side]) / delta
	_prev_elbow[side] = elbow
	# Mao com mola mais mole: atrasa em relacao ao antebraco e overshoota.
	var hand_k: float = _data.arm_lag_stiffness * 0.55 * (1.0 + 1.8 * firm)
	var hand_c: float = _data.arm_lag_damping * 0.7 * (1.0 + 1.4 * firm)
	var hand_target: float = clampf(-_lag_pitch_vel[side] * 0.10 - elbow_rate * 0.05,
		-_data.hand_lag_deg * 1.7, _data.hand_lag_deg * 1.7) * (1.0 - 0.6 * firm)
	var sh: Vector2 = _spring(_hand_pitch[side], _hand_pitch_vel[side],
		hand_target, hand_k, hand_c, delta)
	_hand_pitch[side] = sh.x
	_hand_pitch_vel[side] = sh.y
	var hand_roll_target: float = clampf(-_lag_roll_vel[side] * 0.10,
		-_data.hand_lag_deg, _data.hand_lag_deg) * (1.0 - 0.6 * firm)
	var shr: Vector2 = _spring(_hand_roll[side], _hand_roll_vel[side],
		hand_roll_target, hand_k, hand_c, delta)
	_hand_roll[side] = shr.x
	_hand_roll_vel[side] = shr.y
	# Monta os graus aditivos do braco (upper, forearm, hand).
	var swing_extra: float = SWING_SIGN[side] * sin(_phase) * follow * 0.5 \
		* move_w * (1.0 - firm) * free_boost
	var upper_pitch: float = _lag_pitch[side] + swing_extra + bob + 0.6 * tremor
	upper_pitch += 22.0 * _seated_w + 2.5 * _seated_w * sin(t * 1.3 + float(side) * 1.9)
	upper_pitch += (1.0 - move_w) * 1.6 * sin(t * 0.8 + float(side) * PI)
	var upper_roll: float = _lag_roll[side] - SIDE_SIGN[side] * 9.0 * _seated_w
	upper_roll += SIDE_SIGN[side] * (1.0 - move_w) * 1.5 * sin(t * 0.7 + float(side) * 2.6)
	var upper_yaw: float = clampf(-_yaw_smooth * 2.0, -6.0, 6.0) * (1.0 - firm)
	var grip: float = 6.0 * (1.0 - firm) + 8.0 * firm + 14.0 * _seated_w
	var base: int = side * 3
	_out_deg[base] = Vector3(upper_pitch, upper_yaw, upper_roll) * global_w
	_out_deg[base + 1] = Vector3(elbow, 0.0, 0.0) * global_w
	_out_deg[base + 2] = Vector3(_hand_pitch[side] + grip, 0.0, _hand_roll[side]) * global_w


func _apply() -> void:
	for i: int in BONE_NAMES.size():
		var idx: int = _bone_idx[i]
		if idx < 0:
			continue
		var deg: Vector3 = _out_deg[i]
		if deg.is_zero_approx():
			continue
		var delta_q: Quaternion = Quaternion(_axis_x[i], deg_to_rad(deg.x)) \
			* Quaternion(_axis_y[i], deg_to_rad(deg.y)) \
			* Quaternion(_axis_z[i], deg_to_rad(deg.z))
		_skeleton.set_bone_pose_rotation(idx,
			_skeleton.get_bone_pose_rotation(idx) * delta_q)


func _stride_freq() -> float:
	# Mesmos ciclos/escalas do WizardAnimator p/ a fase acompanhar a animacao.
	if _speed >= RUN_MIN_SPEED:
		return (_speed / 8.2) / 0.52
	var cycle: float = 0.72
	if _hold_weight == 1:
		cycle = 0.76
	elif _hold_weight == 2:
		cycle = 0.84
	return (_speed / 5.2) / cycle


func _spring(angle: float, vel: float, target: float, stiffness: float,
		damping: float, delta: float) -> Vector2:
	var accel: float = stiffness * (target - angle) - damping * vel
	var new_vel: float = vel + accel * delta
	return Vector2(angle + new_vel * delta, new_vel)


func _approach(value: float, target: float, rate: float, delta: float) -> float:
	return lerpf(value, target, 1.0 - exp(-rate * delta))
