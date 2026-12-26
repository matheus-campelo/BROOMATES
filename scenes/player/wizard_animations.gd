class_name WizardAnimations
extends RefCounted
## Biblioteca de animacoes procedurais do mago (M0.5). O GLB nao traz
## animacoes; keyframes gerados em codigo p/ o `wizard_animator.gd`.
## Pose: Dictionary osso -> Vector3 em GRAUS nos eixos do mundo (frente
## -Z); X+ balanca membro p/ frente, tronco p/ frente = X-. `hips_pos` =
## deslocamento (m) do hips; osso omitido = rest. Rotacao: qx*qy*qz.
##
## DONO DE CADA FENOMENO (sem dupla contagem): keyframe = POSE MEDIA +
## eventos (passo/pouso/tombo); variacao temporal de vida (respiracao,
## sway, wander, lag chapeu/barba, micro-braco) = 100% modifiers. Idle/
## crouch/sit nao tem termo de respiracao no chest (inspira = chest X+
## so no breath modifier): sem segundo autor, sem cancelamento.
##
## PATINAGEM (minimo fisico): L~0,50 m (crouch 0,38), passo =
## 2*L*sen(amp), casada = 2*passo/ciclo*escala. Casar 100% pediria
## amp>70 graus ou 7-8 passos/s (ilegivel). Teto: amp<=64, cadencia
## <=6,9/s no sprint; escala LINEAR na velocidade => razao constante:
## walk 1,36 | run 1,32 | carry leve 1,33 | pesado 1,25 | crouch 1,33
## (antes 1,84-2,79; residuo ~1,3 = preco da leitura toy).
## Ciclo/escala vivem SO aqui; animator/arm/secondary leem daqui ou da
## fase real do clip (WizardAnimator.gait_phase), nunca de copia local.

const Extra: GDScript = preload("res://scenes/player/wizard_animations_extra.gd")
const BONES: Array[String] = ["hips", "spine", "chest", "neck", "HeadBone", "HatBone", "BeardBone",
	"upper_arm_r", "forearm_r", "hand_r", "upper_arm_l", "forearm_l", "hand_l",
	"thigh_r", "shin_r", "foot_r", "thigh_l", "shin_l", "foot_l"]
const ARM_FREE: int = 0
const ARM_LIGHT: int = 1  # uma mao (direita)
const ARM_HEAVY: int = 2  # duas maos
const WALK_DESIGN_SPEED: float = 5.2  # velocidades de design do player
const RUN_DESIGN_SPEED: float = 8.2
const CROUCH_DESIGN_SPEED: float = 2.8
const RUN_ENTER_SPEED: float = 6.4
const LEG_LEN_M: float = 0.50
## The model rests with its arms 40 degrees away from the body. This much of it lets them hang.
const ARM_HANG_DEG: float = 26.0
## The knee bends the most while its foot swings forward, so the other foot, on the floor, goes back.
const KNEE_PHASE: float = 3.3
const CROUCH_LEG_LEN_M: float = 0.38
# Marcha por animacao: ciclo s | amp coxa graus | design m/s | ref escala | teto escala.
const GAIT_CYCLE: Dictionary = {&"walk": 0.46, &"run": 0.36, &"carry_light_walk": 0.48,
	&"carry_heavy_walk": 0.54, &"crouch_walk": 0.54, &"crouch_carry_light_walk": 0.54,
	&"crouch_carry_heavy_walk": 0.56}
const GAIT_AMP_DEG: Dictionary = {&"walk": 48.0, &"run": 64.0, &"carry_light_walk": 46.0,
	&"carry_heavy_walk": 42.0, &"crouch_walk": 36.0, &"crouch_carry_light_walk": 36.0,
	&"crouch_carry_heavy_walk": 32.0}
const GAIT_DESIGN_SPEED: Dictionary = {&"walk": WALK_DESIGN_SPEED, &"run": RUN_DESIGN_SPEED,
	&"carry_light_walk": WALK_DESIGN_SPEED, &"carry_heavy_walk": 3.74,
	&"crouch_walk": CROUCH_DESIGN_SPEED, &"crouch_carry_light_walk": CROUCH_DESIGN_SPEED,
	&"crouch_carry_heavy_walk": 2.0}
const GAIT_SCALE_REF: Dictionary = {&"walk": 4.4, &"run": 6.6, &"carry_light_walk": 4.0,
	&"carry_heavy_walk": 3.1, &"crouch_walk": 2.2, &"crouch_carry_light_walk": 2.2,
	&"crouch_carry_heavy_walk": 1.7}
const GAIT_SCALE_MAX: Dictionary = {&"walk": 1.35, &"run": 1.3, &"carry_light_walk": 1.45,
	&"carry_heavy_walk": 1.35, &"crouch_walk": 1.4, &"crouch_carry_light_walk": 1.4,
	&"crouch_carry_heavy_walk": 1.4}

static func gait_cycle(anim_name: StringName) -> float:
	return float(GAIT_CYCLE.get(anim_name, 0.0))

static func is_gait(anim_name: StringName) -> bool:
	return GAIT_CYCLE.has(anim_name)

## Escala linear (razao de patinagem constante); piso 0,12 so perto da
## parada, onde o deslize absoluto e centimetrico.
static func gait_scale(anim_name: StringName, speed: float) -> float:
	if not is_gait(anim_name):
		return 1.0
	return clampf(speed / float(GAIT_SCALE_REF[anim_name]),
		0.45 if anim_name == &"run" else 0.12, float(GAIT_SCALE_MAX[anim_name]))

static func gait_freq_hz(anim_name: StringName, speed: float) -> float:
	var cycle: float = gait_cycle(anim_name)
	return gait_scale(anim_name, speed) / cycle if cycle > 0.0 else 0.0

## Fallback p/ modifier sem animator: mesmo gait que o _pick escolheria.
static func stride_freq_hz(speed: float, hold_weight: int, crouching: bool = false) -> float:
	var anim_name: StringName = &"walk"
	if crouching:
		anim_name = &"crouch_carry_heavy_walk" if hold_weight >= 2 else (
			&"crouch_carry_light_walk" if hold_weight == 1 else &"crouch_walk")
	elif hold_weight >= 2:
		anim_name = &"carry_heavy_walk"
	elif hold_weight == 1:
		anim_name = &"carry_light_walk"
	elif speed >= RUN_ENTER_SPEED:
		anim_name = &"run"
	return gait_freq_hz(anim_name, speed)

## Corpo / pe casado na velocidade de design (1,0 = sem patinar).
static func skating_ratio(anim_name: StringName) -> float:
	if not is_gait(anim_name):
		return 1.0
	var leg: float = CROUCH_LEG_LEN_M if String(anim_name).begins_with("crouch") else LEG_LEN_M
	var passo: float = 2.0 * leg * sin(deg_to_rad(float(GAIT_AMP_DEG[anim_name])))
	var design: float = float(GAIT_DESIGN_SPEED[anim_name])
	return design / (2.0 * passo / gait_cycle(anim_name) * gait_scale(anim_name, design))

static func build_library(skeleton: Skeleton3D, skeleton_path: NodePath) -> AnimationLibrary:
	var lib: AnimationLibrary = AnimationLibrary.new()
	_add(lib, skeleton, skeleton_path, &"RESET", 0.01, false, [[0.0, {}]])
	_add(lib, skeleton, skeleton_path, &"idle", 2.6, true, _idle_keys(ARM_FREE))
	_add(lib, skeleton, skeleton_path, &"carry_light_idle", 2.6, true, _idle_keys(ARM_LIGHT))
	_add(lib, skeleton, skeleton_path, &"carry_heavy_idle", 2.6, true, _idle_keys(ARM_HEAVY))
	# [nome, amp, shin, braco, lean, bob, hips_y, waddle, arm_mode, crouch_coxa, crouch_canela]
	var gaits: Array = [
		[&"walk", 48.0, 56.0, 34.0, -7.0, 0.06, 0.03, 10.0, ARM_FREE, 0.0, 0.0],
		[&"run", 64.0, 84.0, 46.0, -14.0, 0.065, 0.015, 7.0, ARM_FREE, 0.0, 0.0],
		[&"carry_light_walk", 46.0, 52.0, 26.0, -5.0, 0.05, 0.02, 7.0, ARM_LIGHT, 0.0, 0.0],
		[&"carry_heavy_walk", 42.0, 48.0, 0.0, 5.0, 0.05, 0.0, 8.0, ARM_HEAVY, 0.0, 0.0],
		[&"crouch_walk", 36.0, 38.0, 18.0, -22.0, 0.03, -0.26, 8.0, ARM_FREE, 62.0, -78.0],
		[&"crouch_carry_light_walk", 36.0, 38.0, 18.0, -20.0, 0.03, -0.26, 7.0, ARM_LIGHT, 62.0, -78.0],
		[&"crouch_carry_heavy_walk", 32.0, 34.0, 0.0, -12.0, 0.025, -0.28, 7.0, ARM_HEAVY, 62.0, -78.0]]
	for g: Array in gaits:
		var cycle: float = gait_cycle(g[0] as StringName)
		_add(lib, skeleton, skeleton_path, g[0] as StringName, cycle, true,
			_gait_keys(cycle, g[1], g[2], g[3], g[4], g[5], g[6], g[7], g[8], g[9], g[10]))
	_add(lib, skeleton, skeleton_path, &"crouch_idle", 2.2, true, Extra.crouch_idle_keys({}))
	_add(lib, skeleton, skeleton_path, &"crouch_carry_light_idle", 2.2, true,
		Extra.crouch_idle_keys(_arm_pose_dict(ARM_LIGHT)))
	_add(lib, skeleton, skeleton_path, &"crouch_carry_heavy_idle", 2.2, true,
		Extra.crouch_idle_keys(_arm_pose_dict(ARM_HEAVY)))
	# Carry compoe com ar e pouso: bracos segurando, resto do contexto.
	for mode: int in [ARM_FREE, ARM_LIGHT, ARM_HEAVY]:
		var suffix: String = ["", "_carry_light", "_carry_heavy"][mode]
		_add(lib, skeleton, skeleton_path, StringName("jump" + suffix), 0.45, false, Extra.jump_keys(_arm_pose_dict(mode)))
		_add(lib, skeleton, skeleton_path, StringName("fall" + suffix), 0.8, true, Extra.fall_keys(_arm_pose_dict(mode)))
		_add(lib, skeleton, skeleton_path, StringName("land" + suffix), 0.28, false,
			Extra.land_keys(1.0, 1.0, _arm_pose_dict(mode)))
		_add(lib, skeleton, skeleton_path, StringName("land_hard" + suffix), 0.38, false,
			Extra.land_keys(1.45, 1.36, _arm_pose_dict(mode)))
	_add(lib, skeleton, skeleton_path, &"sit_idle", 2.4, true, Extra.sit_idle_keys())
	_add(lib, skeleton, skeleton_path, &"tumble", 1.6, false, Extra.tumble_keys())
	_add(lib, skeleton, skeleton_path, &"pickup", 0.55, false, Extra.pickup_keys())
	return lib

static func _add(lib: AnimationLibrary, skeleton: Skeleton3D, path: NodePath,
		anim_name: StringName, length: float, loops: bool, keys: Array) -> void:
	var anim: Animation = Animation.new()
	anim.length = length
	anim.step = 1.0 / 30.0
	anim.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	for bone: String in BONES:
		var idx: int = skeleton.find_bone(bone)
		if idx < 0:
			push_warning("WizardAnimations: osso ausente no skeleton: " + bone)
			continue
		var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
		anim.track_set_path(track, NodePath(str(path) + ":" + bone))
		var rest_q: Quaternion = skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		var inv: Basis = skeleton.get_bone_global_rest(idx).basis.inverse()
		var axis_x: Vector3 = (inv * Vector3.RIGHT).normalized()
		var axis_y: Vector3 = (inv * Vector3.UP).normalized()
		var axis_z: Vector3 = (inv * Vector3.BACK).normalized()
		for key: Array in keys:
			var deg: Vector3 = (key[1] as Dictionary).get(bone, Vector3.ZERO) as Vector3
			var delta: Quaternion = Quaternion(axis_x, deg_to_rad(deg.x)) \
				* Quaternion(axis_y, deg_to_rad(deg.y)) * Quaternion(axis_z, deg_to_rad(deg.z))
			anim.rotation_track_insert_key(track, float(key[0]), rest_q * delta)
	var hips_idx: int = skeleton.find_bone("hips")
	if hips_idx >= 0:
		var pos_track: int = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_interpolation_type(pos_track, Animation.INTERPOLATION_CUBIC)
		anim.track_set_path(pos_track, NodePath(str(path) + ":hips"))
		var rest_pos: Vector3 = skeleton.get_bone_rest(hips_idx).origin
		for key: Array in keys:
			var offset: Vector3 = (key[1] as Dictionary).get("hips_pos", Vector3.ZERO) as Vector3
			anim.position_track_insert_key(pos_track, float(key[0]), rest_pos + offset)
	lib.add_animation(anim_name, anim)

static func _arm_pose_dict(arm_mode: int) -> Dictionary:
	var pose: Dictionary = {}
	_arm_pose(pose, arm_mode)
	return pose

static func _arm_pose(pose: Dictionary, arm_mode: int) -> void:
	if arm_mode == ARM_LIGHT:
		pose["upper_arm_r"] = Vector3(52.0, 0.0, -6.0)
		pose["forearm_r"] = Vector3(38.0, 0.0, 0.0)
		pose["hand_r"] = Vector3(10.0, 0.0, 0.0)
	elif arm_mode == ARM_HEAVY:
		pose["upper_arm_r"] = Vector3(46.0, 0.0, -8.0)
		pose["forearm_r"] = Vector3(34.0, 0.0, 0.0)
		pose["upper_arm_l"] = Vector3(46.0, 0.0, 8.0)
		pose["forearm_l"] = Vector3(34.0, 0.0, 0.0)
		pose["hand_r"] = Vector3(10.0, 0.0, 0.0)
		pose["hand_l"] = Vector3(10.0, 0.0, 0.0)

## Idle = pose media estatica; vida e do breath modifier (cabecalho).
static func _idle_keys(arm_mode: int) -> Array:
	var pose: Dictionary = {"chest": Vector3(-2.0, 0.0, 0.0), "HeadBone": Vector3(1.0, 0.0, 0.0),
		"hand_r": Vector3(8.0, 0.0, 0.0), "hand_l": Vector3(8.0, 0.0, 0.0)}
	pose.merge(Extra.arms(-4.0, -ARM_HANG_DEG, 20.0))
	_arm_pose(pose, arm_mode)
	if arm_mode == ARM_HEAVY:
		pose["chest"] = Vector3(4.0, 0.0, 0.0)
		pose["hips_pos"] = Vector3(0.0, -0.035, 0.0)
	return [[0.0, pose], [2.6, pose.duplicate()]]

## The body tips over the foot that carries it and drops at each contact; the arms, the
## head and the hat come after it. With something in the hands the shoulders stay level.
static func _gait_keys(cycle: float, thigh_amp: float, shin_amp: float, arm_amp: float,
		lean: float, bob: float, hips_y: float, waddle: float, arm_mode: int,
		crouch_thigh: float, crouch_shin: float) -> Array:
	var keys: Array = []
	var free: bool = arm_mode == ARM_FREE
	for i: int in 9:
		var turn: float = TAU * float(i) / 8.0
		var s: float = sin(turn)
		var tip: float = waddle * cos(turn)  # > 0: over the left foot, while the right one passes
		var late_tip: float = waddle * cos(turn - 0.9)
		var knee_r: float = crouch_shin - shin_amp * (0.5 - 0.5 * cos(turn - KNEE_PHASE))
		var knee_l: float = crouch_shin - shin_amp * (0.5 + 0.5 * cos(turn - KNEE_PHASE))
		var thigh_r: float = crouch_thigh + thigh_amp * s
		var thigh_l: float = crouch_thigh - thigh_amp * s
		var swing: float = -sin(turn - 0.3)
		var late_swing: float = -sin(turn - 1.0)
		var pose: Dictionary = {
			"hips": Vector3(0.0, 9.0 * s, tip),
			"spine": Vector3(lean * 0.5, -5.0 * s, 0.2 * late_tip if free else 0.0),
			"chest": Vector3(lean, -11.0 * s, -0.3 * late_tip if free else -tip),
			"HeadBone": Vector3(-lean * 0.7, 6.0 * s, -0.5 * late_tip if free else 0.0),
			"HatBone": Vector3(2.0 * sin(turn - 0.7), 0.0, -0.5 * waddle * cos(turn - 1.4)),
			"BeardBone": Vector3(3.0 * sin(turn - 1.0), 0.0, -0.8 * late_tip),
			"thigh_r": Vector3(thigh_r, -8.0, 3.0 - 0.6 * tip), "thigh_l": Vector3(thigh_l, 8.0, -3.0 - 0.6 * tip),
			"shin_r": Vector3(knee_r, 0.0, 0.0), "shin_l": Vector3(knee_l, 0.0, 0.0),
			"foot_r": Vector3(-(thigh_r + knee_r) * 0.6, 0.0, 0.0),
			"foot_l": Vector3(-(thigh_l + knee_l) * 0.6, 0.0, 0.0),
			"upper_arm_r": Vector3(arm_amp * swing, 0.0, -ARM_HANG_DEG - late_tip),
			"upper_arm_l": Vector3(-arm_amp * swing, 0.0, ARM_HANG_DEG - late_tip),
			"forearm_r": Extra.elbow(16.0 + 10.0 * late_swing, 1.0),
			"forearm_l": Extra.elbow(16.0 - 10.0 * late_swing, -1.0),
			"hand_r": Vector3(8.0 + 14.0 * late_swing, 0.0, 0.0),
			"hand_l": Vector3(8.0 - 14.0 * late_swing, 0.0, 0.0),
			"hips_pos": Vector3(-0.0045 * tip if free else 0.0,
				hips_y - bob * (0.5 - 0.5 * cos(2.0 * turn)), 0.0)}
		_arm_pose(pose, arm_mode)
		keys.append([cycle * float(i) / 8.0, pose])
	return keys
