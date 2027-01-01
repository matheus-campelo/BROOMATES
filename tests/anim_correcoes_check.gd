extends SceneTree # seconds: 4 # green: ^CORRECOES SUMMARY: [1-9][0-9]* passed, 0 failed
## Correcoes Nota 10 da animacao: crouch_idle vivo, cotovelo em fase
## (medicao), patinagem minima documentada, max_deg como teto de saida,
## prioridade carry em crouch/ar/pouso, respiracao sem cancelamento
## (dono unico), reset/guarda de setup duplo (carry+rig em
## tests/anim_correcoes_rig_tests.gd, chamado daqui: teto de 250 linhas).
## Rodar: godot --headless --path . --script res://tests/anim_correcoes_check.gd

const DT: float = 1.0 / 60.0
const ALL_BONES: Array[String] = ["hips", "spine", "chest", "neck", "HeadBone",
	"HatBone", "BeardBone", "upper_arm_r", "forearm_r", "hand_r",
	"upper_arm_l", "forearm_l", "hand_l", "thigh_r", "shin_r", "foot_r",
	"thigh_l", "shin_l", "foot_l"]

var _failures: int = 0
var _passed: int = 0

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	_test_crouch_idle_alive()
	_test_breath_single_owner()
	_test_skating_table()
	_test_elbow_phase_measured()
	_test_max_deg_output_cap()
	var rig_tests: AnimCorrecoesRigTests = AnimCorrecoesRigTests.new()
	rig_tests.run(self, ALL_BONES)
	_passed += rig_tests.passed
	_failures += rig_tests.failed
	print("CORRECOES SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)

func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS: " + label)
	else:
		_failures += 1
		print("FAIL: " + label)

func _make_skeleton(bones: Array[String]) -> Skeleton3D:
	var skeleton: Skeleton3D = Skeleton3D.new()
	root.add_child(skeleton)
	for i: int in bones.size():
		skeleton.add_bone(bones[i])
		if i > 0:
			skeleton.set_bone_parent(i, i - 1)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)))
	return skeleton

func _pose_range(keys: Array, bone: String, axis: int) -> float:
	var lo: float = 9999.0
	var hi: float = -9999.0
	for key: Array in keys:
		var pose: Dictionary = key[1] as Dictionary
		var v: Vector3 = pose.get(bone, Vector3.ZERO) as Vector3
		var value: float = [v.x, v.y, v.z][axis]
		lo = minf(lo, value)
		hi = maxf(hi, value)
	return hi - lo

func _test_crouch_idle_alive() -> void:
	var keys: Array = WizardAnimationsExtra.crouch_idle_keys({})
	print("crouch_idle: %d chaves, hips_x var=%.3f head_yaw var=%.1f chest_x var=%.3f"
		% [keys.size(), _pose_range(keys, "hips_pos", 0),
		_pose_range(keys, "HeadBone", 1), _pose_range(keys, "chest", 0)])
	_check(keys.size() >= 9, "crouch_idle tem >= 9 chaves (sem sin=0)")
	_check(_pose_range(keys, "hips_pos", 0) > 0.01,
		"crouch_idle troca de peso (nao congelado)")
	_check(_pose_range(keys, "HeadBone", 1) > 5.0,
		"crouch_idle cabeca varre (nao congelado)")
	_check(_pose_range(keys, "upper_arm_r", 0) > 3.0,
		"crouch_idle braco vivo (nao congelado)")

func _test_breath_single_owner() -> void:
	# Keyframe = pose media: chest sem termo temporal em idle/sit/crouch.
	var idle_keys: Array = WizardAnimations.new().call(&"_idle_keys", 0)
	_check(_pose_range(idle_keys, "chest", 0) < 0.001,
		"idle keyframe sem respiracao (dono: breath modifier)")
	_check(_pose_range(WizardAnimationsExtra.sit_idle_keys(), "chest", 0) < 0.001,
		"sit keyframe sem respiracao (sem sinal trocado p/ cancelar)")
	_check(_pose_range(WizardAnimationsExtra.crouch_idle_keys({}), "chest", 0) < 0.001,
		"crouch keyframe sem respiracao")
	# Modifier oscila o chest em torno da media, inspira = X+.
	var skeleton: Skeleton3D = _make_skeleton(ALL_BONES)
	var modifier: WizardBreathModifier = WizardBreathModifier.new()
	skeleton.add_child(modifier)
	modifier.active = false
	modifier.setup(skeleton, WizardLifeData.new(), 0.0)
	modifier.feed_motion(Vector3.ZERO, 0.0, 0.0, true, 0, false, false)
	var chest_idx: int = skeleton.find_bone("chest")
	var lo: float = 999.0
	var hi: float = -999.0
	for frame: int in 600:  # 10 s de idle
		for i: int in skeleton.get_bone_count():
			skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
			skeleton.set_bone_pose_position(i, skeleton.get_bone_rest(i).origin)
		modifier._process_modification()
		var q: Quaternion = skeleton.get_bone_pose_rotation(chest_idx)
		var deg_x: float = rad_to_deg(2.0 * atan2(q.x, q.w))
		lo = minf(lo, deg_x)
		hi = maxf(hi, deg_x)
	print("breath chest_x: min=%.2f max=%.2f (inspira X+)" % [lo, hi])
	_check(hi > 0.5 and lo < -0.5 and hi - lo > 1.5,
		"respiracao do modifier oscila sem cancelamento")

func _test_skating_table() -> void:
	var gaits: Array[StringName] = [&"walk", &"run", &"carry_light_walk",
		&"carry_heavy_walk", &"crouch_walk", &"crouch_carry_light_walk",
		&"crouch_carry_heavy_walk"]
	for anim_name: StringName in gaits:
		var ratio: float = WizardAnimations.skating_ratio(anim_name)
		var design: float = float(WizardAnimations.GAIT_DESIGN_SPEED[anim_name])
		var cadence: float = 2.0 * WizardAnimations.gait_freq_hz(anim_name, design)
		print("patinagem %s: razao=%.2f cadencia=%.2f passos/s" % [anim_name, ratio, cadence])
		_check(ratio <= 1.40 and ratio >= 1.05,
			"patinagem %s no minimo fisico documentado (<=1,40)" % anim_name)
		_check(cadence <= 7.0, "cadencia %s legivel (<=7 passos/s)" % anim_name)
	_check(absf(WizardAnimations.gait_scale(&"walk", 2.6) * 2.0
		- WizardAnimations.gait_scale(&"walk", 5.2)) < 0.01,
		"escala linear: razao de patinagem constante c/ a velocidade")
	_check(WizardAnimations.gait_scale(&"walk", 0.55) < 0.2,
		"piso de escala baixo andando devagar (sem patinar 3x)")

func _test_elbow_phase_measured() -> void:
	var bones: Array[String] = ["upper_arm_r", "forearm_r", "hand_r",
		"upper_arm_l", "forearm_l", "hand_l"]
	var skeleton: Skeleton3D = _make_skeleton(bones)
	var modifier: WizardArmModifier = WizardArmModifier.new()
	skeleton.add_child(modifier)
	modifier.active = false
	modifier.setup(skeleton, WizardLifeData.new(), 0.0)
	var elbow_max: float = -999.0
	var sin_at_max: float = 0.0
	var phase_total: float = 0.0
	var prev_phase: float = 0.0
	for frame: int in 360:  # 6 s andando a 5,2 m/s (fallback de fase)
		modifier.feed_motion(DT, Vector3(0.0, 0.0, -5.2), 0.0, 5.2, true, 0, false, false)
		for i: int in bones.size():
			skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
		modifier.call(&"_step", DT)
		modifier.call(&"_apply")
		var phase: float = float(modifier.get(&"_phase"))
		if frame > 0:
			phase_total += fmod(phase - prev_phase + TAU, TAU)
		prev_phase = phase
		if frame >= 120:
			var q: Quaternion = skeleton.get_bone_pose_rotation(1)
			var elbow: float = rad_to_deg(2.0 * atan2(q.x, q.w))
			if elbow > elbow_max:
				elbow_max = elbow
				sin_at_max = sin(phase)
	var measured_hz: float = phase_total / TAU / (359.0 * DT)
	var expected_hz: float = WizardAnimations.stride_freq_hz(5.2, 0)
	print("cotovelo: pico=%.1f sin(fase_no_pico)=%.2f freq medida=%.3f Hz esperada=%.3f Hz"
		% [elbow_max, sin_at_max, measured_hz, expected_hz])
	_check(sin_at_max < -0.9,
		"cotovelo direito flexiona maximo em sin(fase)=-1 (em fase c/ o clip)")
	_check(absf(measured_hz - expected_hz) / expected_hz < 0.03,
		"frequencia do pulso = frequencia do clip (sem deriva -31%)")
	# Fase explicita do animator manda: pulso segue a fase entregue.
	var elbows: Array[float] = []
	for phase: float in [PI * 0.5, PI * 1.5]:
		for frame: int in 30:
			modifier.feed_motion(DT, Vector3(0.0, 0.0, -5.2), 0.0, 5.2, true,
				0, false, false, phase)
			for i: int in bones.size():
				skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
			modifier.call(&"_step", DT)
			modifier.call(&"_apply")
		var q2: Quaternion = skeleton.get_bone_pose_rotation(1)
		elbows.append(rad_to_deg(2.0 * atan2(q2.x, q2.w)))
	print("fase travada: cotovelo sin=+1 -> %.1f, sin=-1 -> %.1f" % [elbows[0], elbows[1]])
	_check(elbows[1] > elbows[0] + 8.0,
		"com gait_phase do animator, cotovelo segue a fase do clip")
	# Teto de saida do lag sob abuso: acelera e freia no ritmo da mola, que soma cada balanco.
	var lag: float = 0.0
	for frame: int in 300:
		var v: Vector3 = Vector3(0.0, 0.0, 20.0 * absf(float(frame % 40) - 20.0) / 20.0)
		modifier.feed_motion(DT, v, 20.0, 20.0, true, 0, false, false)
		modifier.call(&"_step", DT)
		var arms: Array = modifier.get(&"_arms")
		lag = maxf(lag, absf(float(arms[0].get(&"lag_pitch"))))
	_check(lag <= 38.01, "lag do braco limitado na saida (%.1f <= 38)" % lag)

func _test_max_deg_output_cap() -> void:
	var bones: Array[String] = ["hips", "spine", "chest", "neck",
		"HeadBone", "HatBone", "BeardBone"]
	var skeleton: Skeleton3D = _make_skeleton(bones)
	var data: WizardLifeData = load("res://data/animation/wizard_life.tres") \
		as WizardLifeData
	_check(data != null and is_equal_approx(data.hat_max_deg, 16.0)
		and is_equal_approx(data.beard_max_deg, 15.0),
		"tres carrega os tetos reais (16/15)")
	var modifier: WizardSecondaryModifier = WizardSecondaryModifier.new()
	skeleton.add_child(modifier)
	modifier.active = false
	modifier.setup(skeleton, data, 0.0)
	var hat_max_seen: float = 0.0
	var beard_max_seen: float = 0.0
	for frame: int in 600:  # abuso: vento + yaw + aceleracao alternando
		for i: int in bones.size():
			skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)
		var v: Vector3 = Vector3(8.0 if frame % 40 < 20 else -8.0,
			-8.0 if frame % 60 < 30 else 4.0, -16.0)
		modifier.feed_motion(DT, v, 6.0 if frame % 80 < 40 else -6.0, 16.0,
			false, 0, true, false)
		modifier.call(&"_advance", DT)
		var hat_q: Quaternion = skeleton.get_bone_pose_rotation(5)
		var beard_q: Quaternion = skeleton.get_bone_pose_rotation(6)
		hat_max_seen = maxf(hat_max_seen, maxf(
			absf(rad_to_deg(2.0 * atan2(hat_q.x, hat_q.w))),
			absf(rad_to_deg(2.0 * atan2(hat_q.z, hat_q.w)))))
		beard_max_seen = maxf(beard_max_seen, maxf(
			absf(rad_to_deg(2.0 * atan2(beard_q.x, beard_q.w))),
			absf(rad_to_deg(2.0 * atan2(beard_q.z, beard_q.w)))))
	print("max_deg saida: chapeu pico=%.2f (teto 16) barba pico=%.2f (teto 15)"
		% [hat_max_seen, beard_max_seen])
	_check(hat_max_seen <= 16.01, "hat_max_deg limita a saida (overshoot incluso)")
	_check(beard_max_seen <= 15.01, "beard_max_deg limita a saida (overshoot incluso)")
	_check(hat_max_seen > 10.0, "spring ainda usa a faixa (nao travado)")
	# Bob travado na fase do clip.
	modifier.feed_motion(DT, Vector3(0.0, 0.0, -5.2), 0.0, 5.2, true, 0,
		false, false, 1.0)
	modifier.call(&"_advance", DT)
	_check(is_equal_approx(float(modifier.get(&"_gait_phase")), 2.0),
		"bob do secondary travado em 2x a fase do clip")
