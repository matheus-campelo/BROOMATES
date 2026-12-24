class_name BroomCrew
extends RefCounted
## Assentos e trava de input da vassoura (Onda 3 arquitetura): o layout
## vem como DADO do BroomData (grupo 2-4, papel/eixo/verbo por assento)
## e o input de voo vem do snapshot seat_* do OCUPANTE (PlayerInput),
## nunca de Input.* direto — assento vazio = eixo/verbo mortos, e e
## isto que impede a vassoura vazia de decolar com tecla a pe. Assento
## amarrado: claim com preferred so ocupa AQUELE assento (P2 primeiro
## nao rouba o Assento 1). Override de testes passa pela mesma trava.

var _layout: Array[BroomSeatData] = []
var _seats: Array[Node] = []
var _override_enabled: bool = false
var _override_yaw: float = 0.0
var _override_turbo: bool = false
var _override_alt: float = 0.0
var _override_brake: bool = false


## Troca o layout (tamanho do grupo). Ocupantes alem do novo tamanho
## sao soltos; quem chama (Broom.set_group_size) avisa os magos.
func configure(layout: Array[BroomSeatData]) -> void:
	_layout = layout.duplicate()
	_seats.resize(_layout.size())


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
	for i: int in _seats.size():
		if _seats[i] == occupant:
			return i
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


func release(occupant: Node) -> void:
	for i: int in _seats.size():
		if _seats[i] == occupant:
			_seats[i] = null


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


func count() -> int:
	return occupants().size()


## Garante snapshot fresco dos ocupantes sem mago (dummy de teste com
## PlayerInput filho); mago de verdade ja amostrou na prioridade -10.
func refresh_inputs(delta: float) -> void:
	for occupant: Node in occupants():
		var input: PlayerInput = _occupant_input(occupant)
		if input != null:
			input.poll_if_stale(delta)


func set_input_override(yaw_axis: float, turbo: bool, alt_axis: float,
		brake: bool = false) -> void:
	_override_enabled = true
	_override_yaw = clampf(yaw_axis, -1.0, 1.0)
	_override_turbo = turbo
	_override_alt = clampf(alt_axis, -1.0, 1.0)
	_override_brake = brake


func clear_input_override() -> void:
	_override_enabled = false


func read_yaw_axis() -> float:
	if _override_enabled:
		return _override_yaw if _any_occupied_drives(&"yaw") else 0.0
	var input: PlayerInput = _input_for_axis(&"yaw")
	return input.seat_yaw_axis if input != null else 0.0


func read_alt_axis() -> float:
	if _override_enabled:
		return _override_alt if _any_occupied_drives(&"altitude") else 0.0
	var input: PlayerInput = _input_for_axis(&"altitude")
	return input.seat_alt_axis if input != null else 0.0


func read_turbo_requested() -> bool:
	if _override_enabled:
		return _override_turbo and _any_occupied_has_verb(&"turbo")
	var input: PlayerInput = _input_for_verb(&"turbo")
	return input != null and input.seat_turbo_held


func read_brake() -> bool:
	if _override_enabled:
		return _override_brake and _any_occupied_has_verb(&"brake")
	var input: PlayerInput = _input_for_verb(&"brake")
	return input != null and input.seat_brake_held


func _occupant_input(occupant: Node) -> PlayerInput:
	if occupant == null:
		return null
	return occupant.get_node_or_null(^"PlayerInput") as PlayerInput


func _input_for_axis(axis_name: StringName) -> PlayerInput:
	for i: int in _seats.size():
		if is_occupied(i) and _layout[i].drives_axis(axis_name):
			return _occupant_input(_seats[i])
	return null


func _input_for_verb(verb_name: StringName) -> PlayerInput:
	for i: int in _seats.size():
		if is_occupied(i) and _layout[i].has_verb(verb_name):
			return _occupant_input(_seats[i])
	return null


func _any_occupied_drives(axis_name: StringName) -> bool:
	for i: int in _seats.size():
		if is_occupied(i) and _layout[i].drives_axis(axis_name):
			return true
	return false


func _any_occupied_has_verb(verb_name: StringName) -> bool:
	for i: int in _seats.size():
		if is_occupied(i) and _layout[i].has_verb(verb_name):
			return true
	return false
