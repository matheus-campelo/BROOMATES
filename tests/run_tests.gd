extends SceneTree
## Suite headless M0.2 + mago/animacoes M0.5 (`tests/run_tests.gd`).
## Executada automaticamente pelo CI (.github/workflows/ci.yml) no Godot 4.7.2-stable.
const GAME_WORLD_SCENE: PackedScene = preload("res://scenes/main/game_world.tscn")
var _failures: int = 0; var _passed: int = 0

func _initialize() -> void:
	call_deferred(&"_run_all")

func _run_all() -> void:
	var world: Node3D = GAME_WORLD_SCENE.instantiate() as Node3D
	_assert_true(world != null, "game_world.tscn instantiates as Node3D")
	if world == null:
		quit(1)
		return
	root.add_child(world)
	await process_frame
	await physics_frame
	_test_scene_contracts(world)
	_test_camera_clamp(world)
	await _test_wizard_visual_and_animations(world)
	_test_tumble_detach_and_assist(world)
	await process_frame
	_test_cosmetic_reattach(world)
	_test_hands_heavy_grab_and_drop(world)
	await _test_capsule_isolation(world)
	world.queue_free()
	await process_frame
	print("SUMMARY: %d passed, %d failed" % [_passed, _failures])
	quit(0 if _failures == 0 else 1)

func _test_scene_contracts(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null("WizardPlayer") as WizardPlayer
	_assert_true(wizard != null, "WizardPlayer node exists in game_world")
	if wizard == null:
		return
	_assert_true(wizard.is_in_group(&"players"), "WizardPlayer is in group players")
	_assert_eq_int(wizard.collision_layer, 2, "WizardPlayer collision_layer == 2")
	_assert_eq_int(wizard.collision_mask, 239, "WizardPlayer collision_mask == 239")
	var cam_node: Camera3D = wizard.get_node_or_null("CameraRig/SpringArm3D/Camera3D") as Camera3D
	_assert_true(cam_node != null and cam_node.current, "3rd-person Camera3D exists and is current")
	var head_anchor: Marker3D = wizard.get_node_or_null("HeadAnchor") as Marker3D
	_assert_true(head_anchor != null, "HeadAnchor exists for future Mannequin LOS")
	var preview_cam: Camera3D = world.get_node_or_null("PreviewCamera") as Camera3D
	_assert_true(preview_cam != null and not preview_cam.current, "PreviewCamera is not current")
	var light_box: RigidBody3D = world.get_node_or_null("TestLightBox") as RigidBody3D
	_assert_true(light_box != null and light_box.is_in_group(&"grabbable"), "TestLightBox in group grabbable")
	if light_box != null:
		_assert_eq_int(light_box.collision_layer, 8, "TestLightBox collision_layer == 8")
		_assert_eq_int(light_box.collision_mask, 111, "TestLightBox collision_mask == 111")
		_assert_true(not bool(light_box.get_meta(&"heavy", false)), "TestLightBox is not heavy")
	var heavy_crate: RigidBody3D = world.get_node_or_null("TestHeavyCrate") as RigidBody3D
	_assert_true(heavy_crate != null and heavy_crate.is_in_group(&"grabbable"), "TestHeavyCrate in group grabbable")
	if heavy_crate != null:
		_assert_eq_int(heavy_crate.collision_layer, 8, "TestHeavyCrate collision_layer == 8")
		_assert_eq_int(heavy_crate.collision_mask, 111, "TestHeavyCrate collision_mask == 111")
		_assert_true(bool(heavy_crate.get_meta(&"heavy", false)), "TestHeavyCrate has heavy=true")
	var pad: TumbleTestPad = world.get_node_or_null("TumbleTestPad") as TumbleTestPad
	_assert_true(pad != null, "TumbleTestPad exists with TumbleTestPad script")
	if pad != null:
		_assert_eq_int(pad.collision_layer, 64, "TumbleTestPad collision_layer == 64")
		_assert_eq_int(pad.collision_mask, 2, "TumbleTestPad collision_mask == 2")

func _test_camera_clamp(world: Node3D) -> void:
	var cam_rig: ThirdPersonCamera = world.get_node_or_null("WizardPlayer/CameraRig") as ThirdPersonCamera
	_assert_true(cam_rig != null, "CameraRig exists with ThirdPersonCamera script")
	if cam_rig == null:
		return
	cam_rig.apply_look_delta(0.5, 10.0)
	_assert_true(cam_rig.get_pitch() <= deg_to_rad(55.0) + 0.001, "Camera pitch clamped at max 55 deg")
	cam_rig.apply_look_delta(-0.2, -20.0)
	_assert_true(cam_rig.get_pitch() >= deg_to_rad(-65.0) - 0.001, "Camera pitch clamped at min -65 deg")
	var flat: Vector3 = cam_rig.get_forward_flat()
	_assert_true(absf(flat.y) < 0.001 and absf(flat.length() - 1.0) < 0.01, "Camera forward_flat is normalized XZ")

func _test_tumble_detach_and_assist(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null("WizardPlayer") as WizardPlayer
	if wizard == null:
		return
	var recorded: Array[float] = []
	var on_tumble: Callable = func(duration: float, _dir: Vector3) -> void:
		recorded.append(duration)
	wizard.tumble_started.connect(on_tumble)
	wizard.trigger_tumble(Vector3(3.0, 2.0, 0.0), 5.0, true)
	_assert_true(wizard.is_tumbled(), "Wizard enters TUMBLED state")
	_assert_true(recorded.size() == 1 and recorded[0] <= 2.001 and recorded[0] >= 1.199, "Tumble duration clamped to [1.2, 2.0]")
	_assert_true(wizard.is_cosmetic_detached(&"hat"), "Hat detached on guaranteed tumble")
	_assert_true(wizard.is_cosmetic_detached(&"beard"), "Beard detached on guaranteed tumble")
	var props: Array[DetachedProp] = _get_detached_props(world)
	_assert_eq_int(props.size(), 2, "Two DetachedProp nodes spawned in world")
	for prop: DetachedProp in props:
		_assert_true(prop.is_in_group(&"detached_cosmetic"), "DetachedProp in group detached_cosmetic")
		_assert_eq_int(prop.collision_layer, 16, "DetachedProp collision_layer == 16")
		_assert_eq_int(prop.collision_mask, 1, "DetachedProp collision_mask == 1")
		_assert_true(_find_mesh(prop) != null, "DetachedProp carries real cosmetic mesh")
		var sphere: SphereShape3D = (prop.get_node("CollisionShape3D") as CollisionShape3D).shape as SphereShape3D
		var expected_radius: float = 0.38 if prop.slot == &"hat" else 0.26
		_assert_true(absf(sphere.radius - expected_radius) < 0.001, "DetachedProp radius per slot")
	var visual: WizardVisual = wizard.get_node("VisualRoot") as WizardVisual
	_assert_true(not visual.is_cosmetic_visible(&"hat"), "Hat mesh hidden on model after detach")
	_assert_true(not visual.is_cosmetic_visible(&"beard"), "Beard mesh hidden on model after detach")
	var before_assist: float = wizard.get_tumble_time_remaining()
	wizard.assist_recovery()
	var after_assist: float = wizard.get_tumble_time_remaining()
	_assert_true(after_assist < before_assist and absf(after_assist - before_assist * 0.5) < 0.05, "assist_recovery halves remaining tumble time")

func _test_cosmetic_reattach(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null("WizardPlayer") as WizardPlayer
	if wizard == null:
		return
	var props: Array[DetachedProp] = _get_detached_props(world)
	for prop: DetachedProp in props:
		var slot: StringName = prop.collect()
		wizard.reattach_cosmetic(slot)
	_assert_true(not wizard.is_cosmetic_detached(&"hat"), "Hat reattached cleanly")
	_assert_true(not wizard.is_cosmetic_detached(&"beard"), "Beard reattached cleanly")
	var visual: WizardVisual = wizard.get_node("VisualRoot") as WizardVisual
	_assert_true(visual.is_cosmetic_visible(&"hat"), "Hat mesh visible again after reattach")
	_assert_true(visual.is_cosmetic_visible(&"beard"), "Beard mesh visible again after reattach")

func _test_hands_heavy_grab_and_drop(world: Node3D) -> void:
	var hands: PlayerHands = world.get_node_or_null("WizardPlayer/HandsController") as PlayerHands
	var heavy: RigidBody3D = world.get_node_or_null("TestHeavyCrate") as RigidBody3D
	_assert_true(hands != null and heavy != null, "HandsController and TestHeavyCrate exist")
	if hands == null or heavy == null:
		return
	hands.grab_body(heavy)
	_assert_true(hands.is_holding(), "Hands reports holding after grab_body")
	_assert_eq_int(int(hands.get_hold_weight()), int(PlayerHands.HoldWeight.HEAVY), "Heavy crate sets HoldWeight.HEAVY")
	_assert_true(heavy.freeze, "Held RigidBody3D is frozen kinematically")
	_assert_eq_int(heavy.collision_mask & 2, 0, "Held RigidBody3D ignores player layer while carried")
	hands.force_drop()
	_assert_true(not hands.is_holding(), "Hands reports not holding after force_drop")
	_assert_true(not heavy.freeze, "Released RigidBody3D is unfrozen")
	_assert_eq_int(heavy.collision_mask & 2, 2, "Released RigidBody3D restores player layer collision")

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
		await physics_frame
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
	await physics_frame
	var first: WizardPlayer = world.get_node("WizardPlayer") as WizardPlayer
	var shape_a: CapsuleShape3D = (first.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	var shape_b: CapsuleShape3D = (second.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	_assert_true(shape_a != shape_b, "Capsule shape duplicated per wizard instance")
	shape_a.height = 1.05
	_assert_true(absf(shape_b.height - 1.6) < 0.001, "Crouch capsule does not leak to 2nd wizard")
	shape_a.height = 1.6
	second.queue_free()
	await process_frame

func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _find_mesh(child)
		if found != null:
			return found
	return null

func _get_detached_props(world: Node3D) -> Array[DetachedProp]:
	var result: Array[DetachedProp] = []
	for child: Node in world.get_children():
		if child is DetachedProp:
			result.append(child as DetachedProp)
	return result

func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failures += 1
		push_error("FAIL: %s" % label)

func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("PASS: %s (%d)" % [label, actual])
	else:
		_failures += 1
		push_error("FAIL: %s (expected %d, got %d)" % [label, expected, actual])
