class_name BroomCrew
extends RefCounted
## Assentos e trava de input da vassoura (Onda 3 arquitetura): o layout
## vem como DADO do BroomData (grupo 2-4, papel/eixo/verbo por assento)
## e o input de voo vem do snapshot seat_* do OCUPANTE (InputSnapshot), nunca de Input.*
## direto — assento vazio = eixo/verbo mortos, e e isto que impede a vassoura vazia de
## decolar com tecla a pe. Assento amarrado: claim com preferred so ocupa AQUELE assento
## (P2 primeiro nao rouba o Assento 1). Override de testes passa pela mesma trava.

const MAX_SEATS: int = 4

var _layout: Array[BroomSeatData] = []
var _seats: Array[Node] = []
## Occupants still on their way to the seat: it is theirs, but it obeys nobody yet.
var _arriving: Array[Node] = []
## Occupants whose seats got other jobs: what they hold from before counts for nothing
## until they let go of everything.
var _holding_over: Array[Node] = []
var _pulls: BroomPulls = BroomPulls.new()
## A test's hands, by field of InputSnapshot, which go through the same seats.
var _override: Dictionary[StringName, Variant] = {}


## Puts the seats of the broom's group size where the data says, hides the others
## and returns the ones in use. The menu calls it on a broom that is in no scene.
static func place_seats(broom: Broom) -> Array[Node3D]:
	var placed: Array[Node3D] = []
	var layout: Array[BroomSeatData] = broom.data.seat_layout(broom.group_size, broom.flight)
	for index: int in MAX_SEATS:
		var seat: Node3D = broom.get_node("Seat%d" % (index + 1)) as Node3D
		MeshMerge.merge(seat.get_node(^"Visual") as Node3D)
		seat.visible = index < layout.size()
		if seat.visible:
			seat.position = layout[index].local_offset
			placed.append(seat)
	return placed


## Troca o layout (tamanho do grupo). Whoever sat in a seat that no longer exists
## moves to a free one; the caller makes sure that there is one for everybody.
func configure(layout: Array[BroomSeatData]) -> void:
	_layout = layout.duplicate()
	_pulls.start(_layout)
	var crew: Array[Node] = occupants()
	_holding_over = crew
	var before: Array[Node] = _seats.duplicate()
	_seats.clear()
	_seats.resize(_layout.size())
	for occupant: Node in crew:
		var index: int = before.find(occupant)
		claim(occupant, index if index < _seats.size() else -1)


func seat_count() -> int:
	return _layout.size()


func definition(index: int) -> BroomSeatData:
	if index < 0 or index >= _layout.size():
		return null
	return _layout[index]


func has_free_seat() -> bool:
	for i: int in _seats.size():
		if not is_occupied(i):
			return true
	return false


## Ocupa o assento preferred (amarrado) ou o primeiro livre; o atual
## se ja embarcado; -1 se o assento dele esta ocupado/vassoura cheia.
func claim(occupant: Node, preferred: int = -1) -> int:
	if occupant == null:
		return -1
	var index: int = seat_of(occupant)
	if index >= 0:
		return index
	if preferred >= 0:
		if preferred >= _seats.size() or is_occupied(preferred):
			return -1
		_seats[preferred] = occupant
		return preferred
	for i: int in _seats.size():
		if not is_occupied(i):
			_seats[i] = occupant
			return i
	return -1


## The whole crew at once, null for an empty seat.
func replace(occupants_by_seat: Array[Node]) -> void:
	_seats = occupants_by_seat.duplicate()


func release(occupant: Node) -> void:
	set_arriving(occupant, false)
	for i: int in _seats.size():
		if _seats[i] == occupant:
			_seats[i] = null


## -1 for somebody who is not aboard.
func seat_of(occupant: Node) -> int:
	return _seats.find(occupant)


func occupant_of(index: int) -> Node:
	return _seats[index] if is_occupied(index) else null


## Either seat may be empty.
func swap(first: int, second: int) -> void:
	var occupant: Node = _seats[first]
	_seats[first] = _seats[second]
	_seats[second] = occupant


func set_arriving(occupant: Node, arriving: bool) -> void:
	_arriving.erase(occupant)
	if arriving:
		_arriving.append(occupant)


func is_occupied(index: int) -> bool:
	if index < 0 or index >= _seats.size():
		return false
	if _seats[index] != null and not is_instance_valid(_seats[index]):
		_seats[index] = null
	return _seats[index] != null


## Ocupantes atuais (falha comica: soltar chapeu/barba, ejetar).
func occupants() -> Array[Node]:
	var result: Array[Node] = []
	for i: int in _seats.size():
		if is_occupied(i):
			result.append(_seats[i])
	return result


## Riders who can do something about where the broom goes: with nobody but wizards
## whose players dropped out, it comes down like an empty one.
func count() -> int:
	return range(_seats.size()).filter(is_awake).size()


func is_awake(index: int) -> bool:
	return is_occupied(index) and not _seats[index].is_in_group(RemoteWizard.ASLEEP)


## Garante snapshot fresco dos ocupantes sem mago (dummy de teste com
## PlayerInput filho); mago de verdade ja amostrou na prioridade -10.
func refresh_inputs(delta: float) -> void:
	for occupant: Node in occupants():
		var input: PlayerInput = _occupant_input(occupant) as PlayerInput
		if input != null:
			input.poll_if_stale(delta)
	_holding_over = _holding_over.filter(is_steering)
	var hands: Array[InputSnapshot] = []
	for seat: int in _seats.size():
		hands.append(_input_at(seat) if _is_manned(seat) else null)
	_pulls.update(delta, hands)


func set_input_override(yaw_axis: float, turbo: bool, alt_axis: float,
		brake: bool = false) -> void:
	_override = {
		&"seat_yaw_axis": clampf(yaw_axis, -1.0, 1.0),
		&"seat_turbo_held": turbo,
		&"seat_alt_axis": clampf(alt_axis, -1.0, 1.0),
		&"seat_brake_held": brake,
	}


func clear_input_override() -> void:
	_override.clear()


func get_pulls() -> BroomPulls:
	return _pulls


func read_yaw_axis() -> float:
	return _pulls.yaw_axis() if _pulls.is_on() else float(_read(_seat_driving(&"yaw"), &"seat_yaw_axis"))


func read_alt_axis() -> float:
	return _pulls.alt_axis() if _pulls.is_on() else float(_read(_seat_driving(&"altitude"), &"seat_alt_axis"))


func read_turbo_requested() -> bool:
	return _pulls.gives_turbo() if _pulls.is_on() else bool(_read(_seat_with(&"turbo"), &"seat_turbo_held"))


func read_brake() -> bool:
	return _pulls.is_held() if _pulls.is_on() else bool(_read(_seat_with(&"brake"), &"seat_brake_held"))


## Whether somebody in that seat has this verb right now.
func can_use(occupant: Node, verb_name: StringName) -> bool:
	var seat: int = seat_of(occupant)
	return _is_manned(seat) and _layout[seat].has_verb(verb_name)


func is_driven(axis_name: StringName) -> bool:
	return _seat_driving(axis_name) >= 0


func _is_manned(index: int) -> bool:
	return (is_awake(index) and not _arriving.has(_seats[index])
			and not _holding_over.has(_seats[index]))


## What the hands in that seat do, or nothing for the seat -1.
func _read(seat: int, field: StringName) -> Variant:
	var input: InputSnapshot = _input_at(seat)
	if seat >= 0 and _override.has(field):
		return _override[field]
	return input.get(field) if input != null else 0.0


func is_steering(occupant: Node) -> bool:
	var input: InputSnapshot = _occupant_input(occupant) if is_instance_valid(occupant) else null
	return input != null and (input.seat_yaw_axis != 0.0 or input.seat_alt_axis != 0.0
			or input.seat_turbo_held or input.seat_brake_held)


func _input_at(index: int) -> InputSnapshot:
	return _occupant_input(occupant_of(index))


func _occupant_input(occupant: Node) -> InputSnapshot:
	if occupant == null:
		return null
	return occupant.get_node_or_null(^"PlayerInput") as InputSnapshot


func _seat_driving(axis_name: StringName) -> int:
	for i: int in _seats.size():
		if _is_manned(i) and _layout[i].drives_axis(axis_name):
			return i
	return -1


func _seat_with(verb_name: StringName) -> int:
	for i: int in _seats.size():
		if _is_manned(i) and _layout[i].has_verb(verb_name):
			return i
	return -1
