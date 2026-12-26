class_name FreeRoom
extends RefCounted
## Finds what has room where in a module: where a wizard walks and what fits in a place. For
## tests/island_module_tests.gd, which says what a module must be.

## What stops a body: docs/CONTRACTS.md 1.
const WORLD_STATIC_AND_LOS: int = 1 | 1 << 9
const WIZARD: PackedScene = preload("res://scenes/player/wizard_player.tscn")
## Between the places where the wizard is tried, in any direction. An opening narrower than
## this may be missed.
const STRIDE_M: float = 0.5
## The highest edge that a wizard walks over.
const STEP_M: float = 0.3


## Where on the floor the body of a wizard fits, stride by stride from there.
static func walked_from(module: Node3D, there: Vector3) -> Array[Vector3]:
	var wizard: Node = WIZARD.instantiate()
	var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	body.shape = (wizard.find_children("*", "CollisionShape3D", false)[0] as CollisionShape3D).shape
	wizard.free()
	body.collision_mask = WORLD_STATIC_AND_LOS
	var half_m: float = body.shape.get_debug_mesh().get_aabb().size.y * 0.5
	var space: PhysicsDirectSpaceState3D = module.get_world_3d().direct_space_state
	var floors: Dictionary[Vector2i, Vector3] = {Vector2i.ZERO: there}
	var next: Array[Vector2i] = [Vector2i.ZERO]
	while not next.is_empty():
		var from: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if floors.has(from + way):
				continue
			var step: Vector3 = floors[from] + Vector3(way.x, 0.0, way.y) * STRIDE_M
			var ground: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
					step + Vector3.UP * STEP_M, step + Vector3.DOWN * STEP_M, WORLD_STATIC_AND_LOS))
			if ground.is_empty():
				continue
			body.transform.origin = ground["position"] + Vector3.UP * (half_m + 0.05)
			if space.intersect_shape(body, 1).is_empty():
				floors[from + way] = ground["position"]
				next.append(from + way)
	return floors.values()


## On something solid, with nothing solid in the way.
static func fits(spot: Node3D, size: Vector3) -> bool:
	var foot: Vector3 = spot.global_position
	return is_free(spot, size, spot.global_transform.translated_local(Vector3.UP * 0.05)
			) and not spot.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.05, foot + Vector3.DOWN * 0.15,
			WORLD_STATIC_AND_LOS)).is_empty()


## Nothing solid in a box of that size that stands there.
static func is_free(near: Node3D, size: Vector3, foot: Transform3D) -> bool:
	var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	body.shape = box
	body.transform = foot.translated_local(Vector3.UP * size.y * 0.5)
	body.collision_mask = WORLD_STATIC_AND_LOS
	return near.get_world_3d().direct_space_state.intersect_shape(body, 1).is_empty()
