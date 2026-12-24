class_name SeatAnchor
extends RemoteTransform3D
## Holds one wizard in the broom's own space: the engine moves both in the same
## step, so nobody lags behind the seat, however fast the broom goes. Changing
## seats lets go of the wizard, who slides: a magnet in the new seat pulls while
## the broom's own turns and stops push (GDD 3.2).
##
## Tree: Broom > Seat1..4 (Marker3D) > SeatAnchor (built by SeatController)

## Back in the seat after sliding.
signal homed

## Two wizards trading places hop to opposite sides, or they would collide.
const HOP: Vector3 = Vector3(1.7, 2.4, 0.0)
const TETHER_M: float = 2.6
const MAGNET_START: float = 9.0
const MAGNET_END: float = 95.0
const MAGNET_GROWTH_S: float = 0.9
const MAX_SLIDE_S: float = 1.8
## What a crash, which stops the broom in one tick, throws a sliding wizard with (m/s).
const MAX_THROW: float = 4.0
const HOME_M: float = 0.07
const HOME_SPEED: float = 1.5
const SHOVE_REACH_M: float = 0.6
const SHOVE_FACTOR: float = 0.7

var _broom: Broom = null
var _sliding: bool = false
var _speed: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _broom_velocity: Vector3 = Vector3.ZERO


static func hold(wizard: Node3D, broom: Broom, seat: int) -> SeatAnchor:
	var anchor: SeatAnchor = SeatAnchor.new()
	anchor._broom = broom
	broom.get_seat_marker(seat).add_child(anchor)
	anchor.remote_path = wizard.get_path()
	return anchor


func is_home() -> bool:
	return not _sliding


func slide_to(seat: int) -> void:
	reparent(_broom.get_seat_marker(seat))
	_let_go(Vector3(HOP.x * signf(position.z), HOP.y, HOP.z))


## Whoever slides past a seated wizard knocks them off the seat for a moment.
func shove(slider: SeatAnchor) -> void:
	var apart: Vector3 = _in_broom(global_position - slider.global_position)
	if _sliding or apart.length() > SHOVE_REACH_M:
		return
	_let_go(Vector3(signf(apart.x + 0.001) * absf(slider._speed.x), 0.6,
			slider._speed.z) * SHOVE_FACTOR)


func _let_go(speed: Vector3) -> void:
	_sliding = true
	_age = 0.0
	_speed = speed
	_broom_velocity = _broom.linear_velocity


func _physics_process(delta: float) -> void:
	if not _sliding:
		return
	_age += delta
	_speed += _in_broom(_broom_velocity - _broom.linear_velocity).limit_length(MAX_THROW)
	_broom_velocity = _broom.linear_velocity
	var magnet: float = lerpf(MAGNET_START, MAGNET_END, minf(_age / MAGNET_GROWTH_S, 1.0))
	_speed -= (position * magnet + _speed * sqrt(magnet) * 1.5) * delta
	position = (position + _speed * delta).limit_length(TETHER_M)
	if _age > MAX_SLIDE_S or (position.length() < HOME_M and _speed.length() < HOME_SPEED):
		_sliding = false
		position = Vector3.ZERO
		homed.emit()


func _in_broom(vector: Vector3) -> Vector3:
	return _broom.global_basis.inverse() * vector
