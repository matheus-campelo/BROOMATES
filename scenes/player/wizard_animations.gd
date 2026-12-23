class_name WizardAnimations
extends RefCounted
## Biblioteca de animacoes procedurais do mago (M0.5, antecipacao do M4.1b).
## O GLB `char_wizard.glb` nao traz animacoes; os keyframes sao gerados aqui
## em codigo e montados num AnimationLibrary p/ o `wizard_animator.gd`.
##
## Pose: Dictionary osso -> Vector3 em GRAUS nos eixos do mundo (frente -Z);
## X positivo balanca membro p/ frente, tronco p/ frente = X negativo.
## `hips_pos` = deslocamento (m) do `hips`; osso omitido numa pose = rest.

const Extra: GDScript = preload("res://scenes/player/wizard_animations_extra.gd")
const BONES: Array[String] = ["hips", "spine", "chest", "neck", "HeadBone", "HatBone", "BeardBone",
	"upper_arm_r", "forearm_r", "hand_r", "upper_arm_l", "forearm_l", "hand_l",
	"thigh_r", "shin_r", "foot_r", "thigh_l", "shin_l", "foot_l"]
const ARM_FREE: int = 0
const ARM_LIGHT: int = 1  # uma mao
const ARM_HEAVY: int = 2  # duas maos

static func build_library(skeleton: Skeleton3D, skeleton_path: NodePath) -> AnimationLibrary:
	var lib: AnimationLibrary = AnimationLibrary.new()
	_add(lib, skeleton, skeleton_path, &"RESET", 0.01, false, [[0.0, {}]])
	_add(lib, skeleton, skeleton_path, &"idle", 2.6, true, _idle_keys(ARM_FREE))
	_add(lib, skeleton, skeleton_path, &"carry_light_idle", 2.6, true, _idle_keys(ARM_LIGHT))
	_add(lib, skeleton, skeleton_path, &"carry_heavy_idle", 2.6, true, _idle_keys(ARM_HEAVY))
	# Pe deslizando: perna efetiva L~0.50 m (quadril->sola); passo =
	# 2*L*sen(amp_coxa), velocidade casada = 2*passo/ciclo. Walk
	# (42 graus, 0.50 s) casa ~2.7 m/s e run (58 graus, 0.38 s) ~4.5
	# m/s, contra 5.2/8.2 do player: casar 100% pediria 7-8 passos/s.
	# Ciclos curtos + amplitude maior cortam o deslize pela metade e
	# leem como trote toy; o robe cobre as pernas e mascara o resto.
	_add(lib, skeleton, skeleton_path, &"walk", 0.5, true,
		_gait_keys(0.5, 42.0, 46.0, 34.0, -7.0, 0.026, -0.015, ARM_FREE, 0.0, 0.0))
	_add(lib, skeleton, skeleton_path, &"run", 0.38, true,
		_gait_keys(0.38, 58.0, 72.0, 50.0, -14.0, 0.05, -0.03, ARM_FREE, 0.0, 0.0))
	_add(lib, skeleton, skeleton_path, &"carry_light_walk", 0.54, true,
		_gait_keys(0.54, 38.0, 42.0, 24.0, -5.0, 0.02, -0.02, ARM_LIGHT, 0.0, 0.0))
	_add(lib, skeleton, skeleton_path, &"carry_heavy_walk", 0.6, true,
		_gait_keys(0.6, 34.0, 40.0, 0.0, 5.0, 0.016, -0.045, ARM_HEAVY, 0.0, 0.0))
	_add(lib, skeleton, skeleton_path, &"crouch_walk", 0.62, true,
		_gait_keys(0.62, 30.0, 34.0, 16.0, -22.0, 0.012, -0.27, ARM_FREE, 62.0, -78.0))
	_add(lib, skeleton, skeleton_path, &"crouch_idle", 2.2, true,
		Extra.crouch_idle_keys())
	_add(lib, skeleton, skeleton_path, &"jump", 0.45, false, _jump_keys())
	_add(lib, skeleton, skeleton_path, &"fall", 0.8, true, _fall_keys())
	_add(lib, skeleton, skeleton_path, &"land", 0.28, false,
		Extra.land_keys(1.0, 1.0))
	_add(lib, skeleton, skeleton_path, &"land_hard", 0.38, false,
		Extra.land_keys(1.45, 1.36))
	_add(lib, skeleton, skeleton_path, &"sit_idle", 2.4, true,
		Extra.sit_idle_keys())
	_add(lib, skeleton, skeleton_path, &"tumble", 1.6, false, _tumble_keys())
	_add(lib, skeleton, skeleton_path, &"pickup", 0.55, false, _pickup_keys())
	return lib

static func _add(lib: AnimationLibrary, skeleton: Skeleton3D, path: NodePath,
		anim_name: StringName, length: float, loops: bool, keys: Array) -> void:
	var anim: Animation = Animation.new()
	anim.length = length
	anim.step = 1.0 / 30.0
	anim.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	var interp: Animation.InterpolationType = Animation.INTERPOLATION_CUBIC
	for bone: String in BONES:
		var idx: int = skeleton.find_bone(bone)
		if idx < 0:
			continue
		var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_interpolation_type(track, interp)
		anim.track_set_path(track, NodePath(str(path) + ":" + bone))
		var rest_q: Quaternion = skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		var global_basis: Basis = skeleton.get_bone_global_rest(idx).basis
		var axis_x: Vector3 = (global_basis.inverse() * Vector3.RIGHT).normalized()
		var axis_y: Vector3 = (global_basis.inverse() * Vector3.UP).normalized()
		var axis_z: Vector3 = (global_basis.inverse() * Vector3.BACK).normalized()
		for key: Array in keys:
			var pose: Dictionary = key[1] as Dictionary
			var deg: Vector3 = pose.get(bone, Vector3.ZERO) as Vector3
			var delta: Quaternion = Quaternion(axis_x, deg_to_rad(deg.x)) \
				* Quaternion(axis_y, deg_to_rad(deg.y)) \
				* Quaternion(axis_z, deg_to_rad(deg.z))
			anim.rotation_track_insert_key(track, float(key[0]), rest_q * delta)
	var hips_idx: int = skeleton.find_bone("hips")
	if hips_idx >= 0:
		var pos_track: int = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_interpolation_type(pos_track, interp)
		anim.track_set_path(pos_track, NodePath(str(path) + ":hips"))
		var rest_pos: Vector3 = skeleton.get_bone_rest(hips_idx).origin
		for key: Array in keys:
			var pose: Dictionary = key[1] as Dictionary
			var offset: Vector3 = pose.get("hips_pos", Vector3.ZERO) as Vector3
			anim.position_track_insert_key(pos_track, float(key[0]), rest_pos + offset)
	lib.add_animation(anim_name, anim)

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

static func _idle_keys(arm_mode: int) -> Array:
	var keys: Array = []
	for i: int in 5:
		var phase: float = float(i) / 4.0
		var breath: float = sin(TAU * phase)
		var pose: Dictionary = {
			"chest": Vector3(-2.0 - 1.6 * breath, 0.0, 0.0),
			"HeadBone": Vector3(1.0, 5.0 * sin(TAU * phase * 0.5), 2.0 * breath),
			"HatBone": Vector3(1.5 * sin(TAU * phase - 0.8), 0.0, 1.5 * breath),
			"BeardBone": Vector3(2.0 * sin(TAU * phase - 1.1), 0.0, 0.0),
			"upper_arm_r": Vector3(2.0 * breath, 0.0, 3.0 + 2.0 * breath),
			"upper_arm_l": Vector3(-2.0 * breath, 0.0, -3.0 - 2.0 * breath),
			"forearm_r": Vector3(8.0 + 3.0 * breath, 0.0, 0.0),
			"forearm_l": Vector3(8.0 - 3.0 * breath, 0.0, 0.0),
			"hips_pos": Vector3(0.0, 0.006 * breath, 0.0),
		}
		_arm_pose(pose, arm_mode)
		if arm_mode == ARM_HEAVY:
			pose["chest"] = Vector3(4.0 - 1.2 * breath, 0.0, 0.0)
			pose["hips_pos"] = Vector3(0.0, -0.035 + 0.004 * breath, 0.0)
		keys.append([phase * 2.6, pose])
	return keys

static func _gait_keys(cycle: float, thigh_amp: float, shin_amp: float, arm_amp: float, lean: float,
		bob: float, hips_y: float, arm_mode: int, crouch_thigh: float, crouch_shin: float) -> Array:
	var keys: Array = []
	var samples: int = 8
	for i: int in samples + 1:
		var phase: float = float(i) / float(samples)
		var s: float = sin(TAU * phase)
		var knee_r: float = crouch_shin - shin_amp * (0.5 - 0.5 * cos(TAU * phase - 1.0))
		var knee_l: float = crouch_shin - shin_amp * (0.5 - 0.5 * cos(TAU * phase - 1.0 - PI))
		var thigh_r: float = crouch_thigh + thigh_amp * s
		var thigh_l: float = crouch_thigh - thigh_amp * s
		var pose: Dictionary = {
			"hips": Vector3(0.0, 7.0 * s, 3.0 * s),
			"chest": Vector3(lean, -8.0 * s, 0.0),
			"spine": Vector3(lean * 0.5, -4.0 * s, 0.0),
			"HeadBone": Vector3(-lean * 0.7, 4.0 * s, 0.0),
			"HatBone": Vector3(4.0 * sin(TAU * phase - 0.7), 0.0, 3.0 * s),
			"BeardBone": Vector3(6.0 * sin(TAU * phase - 1.0), 0.0, 0.0),
			"thigh_r": Vector3(thigh_r, 0.0, 2.0),
			"thigh_l": Vector3(thigh_l, 0.0, -2.0),
			"shin_r": Vector3(knee_r, 0.0, 0.0),
			"shin_l": Vector3(knee_l, 0.0, 0.0),
			"foot_r": Vector3(-(thigh_r + knee_r) * 0.5, 0.0, 0.0),
			"foot_l": Vector3(-(thigh_l + knee_l) * 0.5, 0.0, 0.0),
			"upper_arm_r": Vector3(-arm_amp * s, 0.0, 0.0),
			"upper_arm_l": Vector3(arm_amp * s, 0.0, 0.0),
			"forearm_r": Vector3(16.0 + 10.0 * maxf(0.0, -s), 0.0, 0.0),
			"forearm_l": Vector3(16.0 + 10.0 * maxf(0.0, s), 0.0, 0.0),
			"hips_pos": Vector3(0.0, hips_y - bob * (0.5 + 0.5 * cos(2.0 * TAU * phase)), 0.0),
		}
		_arm_pose(pose, arm_mode)
		keys.append([phase * cycle, pose])
	return keys

static func _jump_keys() -> Array:
	return [
		[0.0, {"hips_pos": Vector3(0.0, -0.06, 0.0), "thigh_r": Vector3(24.0, 0.0, 3.0),
			"thigh_l": Vector3(-14.0, 0.0, -3.0), "shin_r": Vector3(-38.0, 0.0, 0.0),
			"shin_l": Vector3(-20.0, 0.0, 0.0), "chest": Vector3(-8.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-38.0, 0.0, 26.0), "upper_arm_l": Vector3(-38.0, 0.0, -26.0),
			"forearm_r": Vector3(12.0, 0.0, 0.0), "forearm_l": Vector3(12.0, 0.0, 0.0)}],
		[0.18, {"hips_pos": Vector3(0.0, 0.02, 0.0), "thigh_r": Vector3(38.0, 0.0, 4.0),
			"thigh_l": Vector3(6.0, 0.0, -4.0), "shin_r": Vector3(-52.0, 0.0, 0.0),
			"shin_l": Vector3(-30.0, 0.0, 0.0), "foot_r": Vector3(16.0, 0.0, 0.0),
			"foot_l": Vector3(20.0, 0.0, 0.0), "chest": Vector3(-4.0, 0.0, 0.0),
			"HeadBone": Vector3(6.0, 0.0, 0.0), "HatBone": Vector3(8.0, 0.0, 0.0),
			"BeardBone": Vector3(10.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-64.0, 0.0, 38.0), "upper_arm_l": Vector3(-64.0, 0.0, -38.0)}],
		[0.45, {"hips_pos": Vector3(0.0, 0.0, 0.0), "thigh_r": Vector3(26.0, 0.0, 4.0),
			"thigh_l": Vector3(-6.0, 0.0, -4.0), "shin_r": Vector3(-34.0, 0.0, 0.0),
			"shin_l": Vector3(-18.0, 0.0, 0.0), "chest": Vector3(2.0, 0.0, 0.0),
			"upper_arm_r": Vector3(-30.0, 0.0, 44.0), "upper_arm_l": Vector3(-30.0, 0.0, -44.0),
			"forearm_r": Vector3(18.0, 0.0, 0.0), "forearm_l": Vector3(18.0, 0.0, 0.0)}],
	]

static func _fall_keys() -> Array:
	var keys: Array = []
	for i: int in 5:
		var phase: float = float(i) / 4.0
		var s: float = sin(TAU * phase)
		keys.append([phase * 0.8, {
			"chest": Vector3(10.0, 0.0, 4.0 * s), "HeadBone": Vector3(12.0, 0.0, -5.0 * s),
			"HatBone": Vector3(14.0, 0.0, 6.0 * s), "BeardBone": Vector3(18.0 + 5.0 * s, 0.0, 0.0),
			"upper_arm_r": Vector3(-70.0 + 34.0 * s, 0.0, 52.0),
			"upper_arm_l": Vector3(-70.0 - 34.0 * s, 0.0, -52.0),
			"forearm_r": Vector3(24.0, 0.0, 0.0), "forearm_l": Vector3(24.0, 0.0, 0.0),
			"thigh_r": Vector3(30.0 + 16.0 * s, 0.0, 8.0), "thigh_l": Vector3(30.0 - 16.0 * s, 0.0, -8.0),
			"shin_r": Vector3(-40.0, 0.0, 0.0), "shin_l": Vector3(-40.0, 0.0, 0.0),
			"foot_r": Vector3(24.0, 0.0, 0.0), "foot_l": Vector3(24.0, 0.0, 0.0),
		}])
	return keys

static func _tumble_keys() -> Array:
	return [
		[0.0, {"chest": Vector3(6.0, 0.0, 8.0), "HeadBone": Vector3(14.0, 0.0, -10.0),
			"upper_arm_r": Vector3(-88.0, 0.0, 40.0), "upper_arm_l": Vector3(-20.0, 0.0, -58.0),
			"forearm_r": Vector3(30.0, 0.0, 0.0), "forearm_l": Vector3(42.0, 0.0, 0.0),
			"thigh_r": Vector3(44.0, 0.0, 14.0), "thigh_l": Vector3(-18.0, 0.0, -10.0),
			"shin_r": Vector3(-56.0, 0.0, 0.0), "shin_l": Vector3(-24.0, 0.0, 0.0)}],
		[0.3, {"hips_pos": Vector3(0.0, -0.1, 0.0), "chest": Vector3(-4.0, 0.0, -6.0),
			"HeadBone": Vector3(18.0, 12.0, 8.0), "HatBone": Vector3(16.0, 0.0, 10.0),
			"BeardBone": Vector3(20.0, 0.0, -8.0),
			"upper_arm_r": Vector3(-12.0, 0.0, 74.0), "upper_arm_l": Vector3(28.0, 0.0, -66.0),
			"forearm_r": Vector3(18.0, 0.0, 0.0), "forearm_l": Vector3(26.0, 0.0, 0.0),
			"thigh_r": Vector3(18.0, 0.0, 20.0), "thigh_l": Vector3(30.0, 0.0, -16.0),
			"shin_r": Vector3(-30.0, 0.0, 0.0), "shin_l": Vector3(-48.0, 0.0, 0.0),
			"foot_r": Vector3(26.0, 0.0, 0.0), "foot_l": Vector3(26.0, 0.0, 0.0)}],
		[0.85, {"hips_pos": Vector3(0.0, -0.12, 0.0), "chest": Vector3(-2.0, 0.0, 5.0),
			"HeadBone": Vector3(10.0, -14.0, -6.0),
			"upper_arm_r": Vector3(6.0, 0.0, 68.0), "upper_arm_l": Vector3(-8.0, 0.0, -72.0),
			"forearm_r": Vector3(34.0, 0.0, 0.0), "forearm_l": Vector3(14.0, 0.0, 0.0),
			"thigh_r": Vector3(24.0, 0.0, 22.0), "thigh_l": Vector3(12.0, 0.0, -20.0),
			"shin_r": Vector3(-42.0, 0.0, 0.0), "shin_l": Vector3(-26.0, 0.0, 0.0)}],
		[1.3, {"hips_pos": Vector3(0.0, -0.08, 0.0), "chest": Vector3(-10.0, 0.0, 0.0),
			"HeadBone": Vector3(4.0, 0.0, 0.0),
			"upper_arm_r": Vector3(38.0, 0.0, 30.0), "upper_arm_l": Vector3(38.0, 0.0, -30.0),
			"forearm_r": Vector3(20.0, 0.0, 0.0), "forearm_l": Vector3(20.0, 0.0, 0.0),
			"thigh_r": Vector3(36.0, 0.0, 10.0), "thigh_l": Vector3(36.0, 0.0, -10.0),
			"shin_r": Vector3(-58.0, 0.0, 0.0), "shin_l": Vector3(-58.0, 0.0, 0.0)}],
		[1.6, {"hips_pos": Vector3(0.0, -0.03, 0.0), "chest": Vector3(-6.0, 0.0, 0.0),
			"upper_arm_r": Vector3(18.0, 0.0, 12.0), "upper_arm_l": Vector3(18.0, 0.0, -12.0),
			"thigh_r": Vector3(18.0, 0.0, 6.0), "thigh_l": Vector3(18.0, 0.0, -6.0),
			"shin_r": Vector3(-28.0, 0.0, 0.0), "shin_l": Vector3(-28.0, 0.0, 0.0)}],
	]

static func _pickup_keys() -> Array:
	return [
		[0.0, {}],
		[0.22, {"hips_pos": Vector3(0.0, -0.13, 0.03), "spine": Vector3(-16.0, 0.0, 0.0),
			"chest": Vector3(-20.0, 0.0, 0.0), "HeadBone": Vector3(16.0, 0.0, 0.0),
			"thigh_r": Vector3(34.0, 0.0, 4.0), "thigh_l": Vector3(34.0, 0.0, -4.0),
			"shin_r": Vector3(-44.0, 0.0, 0.0), "shin_l": Vector3(-44.0, 0.0, 0.0),
			"upper_arm_r": Vector3(72.0, 0.0, -4.0), "upper_arm_l": Vector3(72.0, 0.0, 4.0),
			"forearm_r": Vector3(8.0, 0.0, 0.0), "forearm_l": Vector3(8.0, 0.0, 0.0),
			"BeardBone": Vector3(-8.0, 0.0, 0.0)}],
		[0.38, {"hips_pos": Vector3(0.0, -0.1, 0.02), "spine": Vector3(-12.0, 0.0, 0.0),
			"chest": Vector3(-14.0, 0.0, 0.0), "HeadBone": Vector3(10.0, 0.0, 0.0),
			"thigh_r": Vector3(26.0, 0.0, 4.0), "thigh_l": Vector3(26.0, 0.0, -4.0),
			"shin_r": Vector3(-34.0, 0.0, 0.0), "shin_l": Vector3(-34.0, 0.0, 0.0),
			"upper_arm_r": Vector3(58.0, 0.0, -6.0), "upper_arm_l": Vector3(58.0, 0.0, 6.0),
			"forearm_r": Vector3(30.0, 0.0, 0.0), "forearm_l": Vector3(30.0, 0.0, 0.0)}],
		[0.55, {}]]
