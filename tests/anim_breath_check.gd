extends SceneTree # seconds: 5 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## Check numerico do WizardBreathModifier (idle vivo): esqueleto sintetico
## com hierarquia ramificada do rig (bracos do chest, coxas do hips),
## pose resetada a cada passo (como o AnimationPlayer faz) e asserts
## granulares nomeados por cenario. Cada cenario usa rig fresco liberado
## no fim (isolamento); repetir o idle prova determinismo.
##
## DT: o modifier nao expoe avanco com dt explicito (assinatura do
## SkeletonModifier3D nao traz delta) e usa get_process_delta_time() com
## fallback 1/60. Rodando sincrono no _initialize, o delta e 0 e o
## fallback vale: 240 passos de convergencia + 481 de medicao = 8 s a
## 60 Hz. O assert de pre-condicao abaixo trava esse contrato: se um dia
## o delta deixar de ser 0 aqui, o check falha alto em vez de medir com
## dt silenciosamente diferente. (Expor dt no modifier = gameplay, fora
## do escopo desta frente.)
## Rodar: godot --headless --path . --script res://tests/anim_breath_check.gd

const BONES: Array[String] = ["hips", "spine", "chest", "neck", "HeadBone",
	"upper_arm_r", "forearm_r", "hand_r", "upper_arm_l", "forearm_l",
	"hand_l", "thigh_r", "thigh_l"]
const PARENTS: Array[int] = [-1, 0, 1, 2, 3, 2, 5, 6, 2, 8, 9, 0, 0]
const WARMUP_STEPS: int = 240
const MEASURE_STEPS: int = 481  # 8 s a 60 Hz (fallback documentado acima)

var _passed: int = 0
var _failed: int = 0
var _dt_checked: bool = false


class Sample:
	## Amplitudes (max-min) medidas num cenario; tipado, sem Dictionary.
	var chest_deg: float = 0.0
	var spine_deg: float = 0.0
	var head_deg: float = 0.0
	var arm_r_deg: float = 0.0
	var thigh_deg: float = 0.0
	var hips_x_m: float = 0.0
	var hips_y_m: float = 0.0

	func all_finite() -> bool:
		return is_finite(chest_deg) and is_finite(spine_deg) \
			and is_finite(head_deg) and is_finite(arm_r_deg) \
			and is_finite(thigh_deg) and is_finite(hips_x_m) \
			and is_finite(hips_y_m)


func _initialize() -> void:
	var idle: Sample = _sample(Vector3.ZERO, 0.0, true, 0, false, false)
	var idle_repeat: Sample = _sample(Vector3.ZERO, 0.0, true, 0, false, false)
	var walk: Sample = _sample(Vector3(0.0, 0.0, -3.0), 3.0, true, 0, false, false)
	var run: Sample = _sample(Vector3(0.0, 0.0, -7.0), 7.0, true, 0, false, false)
	var seated: Sample = _sample(Vector3.ZERO, 0.0, true, 0, true, false)
	var tumbled: Sample = _sample(Vector3.ZERO, 0.0, true, 0, false, true)
	var air: Sample = _sample(Vector3(0.0, -3.0, 0.0), 0.0, false, 0, false, false)
	var heavy: Sample = _sample(Vector3.ZERO, 0.0, true, 2, false, false)
	_report("IDLE", idle)
	_report("WALK", walk)
	_report("RUN", run)
	_report("SEAT", seated)
	_report("TUMBLE", tumbled)
	_report("AIR", air)
	_report("HEAVY", heavy)
	_check_idle(idle)
	_check_attenuation(idle, walk, run)
	_check_seated_tumbled_air(idle, seated, tumbled, air)
	_check_heavy(idle, heavy)
	_check_determinism(idle, idle_repeat)
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	print("BREATH_CHECK: ", "PASS" if _failed == 0 else "FAIL")
	quit(0 if _failed == 0 else 1)


func _check_idle(idle: Sample) -> void:
	_check(idle.all_finite(), "idle: amplitudes finitas (sem NaN/Inf)")
	_check(idle.chest_deg > 1.5 and idle.chest_deg < 4.5,
		"idle: respiracao no peito 1,5-4,5 graus (%.2f)" % idle.chest_deg)
	_check(idle.spine_deg > 0.7 and idle.spine_deg < idle.chest_deg,
		"idle: spine acompanha menor que chest (%.2f < %.2f)"
		% [idle.spine_deg, idle.chest_deg])
	_check(idle.hips_x_m > 0.015 and idle.hips_x_m < 0.06,
		"idle: sway/troca de peso 1,5-6 cm (%.4f m)" % idle.hips_x_m)
	_check(idle.hips_y_m > 0.004 and idle.hips_y_m < 0.02,
		"idle: quadril sobe/desce com a respiracao (%.4f m)" % idle.hips_y_m)
	_check(idle.head_deg > 4.0 and idle.head_deg < 14.0,
		"idle: cabeca vagando 4-14 graus (%.2f)" % idle.head_deg)
	# Braco tem dono unico (WizardArmModifier): breath nao soma nele.
	_check(idle.arm_r_deg < 0.01,
		"idle: breath nao mexe no braco (dono: arm modifier) (%.2f)" % idle.arm_r_deg)
	_check(idle.thigh_deg > 1.0,
		"idle: coxa compensa sway p/ pe nao deslizar (%.2f)" % idle.thigh_deg)


func _check_attenuation(idle: Sample, walk: Sample, run: Sample) -> void:
	_check(walk.hips_x_m < idle.hips_x_m and run.hips_x_m < walk.hips_x_m,
		"atenuacao monotonica do sway: idle %.4f > walk %.4f > run %.4f"
		% [idle.hips_x_m, walk.hips_x_m, run.hips_x_m])
	_check(run.hips_x_m < idle.hips_x_m * 0.2,
		"correndo: sway quase some (<20% do idle)")
	_check(run.chest_deg < idle.chest_deg * 0.4,
		"correndo: respiracao aditiva recua (<40%% do idle, %.2f)" % run.chest_deg)
	_check(run.head_deg < idle.head_deg * 0.5,
		"correndo: cabeca para de vagar (<50%% do idle, %.2f)" % run.head_deg)


func _check_seated_tumbled_air(idle: Sample, seated: Sample,
		tumbled: Sample, air: Sample) -> void:
	_check(seated.chest_deg > 0.8,
		"sentado: respiracao continua (%.2f graus)" % seated.chest_deg)
	_check(seated.hips_x_m < 0.001 and seated.thigh_deg < 0.001,
		"sentado: sem sway nem compensacao de coxa (quadril preso)")
	_check(seated.head_deg > 2.0,
		"sentado: cabeca segue viva (%.2f graus)" % seated.head_deg)
	_check(tumbled.head_deg < 0.6,
		"tombado: cabeca nao vaga (%.2f graus)" % tumbled.head_deg)
	_check(tumbled.hips_x_m < 0.001,
		"tombado: sem sway de quadril")
	_check(tumbled.chest_deg > 0.2 and tumbled.chest_deg < idle.chest_deg * 0.5,
		"tombado: respiracao reduzida mas presente (%.2f)" % tumbled.chest_deg)
	_check(tumbled.arm_r_deg < 0.01,
		"tombado: breath segue sem tocar no braco (%.2f)" % tumbled.arm_r_deg)
	_check(air.hips_x_m < 0.001 and air.chest_deg < idle.chest_deg * 0.4,
		"no ar: sem sway e respiracao recuada (%.2f)" % air.chest_deg)


func _check_heavy(idle: Sample, heavy: Sample) -> void:
	_check(absf(heavy.chest_deg - idle.chest_deg) < idle.chest_deg * 0.15,
		"pesado: respiracao nao e suprimida pelo peso (%.2f vs %.2f)"
		% [heavy.chest_deg, idle.chest_deg])
	_check(heavy.arm_r_deg < 0.01,
		"pesado: breath nao disputa a mao ocupada (%.2f)" % heavy.arm_r_deg)
	_check(heavy.head_deg > 3.0 and heavy.head_deg < idle.head_deg,
		"pesado: cabeca vaga menos, mas vaga (%.2f vs %.2f)"
		% [heavy.head_deg, idle.head_deg])


func _check_determinism(first: Sample, second: Sample) -> void:
	var max_diff: float = maxf(absf(first.chest_deg - second.chest_deg),
		maxf(absf(first.head_deg - second.head_deg),
		absf(first.hips_x_m - second.hips_x_m)))
	_check(max_diff < 0.0001,
		"determinismo: repetir idle em rig fresco reproduz (diff=%.6f)" % max_diff)


func _sample(velocity: Vector3, speed: float, grounded: bool,
		hold_weight: int, seated: bool, tumbled: bool) -> Sample:
	var skeleton: Skeleton3D = Skeleton3D.new()
	root.add_child(skeleton)
	for i: int in BONES.size():
		skeleton.add_bone(BONES[i])
		if PARENTS[i] >= 0:
			skeleton.set_bone_parent(i, PARENTS[i])
		skeleton.set_bone_rest(i,
			Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)))
	var modifier: WizardBreathModifier = WizardBreathModifier.new()
	skeleton.add_child(modifier)
	modifier.setup(skeleton, WizardLifeData.new(), 0.0)
	if not _dt_checked:  # uma vez basta; vale p/ todos os cenarios sincronos
		_dt_checked = true
		_check(modifier.get_process_delta_time() == 0.0,
			"pre-condicao dt: delta 0 no _initialize (fallback 1/60 do modifier)")
	modifier.feed_motion(velocity, 0.0, speed, grounded, hold_weight,
		seated, tumbled)
	for warm: int in WARMUP_STEPS:  # converge os pesos suavizados
		_reset_pose(skeleton)
		modifier._process_modification()
	var sample: Sample = Sample.new()
	var lo: Array[float] = []
	var hi: Array[float] = []
	lo.resize(7)
	hi.resize(7)
	for i: int in 7:
		lo[i] = INF
		hi[i] = -INF
	for step: int in MEASURE_STEPS:
		_reset_pose(skeleton)
		modifier._process_modification()
		var values: Array[float] = _read_values(skeleton)
		for i: int in 7:
			lo[i] = minf(lo[i], values[i])
			hi[i] = maxf(hi[i], values[i])
	sample.chest_deg = hi[0] - lo[0]
	sample.spine_deg = hi[1] - lo[1]
	sample.head_deg = hi[2] - lo[2]
	sample.arm_r_deg = hi[3] - lo[3]
	sample.thigh_deg = hi[4] - lo[4]
	sample.hips_x_m = hi[5] - lo[5]
	sample.hips_y_m = hi[6] - lo[6]
	skeleton.free()  # rig isolado por cenario, sem vazar p/ o proximo
	return sample


func _read_values(skeleton: Skeleton3D) -> Array[float]:
	return [
		rad_to_deg(skeleton.get_bone_pose_rotation(2).get_angle()),
		rad_to_deg(skeleton.get_bone_pose_rotation(1).get_angle()),
		rad_to_deg(skeleton.get_bone_pose_rotation(4).get_angle()),
		rad_to_deg(skeleton.get_bone_pose_rotation(5).get_angle()),
		rad_to_deg(skeleton.get_bone_pose_rotation(11).get_angle()),
		skeleton.get_bone_pose_position(0).x,
		skeleton.get_bone_pose_position(0).y,
	]


func _reset_pose(skeleton: Skeleton3D) -> void:
	for i: int in skeleton.get_bone_count():
		skeleton.set_bone_pose_position(i, skeleton.get_bone_rest(i).origin)
		skeleton.set_bone_pose_rotation(i, Quaternion.IDENTITY)


func _report(label: String, sample: Sample) -> void:
	print("%s chest=%.2f spine=%.2f head=%.2f arm=%.2f thigh=%.2f hips_x=%.4f hips_y=%.4f"
		% [label, sample.chest_deg, sample.spine_deg, sample.head_deg,
		sample.arm_r_deg, sample.thigh_deg, sample.hips_x_m, sample.hips_y_m])


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
