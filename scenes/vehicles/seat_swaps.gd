class_name SeatSwaps
extends RefCounted
## Trading seats aboard (GDD 3.2), decided on the host. Asking takes the next seat
## at once when nobody awake is in it. Otherwise whoever sits there has a moment to agree
## by asking too: nobody loses the controls they hold without wanting to.

## The crew or what it asks for is different now.
signal changed

const OFFER_S: float = 5.0

var _broom: Broom
## By seat: the seat that its occupant asked for, or -1.
var _wanted: PackedInt32Array = []
var _left_s: PackedFloat32Array = []


func _init(broom: Broom) -> void:
	_broom = broom
	_broom.crew_changed.connect(_start_over)
	_start_over()


func wanted() -> PackedInt32Array:
	return _wanted


func ask(seat: int) -> void:
	var asker: int = _wanted.find(seat)
	if asker >= 0:
		_broom.swap_seats(asker, seat)
		return
	var target: int = _after(_wanted[seat] if _wanted[seat] >= 0 else seat)
	if target == seat:
		target = _after(seat)
	if target == seat:
		return  # the solo broom has no other seat
	if not _broom.get_crew().is_awake(target):
		_broom.swap_seats(seat, target)
		return
	_wanted[seat] = target
	_left_s[seat] = OFFER_S
	changed.emit()


func tick(delta: float) -> void:
	for seat: int in _wanted.size():
		_left_s[seat] -= delta
		if _wanted[seat] >= 0 and _left_s[seat] <= 0.0:
			_wanted[seat] = -1
			changed.emit()


func _after(seat: int) -> int:
	return (seat + 1) % _broom.get_seat_count()


## What was asked before was about other people in other seats.
func _start_over() -> void:
	_wanted.resize(_broom.get_seat_count())
	_wanted.fill(-1)
	_left_s.resize(_broom.get_seat_count())
	changed.emit()
