class_name WizardLooksTests
extends RefCounted
## Intent: docs/progress/m4.md M4.1c. Three expressions are seen in the game (a blink at
## rest, an O mouth in a tumble and in a fall, a grimace under a heavy item), the hats tell
## the players apart without the colour, and a hat and a beard come off and return to the
## very same place. Called by tests/run_tests.gd in a game_world of its own.

const SHAPES: Array[StringName] = [&"blink", &"mouth_o", &"effort_grimace"]
const STEP_SEC: float = 1.0 / 60.0
## Long enough for two blinks at the slowest pace of wizard_life.tres.
const WATCHED_SEC: float = 12.0
const BAND_M: float = 0.04
## The outlines of two hats differ by at least this area, which is the star on its cord
## three times over.
const APART_M2: float = 0.05

var passed: int = 0
var failed: int = 0
var _tree: SceneTree = null
var _wizard: WizardPlayer = null
var _visual: WizardVisual = null


func run(tree: SceneTree, world: Node3D) -> void:
	_tree = tree
	_wizard = world.get_node(^"WizardPlayer") as WizardPlayer
	_visual = _wizard.get_node(^"VisualRoot") as WizardVisual
	_test_blink()
	await _test_heavy(world)
	for beard: String in ["", "short_braid", "curled_moustache"]:
		await _test_fall(beard)
	await _test_tumble()
	_test_hats_apart()
	await _test_no_drift(world, null, null)
	await _test_no_drift(world, load("res://data/cosmetics/top_hat.tres") as CosmeticData,
			load("res://data/cosmetics/short_braid.tres") as CosmeticData)


func _test_blink() -> void:
	var blinks: int = 0
	var shut_frames: int = 0
	var before: float = 0.0
	var mouth: float = 0.0
	var frames: int = roundi(WATCHED_SEC / STEP_SEC)
	for frame: int in frames:
		_visual.update_animation(STEP_SEC, 0.0, true, 0.0, false, 0, false)
		var now: float = _face()[0]
		blinks += int(now == 1.0 and before < 1.0)
		shut_frames += int(now > 0.0)
		before = now
		mouth = maxf(mouth, maxf(_face()[1], _face()[2]))
	_assert_true(blinks >= 2, "At rest the eyes shut fully, again and again (%d in %d s)" % [blinks, WATCHED_SEC])
	_assert_true(shut_frames < frames / 10, "At rest the eyes are open at least nine tenths of the time")
	_assert_true(mouth == 0.0, "At rest the mouth stays as it is")


func _test_heavy(world: Node3D) -> void:
	var hands: PlayerHands = _wizard.get_node(^"HandsController") as PlayerHands
	hands.grab_body(world.get_node(^"TestHeavyCrate") as RigidBody3D)
	await _wait(0.5)
	_assert_face([0.0, 0.0, 1.0], "A heavy crate brings the grimace")
	hands.force_drop()
	await _wait(0.5)
	_assert_true(_face()[2] == 0.0, "Without the crate the grimace goes")


func _test_fall(bought_beard: String) -> void:
	_visual.wear(&"beard", null if bought_beard.is_empty()
			else load("res://data/cosmetics/%s.tres" % bought_beard) as CosmeticData)
	# High enough to fall fast, too low for the landing to be a tumble (fall_tumble_speed).
	_wizard.global_position.y += 2.5
	await _wait(0.4)
	_assert_true(not _wizard.is_on_floor(), "The wizard is still in the air")
	_assert_face([0.0, 1.0, 0.0], "A fall opens the mouth in an O")
	var making_way: Array[Node] = _visual.get_skeleton().find_children("*", "MeshInstance3D", true, false).filter(
			func(part: MeshInstance3D) -> bool:
				var shape: int = part.find_blend_shape_by_name(&"mouth_o")
				return part.is_visible_in_tree() and shape >= 0 and part.get_blend_shape_value(shape) == 1.0)
	_assert_true(making_way.size() == 4, "The eyes, the mouth, the head and the beard (%s) make the O" % bought_beard)
	await _wait(1.5)
	_assert_true(_wizard.is_on_floor() and _face()[1] == 0.0, "On the ground the mouth shuts again")


func _test_tumble() -> void:
	_wizard.trigger_tumble(Vector3(2.0, 1.0, 0.0), 1.2, false)
	await _wait(0.5)
	_assert_true(_wizard.is_tumbled(), "The wizard is still down")
	_assert_face([0.0, 1.0, 0.0], "A tumble opens the mouth in an O")
	await _wait(1.5)
	_assert_true(not _wizard.is_tumbled() and _face()[1] == 0.0, "Back on its feet the mouth shuts again")
	for slot: StringName in WornPieces.BONES:
		(_wizard.get_node(^"WizardCosmetics") as WizardCosmetics).recover(slot)


## On the head and in the copy that flies off, seen from in front and from the side.
func _test_hats_apart() -> void:
	var loose: MeshInstance3D = _visual.get_cosmetic_template(&"hat").get_child(0) as MeshInstance3D
	for hat: MeshInstance3D in [_visual.get_skeleton().get_node(^"hat"), loose]:
		for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
			var outlines: Array[PackedFloat32Array] = []
			for player: int in WizardPalette.VARIANT_COUNT:
				_wizard.set_color_variant(player)
				outlines.append(_outline(hat, axis))
			var closest: float = INF
			for one: int in outlines.size():
				for other: int in one:
					closest = minf(closest, _area_between(outlines[one], outlines[other]))
			_assert_true(closest > APART_M2, "The hats of any two players have other outlines (%.3f m2, %s, axis %d)"
					% [closest, "worn" if hat != loose else "flying", axis])
	_wizard.set_color_variant(0)


func _test_no_drift(world: Node3D, hat: CosmeticData, beard: CosmeticData) -> void:
	_visual.wear(&"hat", hat)
	_visual.wear(&"beard", beard)
	_wizard.set_color_variant(2)
	await _wait(0.5)
	var before: Array[Transform3D] = [_seat(&"hat"), _seat(&"beard")]
	for round: int in 3:
		_wizard.trigger_tumble(Vector3(2.0, 2.0, 0.0), 1.2, true)
		await _wait(0.2)
		var flying: Array[Node] = world.find_children("*", "DetachedProp", false, false)
		_assert_true(flying.size() == 2, "The hat and the beard fly off")
		if hat == null and round == 0:
			var shown: MeshInstance3D = flying[0].find_children("hat", "MeshInstance3D", true, false)[0]
			_assert_true(shown.get_blend_shape_value(shown.find_blend_shape_by_name(&"hat_flat")) == 1.0,
					"The flying hat keeps the shape of its player")
		await _wait(1.4)
		for slot: StringName in WornPieces.BONES:
			(_wizard.get_node(^"WizardCosmetics") as WizardCosmetics).recover(slot)
	await _wait(0.5)
	var after: Array[Transform3D] = [_seat(&"hat"), _seat(&"beard")]
	_assert_true(_visual.is_cosmetic_visible(&"hat") and _visual.is_cosmetic_visible(&"beard")
			and before[0].is_equal_approx(after[0]) and before[1].is_equal_approx(after[1]),
			"After three falls the %s and its beard sit where they sat" % ("hat" if hat == null else String(hat.id)))


## Where the piece sits on the bone that carries it, and that bone on the head. The springs
## turn the bone for a while, so its turn is left out.
func _seat(slot: StringName) -> Transform3D:
	var skeleton: Skeleton3D = _visual.get_skeleton()
	var bone: int = skeleton.find_bone(WornPieces.BONES[slot])
	var on_head: Transform3D = Transform3D(Basis.from_scale(skeleton.get_bone_pose_scale(bone)),
			skeleton.get_bone_pose_position(bone))
	for mount: BoneAttachment3D in skeleton.find_children("*", "BoneAttachment3D", false, false):
		if mount.bone_name == WornPieces.BONES[slot]:
			var holder: Node3D = mount.get_child(0) as Node3D
			return on_head * holder.transform * (holder.get_child(0) as Node3D).transform
	return on_head * (skeleton.get_node(String(slot)) as Node3D).transform


## How far the hat reaches to both sides in each band of its height, as its shape keys bend it.
func _outline(hat: MeshInstance3D, axis: int) -> PackedFloat32Array:
	var reach: PackedFloat32Array = []
	reach.resize(2 * ceili(1.5 / BAND_M))
	var shaped: ArrayMesh = hat.bake_mesh_from_current_blend_shape_mix()
	for surface: int in shaped.get_surface_count():
		for point: Vector3 in shaped.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var band: int = 2 * clampi(floori((point.y - 1.0) / BAND_M), 0, reach.size() / 2 - 1)
			reach[band] = minf(reach[band], point[axis])
			reach[band + 1] = maxf(reach[band + 1], point[axis])
	return reach


func _area_between(one: PackedFloat32Array, other: PackedFloat32Array) -> float:
	var area: float = 0.0
	for index: int in one.size():
		area += absf(one[index] - other[index]) * BAND_M
	return area


func _wait(seconds: float) -> void:
	for frame: int in roundi(seconds / STEP_SEC):
		await _tree.physics_frame


## What the eyes and the mouth show, in the order of SHAPES: every part has to agree.
func _face() -> Array[float]:
	var weights: Array[float] = []
	for shape: StringName in SHAPES:
		var seen: Array[float] = []
		for part: NodePath in [^"eyes", ^"nose_mouth", ^"head"]:
			var mesh: MeshInstance3D = _visual.get_skeleton().get_node(part) as MeshInstance3D
			seen.append(mesh.get_blend_shape_value(mesh.find_blend_shape_by_name(shape)))
		weights.append(seen[0] if seen.min() == seen.max() else NAN)
	return weights


func _assert_face(expected: Array[float], label: String) -> void:
	_assert_true(_face() == expected, "%s %s" % [label, _face()])


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: ", label)
	else:
		failed += 1
		push_error("FAIL: " + label)
