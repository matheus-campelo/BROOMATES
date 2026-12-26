class_name SeatHands
extends RefCounted
## What the hands of a rider ask of the broom, by control: read from the InputSnapshot of
## whoever sits there and never from Input, so an empty seat asks for nothing. A test's
## hands take the place of the rider's, in the same seats.

## Altitude and throttle are the same stick, so no seat drives both.
const FIELDS: Dictionary[StringName, StringName] = {
	&"yaw": &"seat_yaw_axis",
	&"altitude": &"seat_alt_axis",
	&"throttle": &"seat_alt_axis",
	&"turbo": &"seat_turbo_held",
	&"brake": &"seat_brake_held",
}

var _override: Dictionary[StringName, float] = {}


static func of(occupant: Node) -> InputSnapshot:
	if not is_instance_valid(occupant):
		return null
	return occupant.get_node_or_null(^"PlayerInput") as InputSnapshot


static func is_steering(occupant: Node) -> bool:
	var input: InputSnapshot = of(occupant)
	return input != null and FIELDS.values().any(
			func(field: StringName) -> bool: return float(input.get(field)) != 0.0)


func hold(controls: Dictionary[StringName, float]) -> void:
	_override = controls


func let_go() -> void:
	_override.clear()


## From -1 to 1 on an axis, and 0 or 1 on a button.
func read(occupant: Node, control: StringName) -> float:
	if _override.has(control):
		return clampf(_override[control], -1.0, 1.0)
	var input: InputSnapshot = of(occupant)
	return float(input.get(FIELDS[control])) if input != null else 0.0
