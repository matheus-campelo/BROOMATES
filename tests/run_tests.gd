extends SceneTree
## Suite headless M0.2 + M0.3 (BroomTestSuite) + M0.4 (GreyboxArenaTests)
## + M0.5 mago/animacoes (WizardVisualTests).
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
	var visual_tests: WizardVisualTests = WizardVisualTests.new()
	await visual_tests.run(self, world)
	_passed += visual_tests.passed; _failures += visual_tests.failed
	_test_tumble_detach_and_assist(world)
	await process_frame
	_test_cosmetic_reattach(world)
	_test_hands_heavy_grab_and_drop(world)
	await _test_greybox_arena(world)
	world.queue_free()
	await process_frame
	var broom_suite: BroomTestSuite = BroomTestSuite.new()
	root.add_child(broom_suite)
	var broom_result: Array[int] = await broom_suite.run()
	_passed += broom_result[0]; _failures += broom_result[1]
	broom_suite.queue_free()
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

func _test_greybox_arena(world: Node3D) -> void:
	var arena_tests: GreyboxArenaTests = GreyboxArenaTests.new()
	await arena_tests.run(self, world)
	_passed += arena_tests.passed; _failures += arena_tests.failed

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
