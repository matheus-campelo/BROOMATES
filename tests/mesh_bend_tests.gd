class_name MeshBendTests
extends RefCounted
## A model that its bones bend is drawn in one call, and looks as it did. Called by
## tests/run_tests.gd.
## Intent: docs/PROGRESS.md M3.7 (calls are saved before any is added) and docs/CONTRACTS.md
## 10 (the budget of draw calls).

const MODELS: Array[PackedScene] = [preload("res://assets/models/enemy_pigeon.glb"),
		preload("res://assets/models/enemy_inspector.glb")]
const BENT: Quaternion = Quaternion(0.1, 0.2, 0.1, 0.9695)
const NEAR_M: float = 0.001


## The arguments of equal are (actual, expected, label).
func run(equal: Callable) -> void:
	for scene: PackedScene in MODELS:
		var model: Node = scene.instantiate()
		var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for bone: int in skeleton.get_bone_count():
			skeleton.set_bone_pose_rotation(bone, BENT * skeleton.get_bone_pose_rotation(bone))
		var before: PackedVector3Array = _bent_points(skeleton)
		MeshMerge.merge_bent(skeleton, 0.0)
		var after: PackedVector3Array = _bent_points(skeleton)
		var off: int = range(mini(before.size(), after.size())).filter(func(point: int) -> bool:
			return before[point].distance_to(after[point]) > NEAR_M).size()
		equal.call([skeleton.get_child_count(), before.is_empty(), after.size(), off],
				[1, false, before.size(), 0], "%s is one mesh whose points go where they went" % model.name)
		model.free()


## Where the graphics card puts every point. The engine's own way to ask needs one.
func _bent_points(skeleton: Skeleton3D) -> PackedVector3Array:
	var points: PackedVector3Array = []
	for node: Node in skeleton.get_children():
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
