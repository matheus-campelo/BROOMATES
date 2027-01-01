class_name AltarNameTests
extends RefCounted
## The name over an altar never hides the sign that tells where the wizard is, and comes back as
## soon as it covers none. Called by tests/run_tests.gd.
## Intent: issue 89 and docs/contracts/10-assets.md 10.

const STOCKROOM: PackedScene = preload("res://scenes/world/modules/module_07_stockroom.tscn")
## On the floor of the stockroom, as high as the camera: with the altar right before the sign of
## the far wall, and with it to one side.
const BEHIND_IT: Vector3 = Vector3(2.5, 1.9, 3.5)
const BESIDE_IT: Vector3 = Vector3(-3.0, 1.9, 3.5)


## The arguments of equal are (actual, expected, label).
static func run(tree: SceneTree, equal: Callable) -> void:
	var room: Node3D = STOCKROOM.instantiate() as Node3D
	tree.root.add_child(room)
	var eye: Camera3D = Camera3D.new()
	room.add_child(eye)
	eye.make_current()
	equal.call(await _hidden_from(BEHIND_IT, room, eye), 1.0, "An altar's name makes way for the sign behind it")
	equal.call(await _hidden_from(BESIDE_IT, room, eye), 0.0, "and is back where it covers no sign")
	room.add_child(_wall_before_the_sign())
	equal.call(await _hidden_from(BEHIND_IT, room, eye), 0.0, "and stays when a wall hides the sign anyway")
	room.free()


static func _hidden_from(place: Vector3, room: Node3D, eye: Camera3D) -> float:
	eye.position = place
	eye.look_at((room.get_node(^"Signs/SectorSouth/Title") as Node3D).global_position)
	for tick: int in ceili(AltarName.FADE_S * Engine.physics_ticks_per_second) + 2:
		await room.get_tree().physics_frame
	return (room.get_node(^"Altars/Altar/Words") as AltarName).transparency


static func _wall_before_the_sign() -> StaticBody3D:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(8.0, 8.0, 0.2)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = FreeRoom.WORLD_STATIC_AND_LOS
	wall.position = Vector3(0.0, 2.0, -4.0)
	wall.add_child(shape)
	return wall
