class_name BroomPulls
extends RefCounted
## Flying by pulls (docs/PROGRESS.md M2.0a): each seat pulls the broom along the ways of
## its axis, x to the right and y up, and the broom turns and climbs by the sum.
## The host reads the hands, and a guest shows the ones that the host sends.

## Seat axes that pull instead of steering. Not PackedVector2Array: Godot 4.7.2 leaves the
## values of a constant dictionary unconverted, and reading them as packed gives garbage.
const WAYS: Dictionary[StringName, Array] = {
	&"nw_se": [Vector2(-1.0, 1.0), Vector2(1.0, -1.0)],
	&"ne_sw": [Vector2(1.0, 1.0), Vector2(-1.0, -1.0)],
	&"up_left": [Vector2(0.0, 1.0), Vector2(-1.0, 0.0)],
	&"down_right": [Vector2(0.0, -1.0), Vector2(1.0, 0.0)],
}
const DEADZONE: float = 0.25
const RAMP_S: float = 0.15
## How far off a straight line the sum may be and still count as pulling together.
const CLEAN: float = 0.15
## A hand pushed further than this is doing something, even if the sum is nothing.
const FIRM: float = 0.5
## Share of the climbing speed at which a broom that nobody pulls comes down. Slow
## enough to anchor by itself: with the drift it must stay below BroomLanding's speed.
const SINK: float = 0.11
const SWAY_RAD: float = 0.07
const SWAY_RAD_PER_S: float = 2.6

var _layout: Array[BroomSeatData] = []
var _hands: PackedVector2Array = []
var _all_want_turbo: bool = false
var _any_wants_speed: bool = false
var _held_s: float = 0.0


func start(layout: Array[BroomSeatData]) -> void:
	_layout = layout
	_hands.clear()
	_hands.resize(layout.size() if is_on() else 0)
	_all_want_turbo = false
	_any_wants_speed = false


## Whether the seats of this layout pull at all.
func is_on() -> bool:
	return not _layout.is_empty() and WAYS.has(_layout[0].axis)


## One input per seat, null for a seat that obeys nobody.
func update(delta: float, inputs: Array[InputSnapshot]) -> void:
	for seat: int in _hands.size():
		var input: InputSnapshot = inputs[seat]
		var hand: Vector2 = Vector2.ZERO if input == null else InputSnapshot.shape_analog(
				Vector2(input.seat_yaw_axis, input.seat_alt_axis), DEADZONE, 1.0)
		_hands[seat] = _hands[seat].move_toward(hand, delta / RAMP_S)
	var riders: Array[InputSnapshot] = inputs.filter(
			func(input: InputSnapshot) -> bool: return input != null)
	var on_the_turbo: int = riders.filter(
			func(input: InputSnapshot) -> bool: return input.seat_turbo_held).size()
	_any_wants_speed = on_the_turbo > 0
	_all_want_turbo = _any_wants_speed and on_the_turbo == riders.size()
	_held_s = _held_s + delta if is_held() else 0.0


## How hard that seat pulls along each of its ways, from 0 to 1.
func strengths(seat: int) -> Array[float]:
	var pulled: Array[float] = []
	for way: Vector2 in WAYS[_layout[seat].axis]:
		pulled.append(clampf(_hands[seat].dot(way), 0.0, 1.0))
	return pulled


## A diagonal alone gives half of each side, so that only two of them make a full one.
func net() -> Vector2:
	var sum: Vector2 = Vector2.ZERO
	for seat: int in _hands.size():
		var pulled: Array[float] = strengths(seat)
		for index: int in pulled.size():
			var way: Vector2 = WAYS[_layout[seat].axis][index]
			sum += way * pulled[index] / way.length_squared()
	return sum


func yaw_axis() -> float:
	return net().x


func alt_axis() -> float:
	return -SINK if _is_adrift() else net().y


## Hands that cancel each other out stop the broom in the air.
func is_held() -> bool:
	return net().length() < CLEAN and _firmest_hand() > FIRM


## Everybody asks for it and the broom goes one straight way, or straight ahead.
func gives_turbo() -> bool:
	return _all_want_turbo and is_clean() and not is_held()


## W and S pull here, so the key of the turbo speeds the broom up for whoever holds it alone.
func throttle() -> float:
	return float(_any_wants_speed)


func is_clean() -> bool:
	var sum: Vector2 = net().abs()
	return minf(sum.x, sum.y) <= CLEAN


## A held broom rocks a little and never further, so hovering stays something people do.
func sway() -> float:
	return sin(_held_s * SWAY_RAD_PER_S) * SWAY_RAD


func to_bytes() -> PackedByteArray:
	var bytes: PackedByteArray = []
	for hand: Vector2 in _hands:
		bytes.append_array([roundi(hand.x * 100.0) + 128, roundi(hand.y * 100.0) + 128])
	return bytes


## From the host, whose layout may be one message ahead of this computer's.
func receive(bytes: PackedByteArray) -> void:
	if bytes.size() == _hands.size() * 2:
		for seat: int in _hands.size():
			_hands[seat] = Vector2(bytes[seat * 2] - 128, bytes[seat * 2 + 1] - 128) / 100.0


func _is_adrift() -> bool:
	return _firmest_hand() <= FIRM and net().length() < CLEAN


func _firmest_hand() -> float:
	var firmest: float = 0.0
	for hand: Vector2 in _hands:
		firmest = maxf(firmest, hand.length())
	return firmest
