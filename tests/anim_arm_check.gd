extends SceneTree # seconds: 4 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## Medicao numerica do WizardArmModifier (passe de vida dos bracos):
## esqueleto sintetico com rest identidade, pose resetada a cada passo
## (como a animacao faz) e _step/_apply chamados direto c/ dt fixo.
## Rodar: godot --headless --path . --script res://tests/anim_arm_check.gd

const DT: float = 1.0 / 60.0
const BONES: Array[String] = ["upper_arm_r", "forearm_r", "hand_r",
	"upper_arm_l", "forearm_l", "hand_l"]

var _skeleton: Skeleton3D = null
var _modifier: WizardArmModifier = null
var _failures: int = 0
var _passed: int = 0


func _initialize() -> void:
	# Diferido: _step le global_transform do esqueleto, que exige a
	# arvore iterando (no _initialize sincrono, !is_inside_tree).
	call_deferred(&"_run")


func _run() -> void:
	_test_elbow_alive()
	_test_stop_overshoot()
	_test_yaw_lag()
	_test_heavy_tremor_and_firm()
	_test_seated_and_tumbled()
	_test_same_swing_at_any_frame_rate()
	_free_rig()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failures])
	print("ARM CHECK: %s (%d falhas)" % ["OK" if _failures == 0 else "FALHOU", _failures])
	quit(0 if _failures == 0 else 1)


func _free_rig() -> void:
	# Rig anterior liberado de verdade (antes vazava: "resources still
	# in use at exit" mascarava erro real no log do CI).
	if is_instance_valid(_modifier):
		_modifier.free()
	if is_instance_valid(_skeleton):
		_skeleton.free()
	_modifier = null
	_skeleton = null


func _make_rig() -> void:
	_free_rig()
	_skeleton = Skeleton3D.new()
	root.add_child(_skeleton)  # setup le rest global: precisa estar na arvore
	var parents: Array[int] = [-1, 0, 1, -1, 3, 4]
	for i: int in BONES.size():
		_skeleton.add_bone(BONES[i])
		if parents[i] >= 0:
			_skeleton.set_bone_parent(i, parents[i])
		_skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY,
			Vector3(0.3 if i < 3 else -0.3, -0.25 * float(i % 3), 0.0)))
	_modifier = WizardArmModifier.new()
	_skeleton.add_child(_modifier)
	_modifier.active = false  # avanco manual via _step/_apply, sem frame real
	_modifier.setup(_skeleton, WizardLifeData.new(), 0.0)


func _frame(velocity: Vector3, yaw_rate: float, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool) -> void:
	_modifier.feed_motion(DT, velocity, yaw_rate, speed, grounded, hold_weight, seated, tumbled)
	for i: int in BONES.size():
		_skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	_modifier.call(&"_step", DT)
	_modifier.call(&"_apply")


func _deg_x(bone: int) -> float:
	var q: Quaternion = _skeleton.get_bone_pose_rotation(bone)
	return rad_to_deg(2.0 * atan2(q.x, q.w))


func _deg_z(bone: int) -> float:
	var q: Quaternion = _skeleton.get_bone_pose_rotation(bone)
	return rad_to_deg(2.0 * atan2(q.z, q.w))


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failures += 1
		push_error("FAIL: %s" % label)


func _test_elbow_alive() -> void:
	_make_rig()
	var elbow_min: float = 999.0
	var elbow_max: float = -999.0
	var hand_min: float = 999.0
	var hand_max: float = -999.0
	for frame: int in 180:  # 3 s andando a 5,2 m/s
		_frame(Vector3(0.0, 0.0, -5.2), 0.0, 5.2, true, 0, false, false)
		if frame >= 60:
			elbow_min = minf(elbow_min, _deg_x(1))
			elbow_max = maxf(elbow_max, _deg_x(1))
			hand_min = minf(hand_min, _deg_x(2))
			hand_max = maxf(hand_max, _deg_x(2))
	print("walk: cotovelo_r aditivo min=%.1f max=%.1f | mao_r min=%.1f max=%.1f"
		% [elbow_min, elbow_max, hand_min, hand_max])
	_check(elbow_min >= 10.0, "cotovelo nunca reto (min >= 10 graus aditivos)")
	_check(elbow_max - elbow_min > 8.0, "cotovelo varia > 8 graus no ciclo")
	_check(hand_max - hand_min > 2.0, "mao tem movimento proprio (lag)")


func _test_stop_overshoot() -> void:
	_make_rig()
	for frame: int in 90:  # correndo a 8 m/s
		_frame(Vector3(0.0, 0.0, -8.0), 0.0, 8.0, true, 0, false, false)
	var pitch_max: float = -999.0
	var pitch_min_after: float = 999.0
	var seen_max: bool = false
	for frame: int in 120:  # para de repente e observa 2 s
		_frame(Vector3.ZERO, 0.0, 0.0, true, 0, false, false)
		var pitch: float = _deg_x(0)
		if pitch > pitch_max:
			pitch_max = pitch
			seen_max = true
		elif seen_max:
			pitch_min_after = minf(pitch_min_after, pitch)
	print("stop: upper_arm_r pitch max=%.1f min_apos=%.1f" % [pitch_max, pitch_min_after])
	_check(pitch_max > 6.0, "braco continua p/ frente ao parar (> 6 graus)")
	_check(pitch_min_after < -1.5, "overshoot: volta passando do zero (< -1,5 graus)")


func _test_yaw_lag() -> void:
	_make_rig()
	var roll_max: float = 0.0
	for frame: int in 60:  # virando rapido no lugar
		_frame(Vector3.ZERO, 3.0, 0.0, true, 0, false, false)
		roll_max = maxf(roll_max, absf(_deg_z(0)))
	print("yaw: upper_arm_r roll max=%.1f" % roll_max)
	_check(roll_max > 4.0, "bracos atrasam ao virar (roll > 4 graus)")


func _test_heavy_tremor_and_firm() -> void:
	_make_rig()
	var elbow_min: float = 999.0
	var elbow_max: float = -999.0
	var elbow_sum: float = 0.0
	var samples: int = 0
	for frame: int in 240:  # pesado andando a 3 m/s
		_frame(Vector3(0.0, 0.0, -3.0), 0.0, 3.0, true, 2, false, false)
		if frame >= 120:
			var elbow: float = _deg_x(1)
			elbow_min = minf(elbow_min, elbow)
			elbow_max = maxf(elbow_max, elbow)
			elbow_sum += elbow
			samples += 1
	var elbow_mean: float = elbow_sum / float(samples)
	print("heavy: cotovelo_r min=%.1f max=%.1f media=%.1f"
		% [elbow_min, elbow_max, elbow_mean])
	_check(elbow_max - elbow_min > 1.2, "tremor/bob de esforco presente no pesado")
	_check(elbow_mean < 14.0, "braco firme no pesado (media < base livre)")


func _test_seated_and_tumbled() -> void:
	_make_rig()
	for frame: int in 120:
		_frame(Vector3.ZERO, 0.0, 0.0, true, 0, true, false)
	var seated_pitch: float = _deg_x(0)
	var seated_elbow: float = _deg_x(1)
	for frame: int in 120:
		_frame(Vector3.ZERO, 0.0, 0.0, true, 0, false, true)
	var tumbled_pitch: float = _deg_x(0)
	var tumbled_elbow: float = _deg_x(1)
	print("seated: pitch=%.1f cotovelo=%.1f | tumbled: pitch=%.1f cotovelo=%.1f"
		% [seated_pitch, seated_elbow, tumbled_pitch, tumbled_elbow])
	# Orcamento sentado: a pose sit_idle ja segura o cabo (ombro 52,
	# cotovelo 24); o aditivo e contido p/ nao tirar a mao do cabo.
	_check(seated_pitch > 2.0 and seated_pitch < 10.0
		and seated_elbow > 6.0 and seated_elbow < 16.0,
		"sentado: aditivo contido sobre a pose do cabo (pitch/cotovelo)")
	_check(absf(tumbled_pitch) < 3.0 and tumbled_elbow < 3.0, "tombado solta (minimo)")


## Issue 77: the wizard moves 60 times a second and the springs run once per drawn frame.
func _test_same_swing_at_any_frame_rate() -> void:
	var peaks: Array[float] = []
	for fps: int in [60, 120, 144]:
		_make_rig()
		var peak: float = 0.0
		var ticks: int = 0
		for frame: int in fps:
			while ticks * fps <= frame * 60:
				ticks += 1
				# From the speed of a crouched walk to a stop in a tenth of a second.
				var velocity: Vector3 = Vector3(0.0, 0.0, -2.8 * maxf(1.0 - ticks / 6.0, 0.0))
				_modifier.feed_motion(DT, velocity, 0.0, 0.0, true, 0, false, false)
			_modifier._step(1.0 / fps)
			peak = maxf(peak, _modifier._arms[0].lag_pitch)
		peaks.append(peak)
	print("a walk stops, at 60, 120 and 144 fps: arm ", peaks)
	_check(peaks[0] > 3.0, "the arm swings on when a walk stops")
	_check(absf(peaks[1] / peaks[0] - 1.0) < 0.05 and absf(peaks[2] / peaks[0] - 1.0) < 0.05,
		"the arm swings the same at 60, 120 and 144 fps")
