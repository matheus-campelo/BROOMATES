class_name WizardBreathModifier
extends SkeletonModifier3D
## Idle vivo aditivo do mago (passe de vida): respiracao com curva
## assimetrica (inspira rapido, expira devagar, pausa), sway lento,
## troca de peso entre os pes com dwell, cabeca vagando com pausas e
## micro-movimento de bracos/maos. Camada sobre as animacoes
## procedurais: soma deltas pequenos na pose, sem virar gelatina.
##
## Intensidade cai com a velocidade (cheio parado, ~30% andando,
## minimo correndo/tombado/no ar); sentado mantem a respiracao e a
## cabeca, mas sem sway/troca de peso (quadril preso no assento).
## `phase_offset` em segundos dessincroniza P1/P2; cada sistema usa
## um multiplo proprio do offset p/ nao sincronizarem entre si.
## Pose em graus nos eixos do modelo (frente -Z; X positivo balanca
## membro p/ frente; tronco p/ frente = X negativo).

const BONE_NAMES: Array[String] = ["hips", "spine", "chest", "neck", "HeadBone",
	"upper_arm_r", "forearm_r", "hand_r", "upper_arm_l", "forearm_l", "hand_l",
	"thigh_r", "thigh_l"]
const HIPS: int = 0
const SPINE: int = 1
const CHEST: int = 2
const NECK: int = 3
const HEAD: int = 4
const ARM_R: int = 5
const FORE_R: int = 6
const HAND_R: int = 7
const ARM_L: int = 8
const FORE_L: int = 9
const HAND_L: int = 10
const THIGH_R: int = 11
const THIGH_L: int = 12
const LEG_LEN_M: float = 0.65  # p/ compensar o pe no deslocamento lateral
const WALK_SPEED: float = 3.0
const RUN_SPEED: float = 6.4

var _skeleton: Skeleton3D = null
var _data: WizardLifeData = null
var _phase_offset: float = 0.0
var _bone_idx: Array[int] = []
var _axes: Array[Vector3] = []  # 3 por osso: eixos do modelo no espaco local
var _time: float = 0.0
var _breath_phase: float = 0.0  # avanca com ritmo proprio (esforco acelera)
var _idle_w: float = 1.0  # peso suavizado do idle (sway/peso/bracos)
var _breath_w: float = 1.0  # peso suavizado da respiracao
var _head_w: float = 1.0  # peso suavizado da cabeca vagando
var _exertion: float = 0.0  # esforco suavizado 0..1 (corrida respira fundo)
var _speed: float = 0.0
var _yaw_rate: float = 0.0
var _grounded: bool = true
var _hold_weight: int = 0  # 0 livre, 1 uma mao, 2 duas maos
var _seated: bool = false
var _tumbled: bool = false


func setup(skeleton: Skeleton3D, data: WizardLifeData, phase_offset: float) -> void:
	_skeleton = skeleton
	_data = data
	_phase_offset = phase_offset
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
		var global_basis: Basis = _skeleton.get_bone_global_rest(idx).basis
		_axes.append((global_basis.inverse() * Vector3.RIGHT).normalized())
		_axes.append((global_basis.inverse() * Vector3.UP).normalized())
		_axes.append((global_basis.inverse() * Vector3.BACK).normalized())


func feed_motion(velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool) -> void:
	_speed = maxf(speed, Vector2(velocity.x, velocity.z).length())
	_yaw_rate = yaw_rate
	_grounded = grounded
	_hold_weight = hold_weight
	_seated = seated
	_tumbled = tumbled


func _process_modification() -> void:
	if _skeleton == null or _data == null or _bone_idx.is_empty():
		return
	# A assinatura do Godot 4.7 nao traz delta; usa o do frame atual.
	var delta: float = clampf(get_process_delta_time(), 0.0, 0.1)
	if delta <= 0.0:
		delta = 1.0 / 60.0
	_time += delta
	_update_weights(delta)
	# Respiracao: esforco encurta o periodo e aprofunda um pouco.
	var breath_period: float = maxf(_data.breath_period_sec, 0.5) / (1.0 + 0.85 * _exertion)
	_breath_phase = fmod(_breath_phase + delta / breath_period, 1.0)
	var breath: float = _breath_curve(fmod(_breath_phase + _phase_offset
		/ maxf(_data.breath_period_sec, 0.5), 1.0)) - 0.45  # -0.45..0.55
	var breath_amp: float = _data.breath_chest_deg * _breath_w * (1.0 + 0.35 * _exertion)
	# Sway lento e troca de peso (dwell nos extremos via tanh).
	var sway: float = sin(TAU * (_time + _phase_offset * 1.7)
		/ maxf(_data.sway_period_sec, 0.5))
	var sway_lag: float = sin(TAU * (_time - 0.35 + _phase_offset * 1.7)
		/ maxf(_data.sway_period_sec, 0.5))
	var weight_raw: float = sin(TAU * (_time + _phase_offset * 2.3)
		/ maxf(_data.weight_shift_period_sec, 0.5))
	var weight: float = tanh(1.7 * weight_raw) / tanh(1.7)
	var ground_w: float = _idle_w if (_grounded and not _seated and not _tumbled) else 0.0
	var hips_x: float = (_data.sway_hips_m * sway
		+ _data.sway_hips_m * 0.95 * weight) * ground_w
	var hips_y: float = _data.breath_hips_m * breath * _breath_w \
		- _data.sway_hips_m * 0.35 * absf(weight) * ground_w
	# Quadril: desloca, rola p/ o pe carregado e gira um fio.
	var hips_roll: float = _data.sway_roll_deg * 0.7 * weight * ground_w
	_apply_hips_pos(Vector3(hips_x, hips_y, 0.0))
	_add_rot(HIPS, Vector3(0.0, 2.0 * weight * ground_w, hips_roll))
	# Pernas compensam o deslocamento lateral p/ os pes nao deslizarem.
	var thigh_comp: float = -rad_to_deg(atan(hips_x / LEG_LEN_M))
	_add_rot(THIGH_R, Vector3(0.0, 0.0, thigh_comp - hips_roll * 0.5))
	_add_rot(THIGH_L, Vector3(0.0, 0.0, thigh_comp - hips_roll * 0.5))
	# Tronco: barriga (spine) e peito (chest) em contrafase suave na
	# respiracao; roll contrario ao quadril mantem os ombros nivelados.
	var chest_roll: float = (_data.sway_roll_deg * sway_lag - hips_roll * 0.8) * ground_w \
		+ _data.sway_roll_deg * 0.25 * sway * _idle_w * (1.0 - ground_w)
	_add_rot(SPINE, Vector3(-0.4 * breath_amp * breath, -1.2 * weight * ground_w,
		chest_roll * 0.45))
	_add_rot(CHEST, Vector3(breath_amp * breath, 1.6 * weight * ground_w, chest_roll))
	_apply_head(breath, breath_amp, weight, ground_w)
	_apply_arms(breath, breath_amp)


func _update_weights(delta: float) -> void:
	var speed_w: float = _speed_weight()
	var idle_target: float = speed_w
	var breath_target: float = clampf(speed_w + 0.25, 0.3, 1.0)
	var head_target: float = maxf(speed_w, 0.3)
	if _seated:
		idle_target = 0.12
		breath_target = 0.9
		head_target = 0.55
	if _tumbled:
		idle_target = 0.0
		breath_target = 0.45
		head_target = 0.0
	elif not _grounded:
		idle_target = minf(idle_target, 0.08)
		breath_target = minf(breath_target, 0.4)
		head_target = minf(head_target, 0.25)
	# Girando o corpo, a cabeca para de vagar (olhar acompanha o giro).
	head_target *= clampf(1.0 - absf(_yaw_rate) * 0.55, 0.15, 1.0)
	if _hold_weight >= 2:
		head_target *= 0.75
		breath_target = minf(breath_target * 1.1, 1.0)  # peso: respira fundo
	var blend: float = 1.0 - exp(-delta * 2.6)
	_idle_w = lerpf(_idle_w, idle_target, blend)
	_breath_w = lerpf(_breath_w, breath_target, blend)
	_head_w = lerpf(_head_w, head_target, blend)
	var exertion_target: float = clampf((_speed - WALK_SPEED)
		/ maxf(RUN_SPEED - WALK_SPEED, 0.1), 0.0, 1.0) if _grounded else 0.0
	_exertion = lerpf(_exertion, exertion_target, 1.0 - exp(-delta * 0.7))


func _speed_weight() -> float:
	# Cheio parado, ~30% andando, minimo correndo.
	if _speed <= 0.2:
		return 1.0
	if _speed <= WALK_SPEED:
		return lerpf(1.0, 0.3, (_speed - 0.2) / (WALK_SPEED - 0.2))
	return lerpf(0.3, 0.06, clampf((_speed - WALK_SPEED)
		/ maxf(RUN_SPEED - WALK_SPEED, 0.1), 0.0, 1.0))


func _apply_head(breath: float, breath_amp: float, weight: float, ground_w: float) -> void:
	# Cabeca vagando: soma de senos com dwell, olha p/ um lado, pausa,
	# olha p/ outro; pitch menor e mais lento. Pescoco leva 1/3.
	var a: float = TAU * (_time + _phase_offset * 0.61) \
		/ maxf(_data.head_wander_period_sec, 0.5)
	var yaw_raw: float = 0.62 * sin(a) + 0.38 * sin(2.17 * a + 1.3)
	var yaw: float = _data.head_wander_yaw_deg * tanh(1.35 * yaw_raw) / tanh(1.35) * _head_w
	var pitch: float = _data.head_wander_yaw_deg * 0.3 \
		* (0.6 * sin(0.83 * a + 2.1) + 0.4 * sin(1.71 * a + 0.6)) * _head_w
	var counter_roll: float = -_data.sway_roll_deg * 0.55 * weight * ground_w
	_add_rot(NECK, Vector3(pitch * 0.3 - 0.15 * breath_amp * breath, yaw * 0.35,
		counter_roll * 0.5))
	_add_rot(HEAD, Vector3(pitch * 0.7 - 0.3 * breath_amp * breath, yaw * 0.65,
		counter_roll - yaw * 0.1))


func _apply_arms(breath: float, breath_amp: float) -> void:
	# Ombros sobem/abrem com a respiracao; micro-movimento dessincronizado
	# entre os lados. Mao ocupada quase nao se mexe (segurando algo).
	var micro: float = _data.idle_arm_micro_deg * _idle_w
	var free_r: float = 0.15 if _hold_weight >= 1 else 1.0
	var free_l: float = 0.15 if _hold_weight >= 2 else 1.0
	var t: float = _time + _phase_offset * 1.31
	var shoulder: float = 0.45 * breath_amp * breath
	_add_rot(ARM_R, Vector3(-0.3 * breath_amp * breath * free_r
		+ micro * 0.7 * sin(TAU * t / 4.7) * free_r, 0.0,
		(shoulder + micro * 0.5 * sin(TAU * t / 6.1 + 0.9)) * free_r))
	_add_rot(ARM_L, Vector3(-0.3 * breath_amp * breath * free_l
		+ micro * 0.7 * sin(TAU * t / 5.3 + 2.4) * free_l, 0.0,
		(-shoulder - micro * 0.5 * sin(TAU * t / 6.7 + 3.6)) * free_l))
	_add_rot(FORE_R, Vector3((0.35 * breath_amp * breath
		+ micro * 0.8 * sin(TAU * t / 3.9 + 1.7)) * free_r, 0.0, 0.0))
	_add_rot(FORE_L, Vector3((0.35 * breath_amp * breath
		+ micro * 0.8 * sin(TAU * t / 4.3 + 4.2)) * free_l, 0.0, 0.0))
	_add_rot(HAND_R, Vector3(micro * 0.6 * sin(TAU * t / 2.9 + 0.4) * free_r, 0.0,
		micro * 0.4 * sin(TAU * t / 3.7 + 2.0) * free_r))
	_add_rot(HAND_L, Vector3(micro * 0.6 * sin(TAU * t / 3.1 + 3.1) * free_l, 0.0,
		micro * 0.4 * sin(TAU * t / 3.3 + 5.0) * free_l))


func _breath_curve(phase: float) -> float:
	# 0..1: inspira (0-0.35), segura (0.35-0.45), expira (0.45-0.85),
	# pausa vazia (0.85-1). Smoothstep nas transicoes, sem tranco.
	if phase < 0.35:
		return _smooth(phase / 0.35)
	if phase < 0.45:
		return 1.0
	if phase < 0.85:
		return 1.0 - _smooth((phase - 0.45) / 0.4)
	return 0.0


func _smooth(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _add_rot(slot: int, deg: Vector3) -> void:
	var idx: int = _bone_idx[slot]
	if idx < 0 or deg.length_squared() < 0.0001:
		return
	var delta_q: Quaternion = Quaternion(_axes[slot * 3], deg_to_rad(deg.x)) \
		* Quaternion(_axes[slot * 3 + 1], deg_to_rad(deg.y)) \
		* Quaternion(_axes[slot * 3 + 2], deg_to_rad(deg.z))
	_skeleton.set_bone_pose_rotation(idx, _skeleton.get_bone_pose_rotation(idx) * delta_q)


func _apply_hips_pos(offset: Vector3) -> void:
	var idx: int = _bone_idx[HIPS]
	if idx < 0:
		return
	_skeleton.set_bone_pose_position(idx, _skeleton.get_bone_pose_position(idx) + offset)
