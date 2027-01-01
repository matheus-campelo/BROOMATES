class_name CargoItem
extends RefCounted
## One body in the broom's basket: held still and without collision, because a
## kinematic crate inside the hull threw the broom away on take-off. release gives
## the body back as it came.

## What falls out starts inside the hull too, and must not kick the broom.
const CLEAR_OF_HULL_S: float = 0.7

var body: RigidBody3D
var lateral_m: float
## What the body takes up, in its own space.
var bounds: AABB
## From the middle of the basket's floor (CargoPile).
var place: Vector3 = Vector3.ZERO

var _layer: int
var _mask: int


func _init(stowed: RigidBody3D, lateral: float) -> void:
	body = stowed
	lateral_m = lateral
	bounds = CarryCollision.bounds_of(body)
	_layer = body.collision_layer
	_mask = body.collision_mask
	body.collision_layer = 0
	body.collision_mask = 0
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	_stop()


func release() -> RigidBody3D:
	body.collision_layer = _layer
	body.collision_mask = _mask
	body.freeze = false
	_stop()
	return body


func fall_out(broom: Broom, velocity: Vector3, spin: Vector3) -> void:
	release()
	body.global_position += Vector3.UP * 0.35
	body.linear_velocity = velocity
	body.angular_velocity = spin
	body.add_collision_exception_with(broom)
	broom.get_tree().create_timer(CLEAR_OF_HULL_S).timeout.connect(func() -> void:
		if is_instance_valid(body) and is_instance_valid(broom):
			body.remove_collision_exception_with(broom))


func _stop() -> void:
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
