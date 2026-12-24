class_name AnimCorrecoesRigTests
extends RefCounted
## Parte rig/carry de tests/anim_correcoes_check.gd (split Nota 10
## Onda 2 p/ respeitar o teto de 250 linhas/script): prioridade carry
## em crouch/ar/pouso, gait_phase real do clip, setup duplo idempotente
## (animator e rig), teleporte sem congelar derivadas e troca de
## skeleton sem vazar modifiers. Chamado pelo check principal, que
## absorve passed/failed no resumo CORRECOES SUMMARY.

const DT: float = 1.0 / 60.0

var passed: int = 0
var failed: int = 0

var _tree: SceneTree = null
var _all_bones: Array[String] = []


func run(tree: SceneTree, all_bones: Array[String]) -> void:
	_tree = tree
	_all_bones = all_bones
	_test_carry_priority_and_gait_phase()
	_test_rig_setup_reset_teleport()


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + label)
	else:
		failed += 1
		print("FAIL: " + label)


func _make_skeleton(bones: Array[String]) -> Skeleton3D:
	var skeleton: Skeleton3D = Skeleton3D.new()
	_tree.root.add_child(skeleton)
	for i: int in bones.size():
		skeleton.add_bone(bones[i])
		if i > 0:
			skeleton.set_bone_parent(i, i - 1)
		skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)))
	return skeleton


func _test_carry_priority_and_gait_phase() -> void:
	var container: Node3D = Node3D.new()
	_tree.root.add_child(container)
	var skeleton: Skeleton3D = _make_skeleton(_all_bones)
	skeleton.reparent(container)
	skeleton.name = "Skeleton3D"
	var animator: WizardAnimator = WizardAnimator.new()
	container.add_child(animator)
	animator.setup(skeleton, NodePath("Skeleton3D"))
	animator.setup(skeleton, NodePath("Skeleton3D"))  # duplo: idempotente
	_check(animator.has_wizard_animation(&"crouch_carry_heavy_walk")
		and animator.current_animation_name() == &"idle",
		"setup duplo do animator nao quebra nem duplica")
	var cases: Array = [
		[2.0, true, 0.0, true, 2, &"crouch_carry_heavy_walk"],
		[0.0, true, 0.0, true, 1, &"crouch_carry_light_idle"],
		[3.0, false, 5.0, false, 2, &"jump_carry_heavy"],
		[3.0, false, -5.0, false, 1, &"fall_carry_light"],
		[2.8, true, 0.0, true, 0, &"crouch_walk"]]
	for c: Array in cases:
		animator.reset_pose()
		animator.update_locomotion(DT, float(c[0]), bool(c[1]), float(c[2]),
			bool(c[3]), int(c[4]), false)
		_check(animator.current_animation_name() == (c[5] as StringName),
			"prioridade carry: " + str(c[5]))
	animator.reset_pose()
	animator.update_locomotion(DT, 3.0, false, -6.0, false, 2, false)
	animator.update_locomotion(DT, 0.0, true, 0.0, false, 2, false)
	_check(animator.current_animation_name() == &"land_carry_heavy",
		"pouso carregando segura o objeto (land_carry_heavy)")
	animator.reset_pose()
	animator.update_locomotion(DT, 0.0, true, 0.0, false, 0, false, true)
	animator.play_pickup()
	_check(animator.current_animation_name() == &"sit_idle",
		"sentado nao recolhe (pickup nao rouba o sit_idle)")
	animator.reset_pose()
	_check(animator.gait_phase() < 0.0, "gait_phase = -1 fora de gait")
	animator.update_locomotion(DT, 5.2, true, 0.0, false, 0, false)
	animator.advance(0.1)
	var phase: float = animator.gait_phase()
	print("gait_phase apos 0,1 s de walk: %.3f rad" % phase)
	_check(phase > 0.0 and phase < TAU, "gait_phase expoe a fase real do clip")

func _test_rig_setup_reset_teleport() -> void:
	var skeleton: Skeleton3D = _make_skeleton(_all_bones)
	var rig: WizardLifeRig = WizardLifeRig.new()
	_tree.root.add_child(rig)
	rig.setup(skeleton, 0.0)
	rig.setup(skeleton, 0.0)  # duplo
	var modifier_children: int = 0
	for child: Node in skeleton.get_children():
		if child is SkeletonModifier3D:
			modifier_children += 1
	_check(rig.modifier_count() == 3 and modifier_children == 3,
		"setup duplo do rig nao duplica modifiers")
	rig.feed(DT, Vector3.ZERO, 0.0, 0.0, true, 0, false, false)
	rig.feed(DT, Vector3(0.05, 0.0, 0.0), 0.1, 3.0, true, 0, false, false)
	rig.feed(DT, Vector3(100.0, 0.0, 0.0), 3.0, 0.0, true, 0, false, false)
	_check((rig.get(&"_velocity") as Vector3).length() < 0.01
		and absf(float(rig.get(&"_yaw_rate"))) < 0.01,
		"teleporte zera velocidade/yaw derivados (nao congela)")
	rig.feed(DT, Vector3(100.05, 0.0, 0.0), 3.0, 3.0, true, 0, false, false)
	_check((rig.get(&"_velocity") as Vector3).length() > 0.1,
		"feed volta a derivar apos o snap")
	rig.reset()
	_check((rig.get(&"_velocity") as Vector3).is_zero_approx()
		and not bool(rig.get(&"_has_prev")), "reset do rig zera derivadas")
	var skeleton2: Skeleton3D = _make_skeleton(_all_bones)
	rig.setup(skeleton2, 0.0)
	var old_children: int = 0
	for child: Node in skeleton.get_children():
		if child is SkeletonModifier3D:
			old_children += 1
	_check(rig.modifier_count() == 3 and old_children == 0,
		"troca de skeleton remove modifiers antigos")
