class_name WizardAir
extends RefCounted
## How a wizard goes down: like anybody, slowly under the parachute, or adrift with
## Levitação Instável, which leaves little say in where to. Also what pushes them along the
## ground or through the air.

const GLIDE_SPEED: float = 0.8
const CHUTE_BRAKE: float = 40.0  # m/s2
## 1/s: how fast legs on the floor and in the air bend the way of whoever moves them.
const FLOOR_GRIP: float = 14.0
const GRIP: float = 6.0
const ADRIFT_GRIP: float = 1.5
const ADRIFT_GRAVITY: float = 0.35
const SWAY: float = 4.0  # m/s2
## Two turns that never line up, so the sway draws no pattern.
const SWAY_RATES: Vector2 = Vector2(1.7, 1.3)

## m/s, along the ground: with a jump on top, still less than what the host lets a guest
## cover (MovementReferee.REACH_PER_SEC).
const PUSH_SPEED: float = 10.0

## Set by RescueSync.
var is_gliding: bool = false
## m/s2. It lasts one tick, so whatever pushes adds its own in each of them.
var push: Vector3 = Vector3.ZERO

var _adrift_until: float = 0.0


func set_adrift(seconds: float) -> void:
	_adrift_until = RoomClock.real() + seconds


func is_adrift() -> bool:
	return RoomClock.real() < _adrift_until


func is_pushed() -> bool:
	return push != Vector3.ZERO


func grip(on_floor: bool) -> float:
	if is_pushed():
		return ADRIFT_GRIP
	if on_floor:
		return FLOOR_GRIP
	return ADRIFT_GRIP if is_adrift() else GRIP


## The speed after one tick of the push, which never lifts anybody off the floor.
func pushed(velocity: Vector3, on_floor: bool, delta: float) -> Vector3:
	if not is_pushed():
		return velocity
	velocity += (Vector3(push.x, 0.0, push.z) if on_floor else push) * delta
	push = Vector3.ZERO
	var flat: Vector2 = Vector2(velocity.x, velocity.z).limit_length(PUSH_SPEED)
	return Vector3(flat.x, velocity.y, flat.y)


## The speed after one tick in the air.
func fall(velocity: Vector3, gravity: float, delta: float) -> Vector3:
	if is_adrift():
		var left_s: float = _adrift_until - RoomClock.real()
		velocity.x += sin(left_s * SWAY_RATES.x) * SWAY * delta
		velocity.z += cos(left_s * SWAY_RATES.y) * SWAY * delta
	if is_gliding and velocity.y < -GLIDE_SPEED:
		velocity.y = move_toward(velocity.y, -GLIDE_SPEED, CHUTE_BRAKE * delta)
	else:
		velocity.y -= gravity * (ADRIFT_GRAVITY if is_adrift() else 1.0) * delta
	return velocity
