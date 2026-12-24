class_name BroomLanding
extends RefCounted
## Automatic anchor of the broom (GDD 3.2: nobody can forget a button): slow and
## low for a moment, or braking low, and it anchors itself.

const ANCHOR_MAX_SPEED: float = 1.6
const BRAKE_MAX_SPEED: float = 2.5
const ANCHOR_SETTLE_TIME: float = 0.25
const ANCHOR_CLEARANCE_M: float = 0.9
const TAKEOFF_GRACE_TIME: float = 0.9

var _settling: float = 0.0
var _takeoff_grace: float = 0.0


func take_off() -> void:
	_settling = 0.0
	_takeoff_grace = TAKEOFF_GRACE_TIME


func is_taking_off() -> bool:
	return _takeoff_grace > 0.0


func progress() -> float:
	return clampf(_settling / ANCHOR_SETTLE_TIME, 0.0, 1.0)


## True on the tick in which the broom should anchor. A clearance below zero is
## no ground in reach.
func should_anchor(delta: float, speed: float, alt_axis: float, braking: bool,
		clearance: float) -> bool:
	_takeoff_grace = maxf(_takeoff_grace - delta, 0.0)
	_settling = _settling + delta if is_ready(speed, alt_axis, clearance) else 0.0
	return _settling >= ANCHOR_SETTLE_TIME \
			or (braking and speed < BRAKE_MAX_SPEED and _is_low(clearance))


func is_ready(speed: float, alt_axis: float, clearance: float) -> bool:
	return speed < ANCHOR_MAX_SPEED and alt_axis <= 0.1 and _is_low(clearance)


func _is_low(clearance: float) -> bool:
	return clearance >= 0.0 and clearance <= ANCHOR_CLEARANCE_M and not is_taking_off()
