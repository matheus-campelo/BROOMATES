class_name WizardFeedAccel
extends RefCounted
## How hard the wizard's body speeds up or stops, smoothed, for the springs of the hat,
## the beard, the lean and the arms.
##
## It takes each velocity once, with the time since the one before, and not once per drawn
## frame: the body moves 60 times a second, so at 120 fps the same change would come as
## twice the acceleration, cut at the limit, and then a frame of none (issue 77).

## m/s2, each axis: a landing or a teleport does not blow the springs up.
var _limit: Vector3
## Per second: how fast it grows and how fast it dies.
var _attack: float
var _decay: float
var _velocity: Vector3 = Vector3.ZERO
var _has_velocity: bool = false
var _accel: Vector3 = Vector3.ZERO


func _init(limit: float, attack: float, decay: float) -> void:
	_limit = Vector3.ONE * limit
	_attack = attack
	_decay = decay


func reset() -> void:
	_has_velocity = false
	_accel = Vector3.ZERO


## `turn` takes the axes of the velocity to those of the acceleration.
func add(delta: float, velocity: Vector3, turn: Basis = Basis.IDENTITY) -> void:
	if delta <= 0.0:
		return
	if not _has_velocity:
		_velocity = velocity
		_has_velocity = true
	var raw: Vector3 = ((velocity - _velocity) / delta).clamp(-_limit, _limit)
	_velocity = velocity
	var rate: float = _attack if raw.length() > _accel.length() else _decay
	_accel = _accel.lerp(turn * raw, 1.0 - exp(-rate * delta))


func value() -> Vector3:
	return _accel
