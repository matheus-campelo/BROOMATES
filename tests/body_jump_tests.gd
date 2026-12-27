class_name BodyJumpTests
extends RefCounted
## A wizard who is put somewhere else leaves the loot behind.
## Intent: a bug: a swap often threw the crate metres away, and one in thirteen flew off the
## island at 1000 m/s. Whoever the Rift Shadow caught standing on loot did the same to it.

const AWAY: Vector3 = Vector3(-6.0, 0.05, 6.0)
const RISE: Vector3 = Vector3(0.0, 0.6, 0.0)
const TIMES: int = 4
const SETTLE_TICKS: int = 40


static func run(tree: SceneTree, world: Node3D, assert_equal: Callable) -> void:
	var arena: GreyboxArena = world.get_node(^"GreyboxArena") as GreyboxArena
	var wizard: WizardPlayer = world.get_node(^"WizardPlayer") as WizardPlayer
	var box: RigidBody3D = world.get_node(^"TestLightBox") as RigidBody3D
	var spot: Vector3 = arena.get_spawn_point(0)
	var stood_on: Array[float] = []
	var traded: Array[float] = []
	arena.place(wizard, AWAY, GreyboxArena.Move.LAID_OUT)
	for time: int in TIMES:
		arena.place(box, spot + RISE, GreyboxArena.Move.LAID_OUT)
		await _settle(tree)
		var there: Vector3 = box.global_position
		arena.place(wizard, there + RISE, GreyboxArena.Move.LAID_OUT)
		await _settle(tree)
		arena.place(wizard, AWAY, GreyboxArena.Move.LAID_OUT)
		await _settle(tree)
		stood_on.append(snappedf(box.global_position.distance_to(there), 0.1))
		arena.place(box, AWAY + Vector3(3.0, 0.6, 0.0), GreyboxArena.Move.LAID_OUT)
		arena.place(wizard, spot, GreyboxArena.Move.LAID_OUT)
		await _settle(tree)
		arena.place(wizard, AWAY, GreyboxArena.Move.LAID_OUT)
		arena.place(box, spot + RISE, GreyboxArena.Move.LAID_OUT)
		await _settle(tree)
		traded.append(snappedf(box.global_position.distance_to(there), 0.1))
	assert_equal.call(stood_on, [0.0, 0.0, 0.0, 0.0], "What a wizard stood on stays there")
	assert_equal.call(traded.max() < 0.4, true, "What takes their place stays in it: %s m" % [traded])


static func _settle(tree: SceneTree) -> void:
	for tick: int in SETTLE_TICKS:
		await tree.physics_frame
