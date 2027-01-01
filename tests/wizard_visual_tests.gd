class_name WizardVisualTests
extends RefCounted
## Suite do visual/animacao do mago (M0.5), chamada por tests/run_tests.gd
## num mundo fresco so dela (isolamento: nao herda estado dos contratos).
##
## GLB AUSENTE E FALHA, nao caminho feliz: char_wizard.glb e um arquivo
## comum no Git (sem LFS), entao tem que existir, ter o tamanho do modelo
## real e carregar no WizardVisual. Sem isso, ~15 asserts de
## esqueleto/animacao seriam pulados com CI verde. O fallback greybox
## continua existindo no jogo p/ dev local, mas nao mascara mais a suite.

const MIN_GLB_BYTES: int = 100000  # modelo real ~1,6 MB

var passed: int = 0
var failed: int = 0

var _tree: SceneTree = null


func run(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	var visual: WizardVisual = null
	if wizard != null:
		visual = wizard.get_node_or_null(^"VisualRoot") as WizardVisual
	_assert_true(visual != null, "VisualRoot has WizardVisual script")
	if visual == null or wizard == null:
		return
	if not _assert_glb_loaded(visual):
		return  # falhas ja contadas; nao inventar asserts sem modelo
	await _test_skeleton_and_library(visual)
	_test_animation_selection(visual)
	await _test_idle_alive(visual)
	_test_boots_and_variant(wizard, visual)


func _assert_glb_loaded(visual: WizardVisual) -> bool:
	var glb: FileAccess = FileAccess.open(WizardVisual.MODEL_PATH,
		FileAccess.READ)
	_assert_true(glb != null,
		"GLB present at %s (absence is FAIL, not greybox pass)"
		% WizardVisual.MODEL_PATH)
	if glb == null:
		return false
	var size: int = int(glb.get_length())
	glb.close()
	_assert_true(size > MIN_GLB_BYTES,
		"GLB has the size of the real model (%d bytes)" % size)
	_assert_true(visual.has_model(),
		"WizardVisual loaded the GLB (no greybox fallback in tests)")
	return visual.has_model()


func _test_skeleton_and_library(visual: WizardVisual) -> void:
	var skeleton: Skeleton3D = visual.get_skeleton()
	_assert_true(skeleton != null and skeleton.get_bone_count() == 20,
		"Skeleton has 20 bones/sockets")
	if skeleton == null:
		return
	var bones_ok: bool = true
	for bone: String in ["HatBone", "BeardBone", "HeadBone", "hips",
			"hand_r", "hand_l"]:
		bones_ok = bones_ok and skeleton.find_bone(bone) >= 0
	_assert_true(bones_ok, "Socket bones Hat/Beard/Head + hips/hands exist")
	var animator: WizardAnimator = visual.get_animator()
	var expected: Array[StringName] = [&"idle", &"walk", &"run",
		&"crouch_idle", &"crouch_walk", &"jump", &"fall",
		&"carry_light_idle", &"carry_light_walk", &"carry_heavy_idle",
		&"carry_heavy_walk", &"tumble", &"pickup", &"land", &"land_hard",
		&"sit_idle", &"RESET", &"crouch_carry_light_idle", &"crouch_carry_light_walk",
		&"crouch_carry_heavy_idle", &"crouch_carry_heavy_walk", &"jump_carry_light",
		&"jump_carry_heavy", &"fall_carry_light", &"fall_carry_heavy",
		&"land_carry_light", &"land_hard_carry_light", &"land_carry_heavy",
		&"land_hard_carry_heavy"]
	var all_present: bool = animator.is_ready_anim()
	for anim_name: StringName in expected:
		all_present = all_present and animator.has_wizard_animation(anim_name)
	_assert_true(all_present,
		"AnimationLibrary has 28 procedural animations + RESET (carry compoe)")
	var life_rig: WizardLifeRig = visual.get_life_rig()
	_assert_true(life_rig != null and life_rig.modifier_count() == 3,
		"Life layer: 3 additive modifiers (breath/secondary/arms)")


func _test_animation_selection(visual: WizardVisual) -> void:
	var skeleton: Skeleton3D = visual.get_skeleton()
	var animator: WizardAnimator = visual.get_animator()
	# [velocidade, no_chao, vel_vertical, agachado, peso, anim esperada]
	var cases: Array[Array] = [
		[0.0, true, 0.0, false, 0, &"idle"],
		[5.2, true, 0.0, false, 0, &"walk"],
		[8.2, true, 0.0, false, 0, &"run"],
		[0.0, true, 0.0, true, 0, &"crouch_idle"],
		[2.8, true, 0.0, true, 0, &"crouch_walk"],
		[0.0, true, 0.0, false, 1, &"carry_light_idle"],
		[4.0, true, 0.0, false, 2, &"carry_heavy_walk"],
		[3.0, false, 4.0, false, 0, &"jump"],
		[3.0, false, -4.0, false, 0, &"fall"],
		[2.0, true, 0.0, true, 2, &"crouch_carry_heavy_walk"],
		[3.0, false, 4.0, false, 2, &"jump_carry_heavy"],
		[3.0, false, -4.0, false, 1, &"fall_carry_light"],
	]
	for c: Array in cases:
		animator.update_locomotion(0.016, float(c[0]), bool(c[1]),
			float(c[2]), bool(c[3]), int(c[4]), false)
		_assert_true(animator.current_animation_name() == (c[5] as StringName),
			"Animator picks " + str(c[5]))
	animator.update_locomotion(0.016, 0.0, true, 0.0, false, 0, false, true)
	_assert_true(animator.current_animation_name() == &"sit_idle",
		"Animator picks sit_idle when seated")
	animator.play(&"run", 0.0)
	animator.advance(0.13)
	var foot_r: Vector3 = skeleton.get_bone_global_pose(
		skeleton.find_bone("foot_r")).origin
	_assert_true(absf(foot_r.z) > 0.1,
		"Run animation swings foot_r off rest pose")
	animator.reset_pose()
	var foot_rest: Vector3 = skeleton.get_bone_global_pose(
		skeleton.find_bone("foot_r")).origin
	_assert_true(absf(foot_rest.z) < 0.05,
		"RESET returns bones to rest pose")


func _test_idle_alive(visual: WizardVisual) -> void:
	var skeleton: Skeleton3D = visual.get_skeleton()
	visual.get_animator().update_locomotion(0.016, 0.0, true, 0.0,
		false, 0, false)
	# BoneAttachment enxerga a pose FINAL (com SkeletonModifier3D);
	# get_bone_global_pose exclui a camada de vida e mediria so keyframe.
	var hat_attach: BoneAttachment3D = BoneAttachment3D.new()
	hat_attach.bone_name = "HatBone"
	skeleton.add_child(hat_attach)
	var chest_attach: BoneAttachment3D = BoneAttachment3D.new()
	chest_attach.bone_name = "chest"
	skeleton.add_child(chest_attach)
	var hat_min: Vector3 = Vector3.INF
	var hat_max: Vector3 = -Vector3.INF
	var chest_min_y: float = INF
	var chest_max_y: float = -INF
	for i: int in 240:
		await _tree.physics_frame
		var hat_pos: Vector3 = hat_attach.global_position
		hat_min = hat_min.min(hat_pos)
		hat_max = hat_max.max(hat_pos)
		var chest_y: float = chest_attach.global_position.y
		chest_min_y = minf(chest_min_y, chest_y)
		chest_max_y = maxf(chest_max_y, chest_y)
	hat_attach.queue_free()
	chest_attach.queue_free()
	var hat_sway: float = (hat_max - hat_min).length()
	_assert_true(hat_sway > 0.004,
		"Idle alive: hat/star keeps moving (sway=%.4f m)" % hat_sway)
	_assert_true(chest_max_y - chest_min_y > 0.002,
		"Idle alive: breathing moves chest (dy=%.4f m)"
		% (chest_max_y - chest_min_y))


func _test_boots_and_variant(wizard: WizardPlayer,
		visual: WizardVisual) -> void:
	var skeleton: Skeleton3D = visual.get_skeleton()
	var boots: MeshInstance3D = skeleton.get_node_or_null(^"boots") \
		as MeshInstance3D
	_assert_true(boots != null, "Boots mesh exists on skeleton")
	if boots != null:
		var boots_aabb: AABB = boots.global_transform * boots.get_aabb()
		_assert_true(boots_aabb.position.y > -0.06
			and boots_aabb.position.y < 0.09,
			"Boots on ground min_y=%.3f" % boots_aabb.position.y)
	var robe: MeshInstance3D = skeleton.get_node_or_null(^"robe") \
		as MeshInstance3D
	_assert_true(robe != null, "Robe mesh exists on skeleton")
	if robe == null:
		return
	wizard.set_color_variant(1)
	_assert_true(robe.get_surface_override_material(0) != null,
		"P2 variant applies remapped atlas")
	wizard.set_color_variant(0)
	_assert_true(robe.get_surface_override_material(0) == null,
		"P1 variant restores original atlas")
	# Onda 3: P3/P4 equalizados (sem amarelo lavado v1.88 / verde neon).
	_assert_true(WizardPalette.VALUE_SCALES[2] <= 1.6
		and WizardPalette.SATURATION_SCALES[2] >= 1.2,
		"P3 amarelo escurecido + saturado (ambar, nao pastel)")
	_assert_true(WizardPalette.VALUE_SCALES[3] <= 1.2
		and WizardPalette.SATURATION_SCALES[3] <= 1.0,
		"P4 verde fundo (valor/saturacao contidos)")
	var emblem: Node3D = WizardPalette.build_back_emblem()
	# Todas as variantes sob o teto (P1 circulo e a pior); margem real
	# reportada p/ o assert nao viver a 20 tris do limite.
	for variant: int in WizardPalette.VARIANT_COUNT:
		WizardPalette.set_emblem_variant(emblem, variant)
		var emblem_tris: int = _visible_tris(emblem)
		_assert_true(emblem_tris > 0 and emblem_tris <= 340,
			"Back emblem P%d visible tris <= 340 (%d; torus saiu)"
			% [variant + 1, emblem_tris])
	_assert_true(_tones(emblem.get_node(^"Emblem2") as MeshInstance3D) == 2,
		"P3 diamond has dark outline over cream disc")
	emblem.free()


## How many colors of the atlas a model wears: each sits on a whole 1/32 of it.
func _tones(piece: MeshInstance3D) -> int:
	var tones: Dictionary[Vector2i, bool] = {}
	for point: Vector2 in piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
		tones[Vector2i((point * 32.0).round())] = true
	return tones.size()


func _visible_tris(node: Node) -> int:
	var total: int = 0
	if node is MeshInstance3D and (node as MeshInstance3D).visible:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for s: int in mi.mesh.get_surface_count():
				var arrays: Array = mi.mesh.surface_get_arrays(s)
				var index: Variant = arrays[Mesh.ARRAY_INDEX]
				if index is PackedInt32Array:
					total += (index as PackedInt32Array).size() / 3
	for child: Node in node.get_children():
		if (child as Node3D).visible if child is Node3D else true:
			total += _visible_tris(child)
	return total


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)
