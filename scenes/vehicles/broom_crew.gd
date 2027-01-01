class_name BroomCrew
extends RefCounted
## Assentos e trava de input da vassoura (Onda 3 arquitetura): o layout
## vem como DADO do BroomData (grupo 2-4, papel/eixo/verbo por assento)
## e o input de voo vem das maos do OCUPANTE (SeatHands) — assento vazio = eixo/verbo
## mortos, e e isto que impede a vassoura vazia de decolar com tecla a pe. Assento
## amarrado: claim com preferred so ocupa AQUELE assento (P2 primeiro nao rouba o
## Assento 1).

const MAX_SEATS: int = 4

var _layout: Array[BroomSeatData] = []
var _seats: Array[Node] = []
## Occupants still on their way to the seat: it is theirs, but it obeys nobody yet.
var _arriving: Array[Node] = []
## Occupants whose seats got other jobs: what they hold from before counts for nothing
## until they let go of everything.
var _holding_over: Array[Node] = []
var _pulls: BroomPulls = BroomPulls.new()
var _hands: SeatHands = SeatHands.new()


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


## A held item is kept out of the seats in use and of the parts on the nose, only while the
## broom is anchored: one that flies up would take the item with it.
static func block_carried_items(broom: Broom) -> void:
	for index: int in MAX_SEATS:
		var block: CollisionObject3D = broom.get_node("Seat%d/CarryBlock" % (index + 1)) as CollisionObject3D
		block.collision_layer = CarryCollision.CARRY_BLOCK_MASK \
				if broom.is_anchored() and index < broom.get_seat_count() else 0
	(broom.get_node(^"NoseCarryBlock") as CollisionObject3D).collision_layer = \
			CarryCollision.CARRY_BLOCK_MASK if broom.is_anchored() else 0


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
		var input: PlayerInput = SeatHands.of(occupant) as PlayerInput
		if input != null:
			input.poll_if_stale(delta)
	_holding_over = _holding_over.filter(SeatHands.is_steering)
	var hands: Array[InputSnapshot] = []
	for seat: int in _seats.size():
		hands.append(SeatHands.of(_seats[seat]) if _is_manned(seat) else null)
	_pulls.update(delta, hands)


func get_hands() -> SeatHands:
	return _hands


func get_pulls() -> BroomPulls:
	return _pulls


func read_yaw_axis() -> float:
	return _pulls.yaw_axis() if _pulls.is_on() else _read(&"yaw")


func read_alt_axis() -> float:
	return _pulls.alt_axis() if _pulls.is_on() else _read(&"altitude")


## From 0, drifting, to 1, the fastest without turbo. Whoever trains alone climbs with the
## key of the throttle, so that broom speeds up by itself, away from the ground.
func read_throttle(is_high: bool) -> float:
	if _pulls.is_on():
		return _pulls.throttle()
	if _layout.any(func(seat: BroomSeatData) -> bool: return seat.commands(&"throttle")):
		return maxf(_read(&"throttle"), 0.0)
	return float(is_high and count() > 0)


func read_turbo_requested() -> bool:
	return _pulls.gives_turbo() if _pulls.is_on() else _read(&"turbo") > 0.0


func read_brake() -> bool:
	return _pulls.is_held() if _pulls.is_on() else _read(&"brake") > 0.0


## Whether somebody in that seat has this verb right now.
func can_use(occupant: Node, verb_name: StringName) -> bool:
	var seat: int = seat_of(occupant)
	return _is_manned(seat) and _layout[seat].has_verb(verb_name)


func is_driven(axis_name: StringName) -> bool:
	return _seat_for(axis_name) >= 0


func _is_manned(index: int) -> bool:
	return (is_awake(index) and not _arriving.has(_seats[index])
			and not _holding_over.has(_seats[index]))


## What the rider in charge of that control asks for, or nothing without one.
func _read(control: StringName) -> float:
	var seat: int = _seat_for(control)
	return _hands.read(_seats[seat], control) if seat >= 0 else 0.0


func _seat_for(control: StringName) -> int:
	for i: int in _seats.size():
		if _is_manned(i) and _layout[i].commands(control):
			return i
	return -1
