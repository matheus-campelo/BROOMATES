class_name WizardAir
extends RefCounted
## How a wizard goes down: like anybody, slowly under the parachute, or adrift with
## Levitação Instável, which leaves little say in where to.

const GLIDE_SPEED: float = 0.8
const CHUTE_BRAKE: float = 40.0  # m/s2
## 1/s: how fast legs in the air bend the way of whoever moves them.
const GRIP: float = 6.0
const ADRIFT_GRIP: float = 1.5
const ADRIFT_GRAVITY: float = 0.35
const SWAY: float = 4.0  # m/s2
## Two turns that never line up, so the sway draws no pattern.
const SWAY_RATES: Vector2 = Vector2(1.7, 1.3)

## Set by RescueSync.
var is_gliding: bool = false

var _adrift_until: float = 0.0


func set_adrift(seconds: float) -> void:
	_adrift_until = RoomClock.real() + seconds


func is_adrift() -> bool:
	return RoomClock.real() < _adrift_until


func grip() -> float:
	return ADRIFT_GRIP if is_adrift() else GRIP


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
