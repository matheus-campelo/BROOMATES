class_name WinchSpring
extends RefCounted
## The rope as the physics sees it: one spring between the broom's nose and what the
## hook holds, which pulls and never pushes. The host runs it.

const REEL_SPEED: float = 3.0
const SHORTEST_ROPE_M: float = 1.7
## The spring's own rhythm (rad/s) and damping; 1 comes to rest without a bounce.
const STIFFNESS: float = 5.5
const DAMPING: float = 1.0
## The rope pays out rather than stretch further.
const MAX_STRETCH_M: float = 0.8
## Times BroomData.winch_strength, as the reeling speed is.
const MAX_PULL_N: float = 1600.0
## A load swings less than a real one would, and hardly at all under a crane.
const SWAY_DAMPING: float = 0.7
const CRANE_SWAY_DAMPING: float = 2.6
## Nearer than this the nose shoves the load ahead of itself, so that the broom lands
## behind it and not on it.
const FENDER_M: float = 1.5
const FENDER_ACCEL: float = 16.0
const LIFT_SMOOTHING: float = 0.2

var _broom: Broom
var _load: RigidBody3D
var _rope_m: float
## How much of the load hangs from the broom instead of standing on something, 0 to 1.
var _lifted: float = 0.0


## caught is a loose body, or something fixed that pulls the broom instead.
func _init(broom: Broom, caught: PhysicsBody3D, rope_m: float) -> void:
	_broom = broom
	_load = caught as RigidBody3D
	_rope_m = rope_m


## The mass that the broom carries for the load.
func get_hanging_mass() -> float:
	return _load.mass * _lifted if is_instance_valid(_load) else 0.0


func pull(muzzle: Vector3, hook: Vector3, delta: float) -> void:
	var rope: Vector3 = hook - muzzle
	var along: Vector3 = rope.normalized()
	var strength: float = _broom.data.winch_strength
	_rope_m = maxf(move_toward(_rope_m, SHORTEST_ROPE_M, REEL_SPEED * strength * delta),
			rope.length() - MAX_STRETCH_M)
	var nose: Vector3 = muzzle - _broom.global_position
	var parting: Vector3 = -(_broom.linear_velocity + _broom.angular_velocity.cross(nose))
	if _load != null:
		parting += _load.linear_velocity
	var stretch: float = rope.length() - _rope_m
	var force: float = 0.0
	if stretch > 0.0:
		force = clampf(_pulled_kg() * STIFFNESS * (STIFFNESS * stretch
				+ 2.0 * DAMPING * parting.dot(along)), 0.0, MAX_PULL_N * strength)
	_broom.apply_force(along * force, nose)
	if _load == null:
		return
	_load.apply_force(-along * force, hook - _load.global_position)
	_lifted = lerpf(_lifted, clampf(-along.y * force / (_load.mass * Broom.GRAVITY), 0.0, 1.0),
			LIFT_SMOOTHING)
	_steady(parting - along * parting.dot(along), rope.length())


## The lighter of the two sets the pace, so that a spring this stiff never shakes it.
func _pulled_kg() -> float:
	if _load == null:
		return _broom.mass
	if _broom.freeze:
		return _load.mass
	return _load.mass * _broom.mass / (_load.mass + _broom.mass)


func _steady(sway: Vector3, distance: float) -> void:
	var damping: float = CRANE_SWAY_DAMPING if _broom.get_crane().is_on() else SWAY_DAMPING
	_load.apply_central_force(-sway * _load.mass * _lifted * damping)
	var ahead: Vector3 = -_broom.global_basis.z
	ahead.y = 0.0
	_load.apply_central_force(ahead.normalized() * _load.mass * FENDER_ACCEL
			* clampf(1.0 - distance / FENDER_M, 0.0, 1.0))
