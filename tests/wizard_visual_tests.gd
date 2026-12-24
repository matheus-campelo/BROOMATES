class_name WizardVisualTests
extends RefCounted
## Suite do mago game-ready + animacoes procedurais (M0.5), chamada por
## tests/run_tests.gd. Sem o GLB (upload LFS pendente) valida o fallback
## greybox; com o GLB valida esqueleto, AnimationLibrary, camada de vida,
## variantes P1-P4 e isolamento da capsula entre instancias.

var passed: int = 0
var failed: int = 0

var _tree: SceneTree = null


func run(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	await _test_wizard_visual_and_animations(world)
	await _test_capsule_isolation(world)


func _test_wizard_visual_and_animations(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null("WizardPlayer") as WizardPlayer
	var visual: WizardVisual = wizard.get_node_or_null("VisualRoot") as WizardVisual if wizard else null
	_assert_true(visual != null, "VisualRoot has WizardVisual script")
	if visual == null:
		return
	var model_present: bool = FileAccess.file_exists(WizardVisual.MODEL_PATH)
	_assert_true(visual.has_model() == model_present, "Wizard model loaded iff GLB present (LFS)")
	if not model_present:
		_assert_true(visual.is_cosmetic_visible(&"hat"), "Greybox fallback hat visible without GLB")
		print("NOTE: char_wizard.glb ausente (upload LFS pendente); fallback greybox ativo")
		return
	var skeleton: Skeleton3D = visual.get_skeleton()
	_assert_true(skeleton != null and skeleton.get_bone_count() == 20, "Skeleton has 20 bones/sockets")
	var bones_ok: bool = true
	for bone: String in ["HatBone", "BeardBone", "HeadBone", "hips", "hand_r", "hand_l"]:
		bones_ok = bones_ok and skeleton.find_bone(bone) >= 0
	_assert_true(bones_ok, "Socket bones Hat/Beard/Head + hips/hands exist")
	var animator: WizardAnimator = visual.get_animator()
	var expected: Array[StringName] = [&"idle", &"walk", &"run", &"crouch_idle", &"crouch_walk", &"jump",
		&"fall", &"carry_light_idle", &"carry_light_walk", &"carry_heavy_idle", &"carry_heavy_walk",
		&"tumble", &"pickup", &"land", &"land_hard", &"sit_idle", &"RESET"]
	var all_present: bool = animator.is_ready_anim()
	for anim_name: StringName in expected:
		all_present = all_present and animator.has_wizard_animation(anim_name)
	_assert_true(all_present, "AnimationLibrary has 16 procedural animations + RESET")
	var cases: Array = [[0.0, true, 0.0, false, 0, &"idle"], [5.2, true, 0.0, false, 0, &"walk"],
		[8.2, true, 0.0, false, 0, &"run"], [0.0, true, 0.0, true, 0, &"crouch_idle"],
		[2.8, true, 0.0, true, 0, &"crouch_walk"], [0.0, true, 0.0, false, 1, &"carry_light_idle"],
		[4.0, true, 0.0, false, 2, &"carry_heavy_walk"], [3.0, false, 4.0, false, 0, &"jump"],
		[3.0, false, -4.0, false, 0, &"fall"]]
	for c: Array in cases:
		animator.update_locomotion(0.016, float(c[0]), bool(c[1]), float(c[2]), bool(c[3]), int(c[4]), false)
		_assert_true(animator.current_animation_name() == (c[5] as StringName), "Animator picks " + str(c[5]))
	animator.play(&"run", 0.0)
	animator.advance(0.13)
	var foot_r: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("foot_r")).origin
	_assert_true(absf(foot_r.z) > 0.1, "Run animation swings foot_r off rest pose")
	animator.reset_pose()
	var foot_rest: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("foot_r")).origin
	_assert_true(absf(foot_rest.z) < 0.05, "RESET returns bones to rest pose")
	var life_rig: WizardLifeRig = visual.get_life_rig()
	_assert_true(life_rig != null and life_rig.modifier_count() == 3,
		"Life layer: 3 additive modifiers (breath/secondary/arms)")
	animator.update_locomotion(0.016, 0.0, true, 0.0, false, 0, false, true)
	_assert_true(animator.current_animation_name() == &"sit_idle",
		"Animator picks sit_idle when seated")
	animator.update_locomotion(0.016, 0.0, true, 0.0, false, 0, false)
	var hat_idx: int = skeleton.find_bone("HatBone")
	var chest_idx: int = skeleton.find_bone("chest")
	var hat_min: Vector3 = Vector3.INF
	var hat_max: Vector3 = -Vector3.INF
	var chest_min_y: float = INF
	var chest_max_y: float = -INF
	for i: int in 240:
		await _tree.physics_frame
		var hat_pos: Vector3 = skeleton.get_bone_global_pose(hat_idx).origin
		hat_min = hat_min.min(hat_pos)
		hat_max = hat_max.max(hat_pos)
		var chest_y: float = skeleton.get_bone_global_pose(chest_idx).origin.y
		chest_min_y = minf(chest_min_y, chest_y)
		chest_max_y = maxf(chest_max_y, chest_y)
	var hat_sway: float = (hat_max - hat_min).length()
	_assert_true(hat_sway > 0.004,
		"Idle alive: hat/star keeps moving (sway=%.4f m)" % hat_sway)
	_assert_true(chest_max_y - chest_min_y > 0.002,
		"Idle alive: breathing moves chest (dy=%.4f m)" % (chest_max_y - chest_min_y))
	var boots: MeshInstance3D = skeleton.get_node("boots") as MeshInstance3D
	var boots_aabb: AABB = boots.global_transform * boots.get_aabb()
	_assert_true(boots_aabb.position.y > -0.06 and boots_aabb.position.y < 0.09, "Boots on ground min_y=%.3f" % boots_aabb.position.y)
	wizard.set_color_variant(1)
	var robe: MeshInstance3D = skeleton.get_node("robe") as MeshInstance3D
	_assert_true(robe.get_surface_override_material(0) != null, "P2 variant applies remapped atlas")
	wizard.set_color_variant(0)
	_assert_true(robe.get_surface_override_material(0) == null, "P1 variant restores original atlas")

func _test_capsule_isolation(world: Node3D) -> void:
	var scene: PackedScene = load("res://scenes/player/wizard_player.tscn") as PackedScene
	var second: WizardPlayer = scene.instantiate() as WizardPlayer
	second.position = Vector3(3.0, 0.05, 5.0)
	world.add_child(second)
	await _tree.physics_frame
	var first: WizardPlayer = world.get_node("WizardPlayer") as WizardPlayer
	var shape_a: CapsuleShape3D = (first.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	var shape_b: CapsuleShape3D = (second.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	_assert_true(shape_a != shape_b, "Capsule shape duplicated per wizard instance")
	shape_a.height = 1.05
	_assert_true(absf(shape_b.height - 1.6) < 0.001, "Crouch capsule does not leak to 2nd wizard")
	shape_a.height = 1.6
	second.queue_free()
	await _tree.process_frame


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)
