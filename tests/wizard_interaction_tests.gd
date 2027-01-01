class_name WizardInteractionTests
extends RefCounted
## Interacoes do mago (tombo/detach/reattach, maos pesadas, isolamento de
## capsula), chamada por tests/run_tests.gd. Cada metodo publico roda num
## game_world fresco dado pelo runner (isolamento entre grupos); dentro
## de run_tumble_and_reattach a sequencia e o proprio teste.

var passed: int = 0
var failed: int = 0

var _tree: SceneTree = null


func run_tumble_and_reattach(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	_test_tumble_detach_and_assist(world)
	await _tree.process_frame
	_test_cosmetic_reattach(world)


func run_hands_heavy(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	_test_hands_heavy_grab_and_drop(world)
	await _test_heavy_before_broom(world)


func run_capsule_isolation(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	await _test_capsule_isolation(world)


func _test_tumble_detach_and_assist(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") \
		as WizardPlayer
	if wizard == null:
		return
	var recorded: Array[float] = []
	var on_tumble: Callable = func(duration: float, _dir: Vector3) -> void:
		recorded.append(duration)
	wizard.tumble_started.connect(on_tumble)
	wizard.trigger_tumble(Vector3(3.0, 2.0, 0.0), 5.0, true)
	_assert_true(wizard.is_tumbled(), "Wizard enters TUMBLED state")
	_assert_true(recorded.size() == 1 and recorded[0] <= 2.001
		and recorded[0] >= 1.199, "Tumble duration clamped to [1.2, 2.0]")
	_assert_true(wizard.is_cosmetic_detached(&"hat"),
		"Hat detached on guaranteed tumble")
	_assert_true(wizard.is_cosmetic_detached(&"beard"),
		"Beard detached on guaranteed tumble")
	var props: Array[DetachedProp] = _get_detached_props(world)
	_assert_eq_int(props.size(), 2, "Two DetachedProp nodes spawned in world")
	for prop: DetachedProp in props:
		_assert_true(prop.is_in_group(&"detached_cosmetic"),
			"DetachedProp in group detached_cosmetic")
		_assert_eq_int(prop.collision_layer, 16,
			"DetachedProp collision_layer == 16")
		_assert_eq_int(prop.collision_mask, 1,
			"DetachedProp collision_mask == 1")
		_assert_true(_find_mesh(prop) != null,
			"DetachedProp carries real cosmetic mesh")
		var shape_node: CollisionShape3D = prop.get_node_or_null(
			^"CollisionShape3D") as CollisionShape3D
		var sphere: SphereShape3D = null
		if shape_node != null:
			sphere = shape_node.shape as SphereShape3D
		var expected_radius: float = 0.38 if prop.slot == &"hat" else 0.26
		_assert_true(sphere != null
			and absf(sphere.radius - expected_radius) < 0.001,
			"DetachedProp radius per slot")
	var visual: WizardVisual = wizard.get_node(^"VisualRoot") as WizardVisual
	_assert_true(not visual.is_cosmetic_visible(&"hat"),
		"Hat mesh hidden on model after detach")
	_assert_true(not visual.is_cosmetic_visible(&"beard"),
		"Beard mesh hidden on model after detach")
	var before_assist: float = wizard.get_tumble_time_remaining()
	wizard.assist_recovery()
	var after_assist: float = wizard.get_tumble_time_remaining()
	_assert_true(after_assist < before_assist
		and absf(after_assist - before_assist * 0.5) < 0.05,
		"assist_recovery halves remaining tumble time")


func _test_cosmetic_reattach(world: Node3D) -> void:
	var wizard: WizardPlayer = world.get_node_or_null(^"WizardPlayer") \
		as WizardPlayer
	if wizard == null:
		return
	for prop: DetachedProp in _get_detached_props(world):
		wizard.reattach_cosmetic(prop.collect())
	_assert_true(not wizard.is_cosmetic_detached(&"hat"),
		"Hat reattached cleanly")
	_assert_true(not wizard.is_cosmetic_detached(&"beard"),
		"Beard reattached cleanly")
	var visual: WizardVisual = wizard.get_node(^"VisualRoot") as WizardVisual
	_assert_true(visual.is_cosmetic_visible(&"hat"),
		"Hat mesh visible again after reattach")
	_assert_true(visual.is_cosmetic_visible(&"beard"),
		"Beard mesh visible again after reattach")


func _test_hands_heavy_grab_and_drop(world: Node3D) -> void:
	var hands: PlayerHands = world.get_node_or_null(
		^"WizardPlayer/HandsController") as PlayerHands
	var heavy: RigidBody3D = world.get_node_or_null(^"TestHeavyCrate") \
		as RigidBody3D
	_assert_true(hands != null and heavy != null,
		"HandsController and TestHeavyCrate exist")
	if hands == null or heavy == null:
		return
	hands.grab_body(heavy)
	_assert_true(hands.is_holding(), "Hands reports holding after grab_body")
	_assert_eq_int(int(hands.get_hold_weight()),
		int(PlayerHands.HoldWeight.HEAVY),
		"Heavy crate sets HoldWeight.HEAVY")
	_assert_true(heavy.freeze, "Held RigidBody3D is frozen kinematically")
	_assert_eq_int(heavy.collision_mask & 2, 0,
		"Held RigidBody3D ignores player layer while carried")
	hands.force_drop()
	_assert_true(not hands.is_holding(),
		"Hands reports not holding after force_drop")
	_assert_true(not heavy.freeze, "Released RigidBody3D is unfrozen")
	_assert_eq_int(heavy.collision_mask & 2, 2,
		"Released RigidBody3D restores player layer collision")


## Intent (bug seen in M4.1c): a heavy item taken before the broom stays out of the body, for a
## player who looks ahead and for one who looks down at it.
func _test_heavy_before_broom(world: Node3D) -> void:
	const BODY_RADIUS: float = 0.35
	const CRATE_HALF: float = 0.525
	var wizard: WizardPlayer = world.get_node(^"WizardPlayer") as WizardPlayer
	var hands: PlayerHands = wizard.get_node(^"HandsController") as PlayerHands
	var camera: ThirdPersonCamera = wizard.get_node(^"CameraRig") as ThirdPersonCamera
	var heavy: RigidBody3D = world.get_node(^"TestHeavyCrate") as RigidBody3D
	var broom: Broom = world.get_node(^"Broom") as Broom
	for tick: int in 300:
		if broom.is_anchored():
			break
		await _tree.physics_frame
	(wizard.get_node(^"VisualRoot") as Node3D).rotation.y = -PI / 2.0
	for spot: Vector2 in [Vector2(2.1, camera.get_pitch()), Vector2(1.5, -0.6)]:  # metres away, pitch
		wizard.global_position = Vector3(-spot.x, 0.05, broom.global_position.z)
		camera.apply_look_delta(0.0, spot.y - camera.get_pitch())
		heavy.global_position = wizard.global_position + Vector3(0.1, CRATE_HALF + 0.05, 1.2)
		await _wait_ticks(10)
		Input.action_press(&"grab_interact")
		await _wait_ticks(3)
		Input.action_release(&"grab_interact")
		await _wait_ticks(50)
		var away: Vector3 = (heavy.global_position - wizard.global_position) * Vector3(1.0, 0.0, 1.0)
		_assert_true(hands.get_held_body() == heavy and away.length() >= BODY_RADIUS + CRATE_HALF,
			"Heavy crate stays out of the body %.1f m from the broom (%.2f m from its middle)"
			% [spot.x, away.length()])
		hands.force_drop()
		heavy.global_position = Vector3(8.0, 0.6, -6.0)
		await _wait_ticks(3)


func _wait_ticks(count: int) -> void:
	for tick: int in count:
		await _tree.physics_frame


func _test_capsule_isolation(world: Node3D) -> void:
	var scene: PackedScene = load(
		"res://scenes/player/wizard_player.tscn") as PackedScene
	var second: WizardPlayer = scene.instantiate() as WizardPlayer
	second.position = Vector3(3.0, 0.05, 5.0)
	world.add_child(second)
	await _tree.physics_frame
	var first: WizardPlayer = world.get_node(^"WizardPlayer") as WizardPlayer
	var shape_a: CapsuleShape3D = (first.get_node(^"CollisionShape3D")
		as CollisionShape3D).shape as CapsuleShape3D
	var shape_b: CapsuleShape3D = (second.get_node(^"CollisionShape3D")
		as CollisionShape3D).shape as CapsuleShape3D
	_assert_true(shape_a != shape_b,
		"Capsule shape duplicated per wizard instance")
	shape_a.height = 1.05
	_assert_true(absf(shape_b.height - 1.6) < 0.001,
		"Crouch capsule does not leak to 2nd wizard")
	shape_a.height = 1.6
	second.queue_free()
	await _tree.process_frame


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
		passed += 1
		print("PASS: %s" % label)
	else:
		failed += 1
		push_error("FAIL: %s" % label)


func _assert_eq_int(actual: int, expected: int, label: String) -> void:
	if actual == expected:
		passed += 1
		print("PASS: %s (%d)" % [label, actual])
	else:
		failed += 1
		push_error("FAIL: %s (expected %d, got %d)"
			% [label, expected, actual])
