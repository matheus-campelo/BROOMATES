class_name MagnetPull
extends RefCounted
## One metal thing on its way to where an Ímã Caótico was cast. Only the host has them.

## From the middle of the thing to the place.
const ARRIVED_M: float = 1.4
const MPS2: float = 30.0
## 1/s: it brakes over the last metres instead of shooting past.
const BRAKE: float = 4.0
## What stays of its speed once it is there, so that it drops at the caster's feet.
const LEFT_OVER: float = 0.3
## Above this speed, losing more than half of it in a tick is a wall or somebody.
const STUCK_SPEED: float = 3.0
const LONGEST_S: float = 2.5

var velocity: Vector3 = Vector3.ZERO

var _body: RigidBody3D
var _place: Vector3
var _top_speed: float
var _speed: float = 0.0
var _left_s: float = LONGEST_S


func _init(body: RigidBody3D, place: Vector3, top_speed: float) -> void:
	_body = body
	_place = place
	_top_speed = top_speed


func left_m() -> float:
	return _body.global_position.distance_to(_place)


## One physics tick. False once it is there, something stopped it or somebody has it.
func run(delta: float) -> bool:
	_left_s -= delta
	if (_body.collision_layer & SharedCrate.METAL_LAYER_BIT == 0 or _left_s <= 0.0
			or _is_stuck()):
		return false
	var way: Vector3 = _place - _body.global_position
	if way.length() <= ARRIVED_M:
		_body.linear_velocity = velocity * LEFT_OVER
		return false
	_speed = minf(minf(_speed + MPS2 * delta, _top_speed), way.length() * BRAKE)
	velocity = way.normalized() * _speed
	_body.sleeping = false
	_body.linear_velocity = velocity
	return true


## The wizard or enemy it is about to run into, or null.
func who_is_ahead(delta: float) -> CharacterBody3D:
	var hit: KinematicCollision3D = _body.move_and_collide(velocity * delta * 2.0, true)
	return hit.get_collider() as CharacterBody3D if hit != null else null


func _is_stuck() -> bool:
	return (velocity.length() > STUCK_SPEED
			and _body.linear_velocity.dot(velocity) < velocity.length_squared() * 0.5)
