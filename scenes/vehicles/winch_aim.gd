class_name WinchAim
extends RefCounted
## What the winch's hook can hold, and which of it a player means. The operator's
## marker and the host's answer both ask here, so what lights up is what is caught.

const TARGET_LAYER: int = 9
const TARGET_LAYER_BIT: int = 1 << TARGET_LAYER - 1
const WALL_LAYER_BIT: int = 1
## The rope's length.
const REACH_M: float = 14.0
const MAX_CANDIDATES: int = 32


## Whoever takes a target in hands or puts it in the basket takes it off the layer.
static func is_target(body: Node) -> bool:
	return body is PhysicsBody3D \
			and (body as PhysicsBody3D).collision_layer & TARGET_LAYER_BIT != 0


## Where the hook goes for it from there: to its ring or, when that is inside the floor or
## a wall as in a crate that fell over, to its middle. INF when something stops it first.
static func way_to(world: World3D, from: Vector3, target: PhysicsBody3D) -> Vector3:
	for to: Vector3 in [hook_point(target), target.global_position]:
		if is_free(world, from, to, target):
			return to
	return Vector3.INF


## Nothing of those layers between the two but the target itself.
static func is_free(world: World3D, from: Vector3, to: Vector3, target: PhysicsBody3D,
		blockers: int = WALL_LAYER_BIT | TARGET_LAYER_BIT) -> bool:
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			from, to, blockers, [target.get_rid()])).is_empty()


## Where the hook holds it.
static func hook_point(body: Node3D) -> Vector3:
	var ring: Marker3D = body.get_node_or_null(^"HookPoint") as Marker3D
	return ring.global_position if ring != null else body.global_position


## The target nearest to the middle of the aim, no farther from it than cone_cos, that the
## rope reaches with nothing in between, or null.
static func pick(world: World3D, eye: Vector3, aim: Vector3, muzzle: Vector3,
		cone_cos: float) -> PhysicsBody3D:
	var best: PhysicsBody3D = null
	var best_cos: float = cone_cos
	for body: PhysicsBody3D in bodies_within(world, muzzle, REACH_M, TARGET_LAYER_BIT):
		var at: Vector3 = hook_point(body)
		var cos_off: float = (at - eye).normalized().dot(aim)
		if cos_off > best_cos and way_to(world, muzzle, body).is_finite():
			best = body
			best_cos = cos_off
	return best


## The target nearest to being right under the muzzle that could be lifted straight up
## to its height, or null.
static func pick_below(world: World3D, muzzle: Vector3, radius_m: float) -> PhysicsBody3D:
	var best: PhysicsBody3D = null
	var best_m: float = radius_m
	for body: PhysicsBody3D in bodies_within(world, muzzle, REACH_M, TARGET_LAYER_BIT):
		var at: Vector3 = body.global_position
		var over: Vector3 = Vector3(at.x, muzzle.y, at.z)
		if at.y < muzzle.y and over.distance_to(muzzle) < best_m \
				and way_to(world, over, body).is_finite():
			best = body
			best_m = over.distance_to(muzzle)
	return best


## Those on that layer whose ring or, without one, middle is no farther than that.
static func bodies_within(world: World3D, from: Vector3, reach_m: float,
		layer_bit: int) -> Array[PhysicsBody3D]:
	var around: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var reach: SphereShape3D = SphereShape3D.new()
	reach.radius = reach_m
	around.shape = reach
	around.transform.origin = from
	around.collision_mask = layer_bit
	var bodies: Array[PhysicsBody3D] = []
	for found: Dictionary in world.direct_space_state.intersect_shape(around, MAX_CANDIDATES):
		var body: PhysicsBody3D = found["collider"] as PhysicsBody3D
		if from.distance_to(hook_point(body)) <= reach_m:
			bodies.append(body)
	return bodies
