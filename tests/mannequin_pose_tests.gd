class_name MannequinPoseTests
extends RefCounted
## Intent: docs/GDD.md 5.1 (the mannequin is caught frozen halfway through a step) and a bug:
## whoever turned around found it with both feet 14 cm over the floor.

const MANNEQUIN: PackedScene = preload("res://scenes/enemies/variants/mannequin.tscn")
## A point of the sole may miss the floor by this much, and nobody sees it.
const NEAR_M: float = 0.02
## Past the last pose, to the first one again.
const STEPS: int = 7


## The arguments of equal are (actual, expected, label).
static func run(tree: SceneTree, equal: Callable) -> void:
	for state: BaseEnemy.State in [BaseEnemy.State.PATROL, BaseEnemy.State.CHASE]:
		var mannequin: BaseEnemy = MANNEQUIN.instantiate()
		mannequin.process_mode = Node.PROCESS_MODE_DISABLED
		tree.root.add_child(mannequin)
		mannequin.state = state
		var visual: MannequinVisual = mannequin.get_node(^"Visual")
		var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0]
		var in_the_air: Array[int] = []
		if absf(_lowest_m(mannequin, skeleton)) > NEAR_M:
			in_the_air.append(-1)
		mannequin.velocity = Vector3.FORWARD
		visual._process(0.5 * MannequinVisual.STEP_M)
		for step: int in STEPS:
			if absf(_lowest_m(mannequin, skeleton)) > NEAR_M:
				in_the_air.append(step)
			visual._process(MannequinVisual.STEP_M)
		equal.call(in_the_air, [] as Array[int], "%s, it is frozen with a foot on the floor in every step" % (
				"on somebody" if state == BaseEnemy.State.CHASE else "on its own"))
		mannequin.free()


static func _lowest_m(mannequin: BaseEnemy, skeleton: Skeleton3D) -> float:
	var lowest_m: float = INF
	for point: Vector3 in MeshBendTests.bent_points(skeleton, skeleton.get_children()):
		lowest_m = minf(lowest_m, mannequin.to_local(skeleton.to_global(point)).y)
	return lowest_m
