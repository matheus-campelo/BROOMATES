extends SceneTree # seconds: 101 # green: ^SUMMARY: [1-9][0-9]* passed, 0 failed
## Suite headless integrada M0: contratos + visual (M0.5) + arena (M0.4)
## + vassoura (M0.3). Executada pelo CI (.github/workflows/ci.yml) no
## Godot 4.7.2-stable; o loop E2E e os checks de animacao rodam como
## steps proprios do CI (tests/m0_loop_simulation.gd, anim_*_check.gd).
##
## ISOLAMENTO: cada grupo roda num game_world fresco, descartado no fim
## do grupo. Nenhum grupo herda mutacao do anterior (camera girada, props
## soltos, caixa teleportada, contador de aneis): ordem nao e contrato e
## falha num grupo nao contamina o diagnostico dos outros. Dentro do
## grupo tombo->reattach a sequencia e o proprio teste, num mundo so.
## GLB ausente e FAIL ruidoso (ver wizard_visual_tests.gd), nunca verde.

const GAME_WORLD_SCENE: PackedScene = preload(
	"res://scenes/main/game_world.tscn")

var _passed: int = 0
var _failures: int = 0


func _initialize() -> void:
	call_deferred(&"_run_all")


func _run_all() -> void:
	await _run_group("contracts+camera", _group_contracts_and_camera)
	await _run_group("camera-boom", _group_camera_boom)
	await _run_group("wizard-visual", _group_wizard_visual)
	await _run_group("wizard-looks", _group_wizard_looks)
	await _run_group("tumble+reattach", _group_tumble_and_reattach)
	await _run_group("hands-heavy", _group_hands_heavy)
	await _run_group("held-crate-take-off", func(world: Node3D) -> void:
		await HeldCrateTests.new().run_take_off(self, world, _assert_equal))
	await _run_group("held-crate-counter", func(world: Node3D) -> void:
		await HeldCrateTests.new().run_counter(self, world, _assert_equal))
	await _run_group("capsule-isolation", _group_capsule_isolation)
	await _run_group("greybox-arena", _group_greybox_arena)
	await _run_group("body-jump", func(world: Node3D) -> void:
		await BodyJumpTests.run(self, world, _assert_equal))
	await _run_group("palette", _group_palette)
	await _run_group("broom-look", func(world: Node3D) -> void:
		await BroomLookTests.run(self, world, _assert_equal))
	await _run_group("seat-identity", func(world: Node3D) -> void:
		await SeatIdentityTests.new().run(self, world, _assert_equal))
	await _run_broom_suite()
	print("== group: night-rules")
	NightRulesTests.new().run(self, _assert_equal)
	NightPoolTests.new().run(_assert_equal)
	LootWearTests.new().run(self, _assert_equal)
	await IslandModuleTests.new().run(self, _assert_equal)
	NextRoomTests.run(self, _assert_equal)
	DrawRangeTests.run(_assert_equal)
	await IslandBuilderTests.new().run(self, _assert_equal)
	MeshMergeTests.new().run(self, _assert_equal)
	await SignBoardTests.run(self, _assert_equal)
	await SectorSignTests.run(self, _assert_equal)
	await AltarNameTests.run(self, _assert_equal)
	HubArtTests.run(_assert_equal)
	MeshBendTests.new().run(self, _assert_equal)
	MannequinPoseTests.run(self, _assert_equal)
	RouteChoiceTests.run(self, _assert_equal)
	CrossingLayoutTests.run(_assert_equal)
	CrossingLookTests.run(self, _assert_equal)
	CosmeticsTests.run(self, _assert_equal)
	SaveFileTests.run(_assert_equal)
	print("SUMMARY: %d passed, %d failed" % [_passed, _failures])
	await SoundRelease.new().run(self)
	quit(0 if _failures == 0 else 1)


## Mundo fresco por grupo: instancia, roda, descarta e espera a limpeza
## (queue_free + frames) antes do proximo grupo tocar fisica/grupos.
func _run_group(group_name: String, group: Callable) -> void:
	print("== group: %s" % group_name)
	var world: Node3D = GAME_WORLD_SCENE.instantiate() as Node3D
	_assert_true(world != null,
		"game_world.tscn instantiates as Node3D (%s)" % group_name)
	if world == null:
		return
	root.add_child(world)
	await process_frame
	await physics_frame
	await group.call(world)
	world.queue_free()
	await process_frame
	await physics_frame


func _group_contracts_and_camera(world: Node3D) -> void:
	_test_scene_contracts(world)
	_test_camera_clamp(world)


func _group_camera_boom(world: Node3D) -> void:
	var boom_tests: CameraBoomTests = CameraBoomTests.new()
	await boom_tests.run(self, world)
	_absorb(boom_tests.passed, boom_tests.failed)


func _group_wizard_visual(world: Node3D) -> void:
	var visual_tests: WizardVisualTests = WizardVisualTests.new()
	await visual_tests.run(self, world)
	_absorb(visual_tests.passed, visual_tests.failed)


func _group_wizard_looks(world: Node3D) -> void:
	var looks_tests: WizardLooksTests = WizardLooksTests.new()
	await looks_tests.run(self, world)
	_absorb(looks_tests.passed, looks_tests.failed)


func _group_tumble_and_reattach(world: Node3D) -> void:
	var interaction: WizardInteractionTests = WizardInteractionTests.new()
	await interaction.run_tumble_and_reattach(self, world)
	_absorb(interaction.passed, interaction.failed)


func _group_hands_heavy(world: Node3D) -> void:
	var interaction: WizardInteractionTests = WizardInteractionTests.new()
	await interaction.run_hands_heavy(self, world)
	_absorb(interaction.passed, interaction.failed)


func _group_capsule_isolation(world: Node3D) -> void:
	var interaction: WizardInteractionTests = WizardInteractionTests.new()
	await interaction.run_capsule_isolation(self, world)
	_absorb(interaction.passed, interaction.failed)


func _group_greybox_arena(world: Node3D) -> void:
	var arena_tests: GreyboxArenaTests = GreyboxArenaTests.new()
	await arena_tests.run(self, world)
	_absorb(arena_tests.passed, arena_tests.failed)


func _group_palette(world: Node3D) -> void:
	var palette_tests: PaletteTests = PaletteTests.new()
	palette_tests.run(world)
	_absorb(palette_tests.passed, palette_tests.failed)


func _absorb(passed: int, failed: int) -> void:
	_passed += passed
	_failures += failed


func _run_broom_suite() -> void:
	print("== group: broom-suite")
	var broom_suite: BroomTestSuite = BroomTestSuite.new()
	root.add_child(broom_suite)
	var broom_result: Array[int] = await broom_suite.run()
	_passed += broom_result[0]
	_failures += broom_result[1]
	broom_suite.queue_free()
	await process_frame


func _test_scene_contracts(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") \
		as WizardPlayer
	_assert_true(wizard != null, "WizardPlayer node exists in game_world")
	if wizard == null:
		return
	_assert_true(wizard.is_in_group(&"players"),
		"WizardPlayer is in group players")
	_assert_equal(wizard.collision_layer, 2,
		"WizardPlayer collision_layer == 2")
	_assert_equal(wizard.collision_mask, 239,
		"WizardPlayer collision_mask == 239")
	var cam_node: Camera3D = wizard.get_node_or_null(
		^"CameraRig/SpringArm3D/Camera3D") as Camera3D
	_assert_true(cam_node != null and cam_node.current,
		"3rd-person Camera3D exists and is current")
	var head_anchor: Marker3D = wizard.get_node_or_null(^"HeadAnchor") \
		as Marker3D
	_assert_true(head_anchor != null,
		"HeadAnchor exists for future Mannequin LOS")
	var preview_cam: Camera3D = world.get_node_or_null(^"PreviewCamera") \
		as Camera3D
	_assert_true(preview_cam != null and not preview_cam.current,
		"PreviewCamera is not current")
	_test_grabbable_contract(world, ^"TestLightBox", false)
	_test_grabbable_contract(world, ^"TestHeavyCrate", true)
	# Nota 10 Onda 1 (arena): pad de tombo saiu da producao; vive em tests/.
	_assert_true(world.get_node_or_null(^"TumbleTestPad") == null,
		"TumbleTestPad absent from production scene")
	var pad: TumbleTestPad = TumbleTestPad.new()
	_assert_equal(pad.collision_layer, 64,
		"TumbleTestPad fixture collision_layer == 64")
	_assert_equal(pad.collision_mask, 2,
		"TumbleTestPad fixture collision_mask == 2")
	pad.free()
	GraphicsPresetTests.new().run(world, _assert_equal)
	var ui_tests: SceneUiContractTests = SceneUiContractTests.new()
	ui_tests.run(world)
	_absorb(ui_tests.passed, ui_tests.failed)


func _test_grabbable_contract(world: Node3D, node_name: NodePath,
		heavy: bool) -> void:
	var body: RigidBody3D = world.get_node_or_null(node_name) as RigidBody3D
	_assert_true(body != null and body.is_in_group(&"grabbable"),
		"%s in group grabbable" % node_name)
	if body == null:
		return
	_assert_equal(body.collision_layer, 8,
		"%s collision_layer == 8" % node_name)
	_assert_equal(body.collision_mask, 111,
		"%s collision_mask == 111" % node_name)
	_assert_true(bool(body.get_meta(&"heavy", false)) == heavy,
		"%s heavy meta == %s" % [node_name, heavy])


func _test_camera_clamp(world: Node3D) -> void:
	var cam_rig: ThirdPersonCamera = world.get_node_or_null(
		^"WizardPlayer/CameraRig") as ThirdPersonCamera
	_assert_true(cam_rig != null,
		"CameraRig exists with ThirdPersonCamera script")
	if cam_rig == null:
		return
	cam_rig.apply_look_delta(0.5, 10.0)
	_assert_true(cam_rig.get_pitch() <= deg_to_rad(55.0) + 0.001,
		"Camera pitch clamped at max 55 deg")
	cam_rig.apply_look_delta(-0.2, -20.0)
	_assert_true(cam_rig.get_pitch() >= deg_to_rad(-65.0) - 0.001,
		"Camera pitch clamped at min -65 deg")
	var flat: Vector3 = cam_rig.get_forward_flat()
	_assert_true(absf(flat.y) < 0.001
		and absf(flat.length() - 1.0) < 0.01,
		"Camera forward_flat is normalized XZ")


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failures += 1
		push_error("FAIL: %s" % label)


func _assert_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("PASS: %s (%s)" % [label, actual])
	else:
		_failures += 1
		push_error("FAIL: %s (expected %s, got %s)"
			% [label, expected, actual])
