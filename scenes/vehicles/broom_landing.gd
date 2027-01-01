class_name BroomLanding
extends RefCounted
## Automatic anchor of the broom (GDD 3.2: nobody can forget a button): slow and
## low for a moment, or braking low, and it anchors itself. An empty one also anchors
## across whatever holds it up, because nobody is aboard to fly it off.

const ANCHOR_MAX_SPEED: float = 1.6
const BRAKE_MAX_SPEED: float = 2.5
const ANCHOR_SETTLE_TIME: float = 0.25
const ANCHOR_CLEARANCE_M: float = 0.9
const TAKEOFF_GRACE_TIME: float = 0.9
## An empty broom going from a climb to its sink is slower than this for about 0.7 s,
## so a full second means that something holds it up.
const HELD_UP_MAX_SPEED: float = 0.4
const HELD_UP_TIME: float = 1.0
const WIZARD_LAYER: int = 2

var _settling: float = 0.0
var _held_up: float = 0.0
var _takeoff_grace: float = 0.0


func take_off() -> void:
	_settling = 0.0
	_held_up = 0.0
	_takeoff_grace = TAKEOFF_GRACE_TIME


func is_taking_off() -> bool:
	return _takeoff_grace > 0.0


func progress() -> float:
	return clampf(_settling / ANCHOR_SETTLE_TIME, 0.0, 1.0)


## True on the tick in which the broom should anchor.
func should_anchor(delta: float, broom: Broom, alt_axis: float) -> bool:
	var speed: float = broom.linear_velocity.length()
	var clearance: float = broom.get_ground_clearance_m()
	_takeoff_grace = maxf(_takeoff_grace - delta, 0.0)
	# To the physics a wizard is a body that nothing moves: one who stands on the hull, or
	# beside it while it turns, would hold the broom on the ground.
	broom.set_collision_mask_value(WIZARD_LAYER, not is_taking_off())
	_settling = _settling + delta if is_ready(speed, alt_axis, clearance) else 0.0
	_held_up = _held_up + delta if speed < HELD_UP_MAX_SPEED and _is_left_alone(broom) else 0.0
	return _settling >= ANCHOR_SETTLE_TIME or _held_up >= HELD_UP_TIME \
			or (broom.is_braking() and speed < BRAKE_MAX_SPEED and _is_low(clearance))


## The clearance is the one under the middle of the broom, and below zero there is no
## ground in reach.
func is_ready(speed: float, alt_axis: float, clearance: float) -> bool:
	return speed < ANCHOR_MAX_SPEED and alt_axis <= 0.1 and _is_low(clearance)


func _is_low(clearance: float) -> bool:
	return clearance >= 0.0 and clearance <= ANCHOR_CLEARANCE_M and not is_taking_off()


## Nobody flies it, and it is not on the head of a wizard, who will walk away.
func _is_left_alone(broom: Broom) -> bool:
	return broom.get_crew_count() == 0 and not broom.get_colliding_bodies().any(
			func(body: Node3D) -> bool: return body is CharacterBody3D)
