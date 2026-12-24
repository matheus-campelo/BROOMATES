class_name WinchAim
extends RefCounted
## What the winch's hook can hold, and which of it a player means. The operator's
## marker and the host's answer both ask here, so what lights up is what is caught.

const TARGET_LAYER_BIT: int = 256
const WALL_LAYER_BIT: int = 1
## The rope's length.
const REACH_M: float = 14.0
## Cosine of the widest angle between the aim and a target it still means. The camera
## looks over the wizard's shoulder and not from its eyes, so a tight one would miss.
const CONE_COS: float = 0.94
const MAX_CANDIDATES: int = 16


## Whoever takes a target in hands or puts it in the basket takes it off the layer.
static func is_target(body: Node) -> bool:
	return body is PhysicsBody3D \
			and (body as PhysicsBody3D).collision_layer & TARGET_LAYER_BIT != 0


## Where the hook holds it.
static func hook_point(body: Node3D) -> Vector3:
	var ring: Marker3D = body.get_node_or_null(^"HookPoint") as Marker3D
	return ring.global_position if ring != null else body.global_position


## The target nearest to the middle of the aim that the rope reaches with nothing in
## between, or null.
static func pick(world: World3D, eye: Vector3, aim: Vector3, muzzle: Vector3) -> PhysicsBody3D:
	var around: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var reach: SphereShape3D = SphereShape3D.new()
	reach.radius = REACH_M
	around.shape = reach
	around.transform.origin = muzzle
	around.collision_mask = TARGET_LAYER_BIT
	var best: PhysicsBody3D = null
	var best_cos: float = CONE_COS
	for found: Dictionary in world.direct_space_state.intersect_shape(around, MAX_CANDIDATES):
		var body: PhysicsBody3D = found["collider"] as PhysicsBody3D
		var at: Vector3 = hook_point(body)
		var cos_off: float = (at - eye).normalized().dot(aim)
		if cos_off > best_cos and muzzle.distance_to(at) <= REACH_M \
				and _is_clear(world, muzzle, at, body):
			best = body
			best_cos = cos_off
	return best


static func _is_clear(world: World3D, from: Vector3, to: Vector3, target: PhysicsBody3D) -> bool:
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			from, to, WALL_LAYER_BIT, [target.get_rid()])).is_empty()
