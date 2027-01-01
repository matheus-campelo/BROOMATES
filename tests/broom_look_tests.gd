class_name BroomLookTests
extends RefCounted
## What a pair reads from its broom without any number. Called by tests/run_tests.gd with
## a fresh game_world.tscn.
## Intent: docs/progress/m4.md M4.2b (a basket that answers to a crooked load, mounts for
## each kit), and the bug that it fixed: a bought broom was drawn over the first one.

const MODELS: Array[BroomData] = [
	preload("res://data/brooms/reinforced_broom.tres"),
	preload("res://data/brooms/caravel_broom.tres"),
	preload("res://data/brooms/turbo_broom.tres"),
	preload("res://data/brooms/apprentice_broom.tres"),
]
const TOOLS: Dictionary[NodePath, NodePath] = {
	^"Winch": ^"Model/WinchMount",
	^"ArcaneHorn": ^"Model/HornMount",
	^"BroomShield": ^"Model/ShieldMount",
}
## The basket swings for about a second.
const AT_REST_TICKS: int = 120
## Between the two walls of the basket: seen from the seats, and too little to see.
const LEANS_M: float = 0.1
const LEVEL_M: float = 0.01


static func run(tree: SceneTree, world: Node3D, equal: Callable) -> void:
	var broom: Broom = world.get_node(^"Broom") as Broom
	for model: BroomData in MODELS:
		_wears_only_its_own_model(broom, model, equal)
	await _basket_leans_to_the_load(tree, world, broom, equal)


static func _wears_only_its_own_model(broom: Broom, model: BroomData, equal: Callable) -> void:
	broom.wear(model)
	var made: Node3D = model.kit.instantiate() as Node3D
	var anchor: Node3D = broom.get_node(^"Visual/AnchorMesh") as Node3D
	equal.call(_triangles(broom.get_look()) - _triangles(anchor), _triangles(made),
			"%s is drawn alone, without the broom it replaced" % model.id)
	for tool: NodePath in TOOLS:
		equal.call((broom.get_node(tool) as Node3D).position,
				(made.get_node(TOOLS[tool]) as Node3D).position, "with its %s where its model has the mount" % tool)
	made.free()


## The joined meshes cast their shadow with a copy that the camera does not see.
static func _triangles(model: Node) -> int:
	var count: int = 0
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			count += piece.mesh.get_faces().size() / 3
	return count


static func _basket_leans_to_the_load(tree: SceneTree, world: Node3D, broom: Broom,
		equal: Callable) -> void:
	var cargo: BroomCargo = broom.get_cargo()
	var crate: RigidBody3D = world.get_node(^"TestHeavyCrate") as RigidBody3D
	var right: Vector3 = broom.global_position + broom.global_basis.x
	var left: Vector3 = broom.global_position - broom.global_basis.x
	equal.call(absf(await _right_wall_m(tree, broom)) < LEVEL_M, true, "an empty basket is level")
	cargo.deposit(crate, right)
	var drop: float = await _right_wall_m(tree, broom)
	equal.call(drop < -LEANS_M, true, "a crate from the right pulls that side down (%.2f m)" % drop)
	cargo.retrieve()
	cargo.deposit(crate, left)
	drop = await _right_wall_m(tree, broom)
	equal.call(drop > LEANS_M, true, "and one from the left pulls the left down (%.2f m)" % drop)
	cargo.retrieve()
	equal.call(absf(await _right_wall_m(tree, broom)) < LEVEL_M, true, "without it the basket is level again")


## How much higher the right wall of the basket is than the left one, on the broom.
static func _right_wall_m(tree: SceneTree, broom: Broom) -> float:
	for tick: int in AT_REST_TICKS:
		await tree.physics_frame
	var basket: Node3D = broom.get_node(^"Visual/Kit/Model/Basket") as Node3D
	var rim: Vector3 = broom.get_look().get_rim()
	return (basket.transform * rim).y - (basket.transform * (rim * Vector3(-1.0, 1.0, 1.0))).y
