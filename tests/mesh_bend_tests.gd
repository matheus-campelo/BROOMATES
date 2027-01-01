class_name MeshBendTests
extends RefCounted
## Intent: docs/PROGRESS.md M3.7 and the home pad budget in docs/CONTRACTS.md 10.
## Joining an enemy or a wizard's shadow must not change where its bones take it.

const MODELS: Array[PackedScene] = [preload("res://assets/models/enemy_pigeon.glb"),
		preload("res://assets/models/enemy_inspector.glb")]
const BENT: Quaternion = Quaternion(0.1, 0.2, 0.1, 0.9695)
const NEAR_M: float = 0.001


## The arguments of equal are (actual, expected, label).
func run(tree: SceneTree, equal: Callable) -> void:
	_test_body_shadow(tree, equal)
	for scene: PackedScene in MODELS:
		var model: Node = scene.instantiate()
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for bone: int in skeleton.get_bone_count():
			skeleton.set_bone_pose_rotation(bone, BENT * skeleton.get_bone_pose_rotation(bone))
		var before: PackedVector3Array = bent_points(skeleton, skeleton.get_children())
		MeshMerge.merge_bent(skeleton, 0.0)
		var after: PackedVector3Array = bent_points(skeleton, skeleton.get_children())
		equal.call([skeleton.get_child_count(), _same_pose(before, after)], [1, true],
				"%s is one mesh whose points go where they went" % model.name)
		model.free()


func _test_body_shadow(tree: SceneTree, equal: Callable) -> void:
	var wizard: WizardVisual = preload("res://scenes/player/wizard_puppet.tscn").instantiate()
	tree.root.add_child(wizard)
	var skeleton: Skeleton3D = wizard.get_skeleton()
	wizard.get_animator().play(&"run", 0.0)
	wizard.get_animator().advance(0.13)
	var body: Array[Node] = []
	var shadows: Array[Node] = []
	var separate: Array[String] = []
	for part: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", false, false):
		if part.name in [&"arms", &"belt_bag", &"boots", &"hands", &"legs", &"robe"]:
			body.append(part)
		if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			shadows.append(part)
		elif part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			separate.append(String(part.name))
	separate.sort()
	equal.call(separate, ["beard", "hat", "head"], "Only the detachable pieces and head cast separately")
	equal.call(shadows.size(), 1, "The wizard casts one body shadow")
	if shadows.size() == 1:
		var shadow: MeshInstance3D = shadows[0] as MeshInstance3D
		equal.call([shadow.mesh.get_surface_count(), shadow.get_node(shadow.skeleton) == skeleton,
				_same_pose(bent_points(skeleton, body), bent_points(skeleton, shadows))],
				[1, true, true], "One shadow surface follows the running wizard's body")
	wizard.free()


func _same_pose(before: PackedVector3Array, after: PackedVector3Array) -> bool:
	if before.is_empty() or before.size() != after.size():
		return false
	for point: int in before.size():
		if before[point].distance_to(after[point]) > NEAR_M:
			return false
	return true


## Where the graphics card puts every point. The engine's own way to ask needs one.
static func bent_points(skeleton: Skeleton3D, parts: Array[Node]) -> PackedVector3Array:
	var points: PackedVector3Array = []
	for node: Node in parts:
		var piece: MeshInstance3D = node as MeshInstance3D
		var turns: Array[Transform3D] = []
		for bind: int in piece.skin.get_bind_count():
			var bone: int = piece.skin.get_bind_bone(bind)
			if not piece.skin.get_bind_name(bind).is_empty():
				bone = skeleton.find_bone(piece.skin.get_bind_name(bind))
			turns.append(skeleton.get_bone_global_pose(bone) * piece.skin.get_bind_pose(bind))
		for surface: int in piece.mesh.get_surface_count():
			var arrays: Array = piece.mesh.surface_get_arrays(surface)
			var shares: int = (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() \
					/ (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			for point: int in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				var there: Vector3 = Vector3.ZERO
				for share: int in range(point * shares, (point + 1) * shares):
					there += (turns[arrays[Mesh.ARRAY_BONES][share]]
							* (arrays[Mesh.ARRAY_VERTEX][point] as Vector3) * float(arrays[Mesh.ARRAY_WEIGHTS][share]))
				points.append(there)
	return points
