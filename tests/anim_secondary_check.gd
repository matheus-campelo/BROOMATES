extends SceneTree # seconds: 5 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## Check numerico do WizardSecondaryModifier: skeleton sintetico, feed
## roteirizado e leitura do angulo de HatBone/BeardBone em relacao a cabeca.
## Rodar: godot --headless --path . -s tests/anim_secondary_check.gd
## Pitch chapeu X+ = ponta p/ tras; pitch barba X+ = ponta p/ frente;
## roll chapeu Z+ = ponta p/ esquerda; roll barba Z+ = ponta p/ direita.

const DT: float = 1.0 / 60.0
const BONES: Array[String] = ["hips", "spine", "chest", "neck",
	"HeadBone", "HatBone", "BeardBone"]
const PARENTS: Array[int] = [-1, 0, 1, 2, 3, 4, 4]

var _skeleton: Skeleton3D = null
var _modifier: WizardSecondaryModifier = null
var _hat_idx: int = -1
var _beard_idx: int = -1
var _failures: int = 0
var _passed: int = 0

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	_build_skeleton()
	_test_accel_overshoot_and_settle()
	_test_stop_flop_forward()
	_test_yaw_lag()
	_test_idle_sway_alive()
	_test_landing_flop()
	_test_seated_wind()
	_test_same_swing_at_any_frame_rate()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)

func _build_skeleton() -> void:
	_skeleton = Skeleton3D.new()
	root.add_child(_skeleton)
	for i: int in BONES.size():
		_skeleton.add_bone(BONES[i])
		if PARENTS[i] >= 0:
			_skeleton.set_bone_parent(i, PARENTS[i])
		_skeleton.set_bone_rest(i,
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.15, 0.0)))
	_hat_idx = _skeleton.find_bone("HatBone")
	_beard_idx = _skeleton.find_bone("BeardBone")

func _fresh_modifier() -> void:
	if is_instance_valid(_modifier):
		_modifier.free()  # imediato: queue_free diferido vazava p/ o cenario seguinte
	_modifier = WizardSecondaryModifier.new()
	_skeleton.add_child(_modifier)
	_modifier.active = false  # integracao manual, frame a frame
	_modifier.setup(_skeleton, WizardLifeData.new(), 0.0)

func _step(velocity: Vector3, yaw_rate: float, grounded: bool,
		seated: bool, hold_weight: int = 0) -> Vector4:
	# Pose zerada a cada frame, como o AnimationPlayer faz antes do modifier.
	for i: int in BONES.size():
		_skeleton.set_bone_pose_rotation(i,
			_skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
	var speed: float = Vector2(velocity.x, velocity.z).length()
	_modifier.feed_motion(DT, velocity, yaw_rate, speed, grounded, hold_weight, seated, false)
	_modifier._advance(DT)
	_skeleton.force_update_all_bone_transforms()
	# From the head: the body under it leans too.
	var head: Basis = _skeleton.get_bone_global_pose(_skeleton.find_bone("HeadBone")).basis.inverse()
	var hat_up: Vector3 = head * _skeleton.get_bone_global_pose(_hat_idx).basis * Vector3.UP
	var beard_down: Vector3 = head * _skeleton.get_bone_global_pose(_beard_idx).basis \
		* Vector3.DOWN
	return Vector4(
		rad_to_deg(atan2(hat_up.z, hat_up.y)),
		rad_to_deg(atan2(-hat_up.x, hat_up.y)),
		rad_to_deg(atan2(-beard_down.z, -beard_down.y)),
		rad_to_deg(atan2(beard_down.x, -beard_down.y)))

func _test_accel_overshoot_and_settle() -> void:
	_fresh_modifier()
	var peak: float = -999.0
	var peak_time: float = 0.0
	var beard_min: float = 999.0
	# Aceleracao constante -9 m/s2 p/ frente (alvo hat ~10,4 + vento ~2,1).
	for frame: int in 36:
		var v: Vector3 = Vector3(0.0, 0.0, -9.0 * DT * float(frame + 1))
		var ang: Vector4 = _step(v, 0.0, false, false)
		if ang.x > peak:
			peak = ang.x
			peak_time = float(frame + 1) * DT
		beard_min = minf(beard_min, ang.z)
	var plateau_target: float = 9.0 * 1.15 + 5.4 * 0.55 * 0.7
	print("accel: pico hat pitch %.2f graus em %.2f s (alvo plato %.2f, overshoot %.0f%%), barba min %.2f"
		% [peak, peak_time, plateau_target,
			100.0 * (peak / plateau_target - 1.0), beard_min])
	_assert_true(peak > plateau_target * 1.10,
		"hat ultrapassa o alvo (overshoot > 10%)")
	_assert_true(beard_min < -5.0, "barba atrasa p/ tras ao acelerar")
	# Velocidade constante: alvo cai p/ vento ~2,1; mede tempo de assento.
	var last_outside: float = 0.0
	for frame: int in 150:
		var ang: Vector4 = _step(Vector3(0.0, 0.0, -5.4), 0.0, false, false)
		if ang.x > peak:
			peak = ang.x
			peak_time = 0.6 + float(frame + 1) * DT
		if absf(ang.x - 2.08) > 1.2:
			last_outside = float(frame + 1) * DT
	print("accel: pico final %.2f graus em %.2f s; assenta (|erro|<=1,2) apos %.2f s do fim da rampa"
		% [peak, peak_time, last_outside])
	_assert_true(last_outside < 1.6, "spring assenta em menos de 1,6 s")

func _test_stop_flop_forward() -> void:
	_fresh_modifier()
	for frame: int in 90:
		_step(Vector3(0.0, 0.0, -5.4), 0.0, true, false)
	var min_pitch: float = 999.0
	var beard_peak: float = -999.0
	for frame: int in 36:  # desacelera +9 m/s2 ate parar
		var vz: float = -5.4 + 9.0 * DT * float(frame + 1)
		var ang: Vector4 = _step(Vector3(0.0, 0.0, vz), 0.0, true, false)
		min_pitch = minf(min_pitch, ang.x)
		beard_peak = maxf(beard_peak, ang.z)
	for frame: int in 60:
		var ang: Vector4 = _step(Vector3.ZERO, 0.0, true, false)
		min_pitch = minf(min_pitch, ang.x)
		beard_peak = maxf(beard_peak, ang.z)
	print("parada: hat pitch min %.2f graus (ponta p/ frente), barba pico %.2f"
		% [min_pitch, beard_peak])
	_assert_true(min_pitch < -6.0, "ao parar, ponta do chapeu joga p/ frente")
	_assert_true(beard_peak > 5.0, "ao parar, barba joga p/ frente")

func _test_yaw_lag() -> void:
	_fresh_modifier()
	var hat_roll_min: float = 999.0
	var beard_roll_max: float = -999.0
	for frame: int in 60:  # virando p/ esquerda a 3 rad/s, parado no lugar
		var ang: Vector4 = _step(Vector3.ZERO, 3.0, true, false)
		hat_roll_min = minf(hat_roll_min, ang.y)
		beard_roll_max = maxf(beard_roll_max, ang.w)
	print("yaw esquerda: hat roll min %.2f, barba roll max %.2f (lag p/ fora/direita)"
		% [hat_roll_min, beard_roll_max])
	_assert_true(hat_roll_min < -5.0, "virar joga chapeu p/ fora")
	_assert_true(beard_roll_max > 4.0, "virar joga barba p/ fora")

func _test_idle_sway_alive() -> void:
	_fresh_modifier()
	var hat_min: float = 999.0
	var hat_max: float = -999.0
	var beard_min: float = 999.0
	var beard_max: float = -999.0
	for frame: int in 180:
		var ang: Vector4 = _step(Vector3.ZERO, 0.0, true, false)
		hat_min = minf(hat_min, ang.x)
		hat_max = maxf(hat_max, ang.x)
		beard_min = minf(beard_min, ang.z)
		beard_max = maxf(beard_max, ang.z)
	print("idle 3 s: hat pitch varia %.2f graus, barba %.2f graus"
		% [hat_max - hat_min, beard_max - beard_min])
	_assert_true(hat_max - hat_min > 0.5, "estrela nunca 100% morta no idle")
	_assert_true(beard_max - beard_min > 0.5, "barba viva no idle")

func _test_landing_flop() -> void:
	_fresh_modifier()
	var fall_pitch: float = 0.0
	for frame: int in 30:
		fall_pitch = _step(Vector3(0.0, -8.0, 0.0), 0.0, false, false).x
	var hat_min: float = 999.0
	var beard_peak: float = -999.0
	for frame: int in 3:  # impacto: vy -8 -> 0 em 3 frames
		var vy: float = -8.0 + 8.0 * float(frame + 1) / 3.0
		_step(Vector3(0.0, vy, 0.0), 0.0, false, false)
	for frame: int in 45:
		var ang: Vector4 = _step(Vector3.ZERO, 0.0, true, false)
		hat_min = minf(hat_min, ang.x)
		beard_peak = maxf(beard_peak, ang.z)
	print("queda/pouso: hat pitch na queda %.2f, min pos-pouso %.2f; barba pico pos-pouso %.2f"
		% [fall_pitch, hat_min, beard_peak])
	_assert_true(fall_pitch > 3.0, "na queda, vento levanta a ponta do chapeu")
	_assert_true(hat_min < -1.5, "no pouso, ponta do chapeu tomba p/ frente")

func _test_seated_wind() -> void:
	_fresh_modifier()
	var ang: Vector4 = Vector4.ZERO
	for frame: int in 120:  # voo reto a 12 m/s, sem aceleracao
		ang = _step(Vector3(0.0, 0.0, -12.0), 0.0, false, true)
	print("voo 12 m/s: hat pitch %.2f (ponta p/ tras), barba pitch %.2f (p/ tras)"
		% [ang.x, ang.z])
	_assert_true(ang.x > 4.0, "vento do voo inclina chapeu p/ tras")
	_assert_true(ang.z < -6.0, "vento do voo joga barba p/ tras")

## Issue 77: the wizard moves 60 times a second and the springs run once per drawn frame.
func _test_same_swing_at_any_frame_rate() -> void:
	var hats: Array[float] = []
	var beards: Array[float] = []
	for fps: int in [60, 120, 144]:
		_fresh_modifier()
		var hat: float = 0.0
		var beard: float = 0.0
		var ticks: int = 0
		for frame: int in fps:
			while ticks * fps <= frame * 60:
				ticks += 1
				# To the speed of a crouched walk in a tenth of a second.
				var velocity: Vector3 = Vector3(0.0, 0.0, -2.8 * minf(ticks / 6.0, 1.0))
				_modifier.feed_motion(DT, velocity, 0.0, 0.0, true, 0, false, false)
			_modifier._advance(1.0 / fps)
			hat = maxf(hat, _modifier._hat_ang.x)
			beard = minf(beard, _modifier._beard_ang.x)
		hats.append(hat)
		beards.append(beard)
	print("a walk starts, at 60, 120 and 144 fps: hat ", hats, ", beard ", beards)
	for peaks: Array[float] in [hats, beards]:
		var whose: String = "hat" if peaks == hats else "beard"
		_assert_true(absf(peaks[0]) > 3.0, "the %s swings when a walk starts" % whose)
		_assert_true(absf(peaks[1] / peaks[0] - 1.0) < 0.05 and absf(peaks[2] / peaks[0] - 1.0) < 0.05,
			"the %s swings the same at 60, 120 and 144 fps" % whose)

func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: " + label)
	else:
		_failures += 1
		print("FAIL: " + label)
