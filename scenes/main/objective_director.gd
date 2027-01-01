class_name ObjectiveDirector
extends Node3D
## Entrega da Guilda (Onda 3): objetivo com stakes do greybox. Decolar
## com tripulação larga o relógio; anéis na ordem valem pontos + tempo,
## fora de ordem valem menos; carga no cesto pontua enquanto estiver
## lá; pouso duro desconta e derrama a carga; fechar é ancorar de volta
## com os 3 anéis — aí o tempo restante vira bônus no contador final.
## Sem tempo não é game over: termina sem bônus (falha cômica, não muro).
##
## Árvore: GreyboxArena > ObjectiveDirector (este, data .tres) ao lado
## de TestRings/RingSequence (visual) e RingCounter (Label3D, contador
## final diegético). Escuta GreyboxArena.ring_passed e sinais da Broom
## (anchor_released/engaged, hard_landing, cargo_changed); apresenta no
## RingCounter + HUD do P1 (set_objective). Tuning: GuildTrialData.

signal objective_started
signal objective_finished(final_score: int)
signal objective_time_up
signal score_changed(score: int)

enum State { IDLE, RUNNING, TIME_UP, FINISHED }

@export var data: GuildTrialData

var _state: State = State.IDLE
var _time_left: float = 0.0
var _ring_score: int = 0
var _penalty: int = 0
var _passed: Dictionary = {}
var _final_score: int = 0
var _last_shown_second: int = -1
var _arena: GreyboxArena = null
var _broom: Broom = null
var _hud: Node = null

@onready var _counter: Label3D = get_parent().get_node_or_null(
		^"RingCounter") as Label3D


func _ready() -> void:
	if data == null:
		data = GuildTrialData.new()
	_arena = get_parent() as GreyboxArena
	_bind.call_deferred()


func _bind() -> void:
	var world: Node = get_parent().get_parent()
	if world != null:
		_broom = world.get_node_or_null(^"Broom") as Broom
		var p1: Node = world.get_node_or_null(^"WizardPlayer")
		if p1 != null:
			_hud = p1.get_node_or_null(^"PlayerHud")
	if _arena != null:
		_arena.ring_passed.connect(_on_ring_passed)
	if _broom != null:
		_broom.anchor_released.connect(_on_anchor_released)
		_broom.anchor_engaged.connect(_on_anchor_engaged)
		_broom.hard_landing.connect(_on_hard_landing)
		_broom.cargo_changed.connect(_on_cargo_changed)
	_refresh(true)


## Relogio no tick fisico: deterministico headless e com o jogo pausado.
func _physics_process(delta: float) -> void:
	if _state != State.RUNNING:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	if _time_left <= 0.0:
		_state = State.TIME_UP
		objective_time_up.emit()
		_refresh(true)
	elif int(ceil(_time_left)) != _last_shown_second:
		_refresh(false)


## Placar ao vivo: anéis + carga no cesto − penalidades (bônus de tempo
## só entra no fechamento). Nunca negativo.
func get_score() -> int:
	if _state == State.FINISHED:
		return _final_score
	var cargo: int = _broom.get_cargo_score() if _broom != null else 0
	return maxi(_ring_score + cargo - _penalty, 0)


func get_state() -> State:
	return _state


func get_time_left() -> float:
	return _time_left


func get_rings_passed() -> int:
	return _passed.size()


func get_final_score() -> int:
	return _final_score


## Nova corrida do zero (decolagem após fechar também chama).
func reset_run() -> void:
	_state = State.IDLE
	_time_left = data.time_limit_s
	_ring_score = 0
	_penalty = 0
	_passed.clear()
	_final_score = 0
	if _arena != null:
		_arena.reset_rings()
	var sequence: Node = get_parent().get_node_or_null(^"TestRings")
	if sequence != null and sequence.has_method(&"reset"):
		sequence.call(&"reset")
	_refresh(true)


func _on_anchor_released() -> void:
	if _broom == null or _broom.get_crew_count() == 0:
		return
	if _state == State.FINISHED:
		reset_run()
	if _state != State.IDLE:
		return
	_state = State.RUNNING
	_time_left = data.time_limit_s
	objective_started.emit()
	_refresh(true)


func _on_ring_passed(ring_index: int, _body: Node3D) -> void:
	if _state != State.RUNNING and _state != State.TIME_UP:
		return
	if _passed.has(ring_index):
		return
	var in_order: bool = ring_index == _next_ring_index()
	_passed[ring_index] = true
	if in_order:
		_ring_score += data.ring_points
		if _state == State.RUNNING:
			_time_left += data.ring_time_bonus_s
	else:
		_ring_score += data.ring_out_of_order_points
	score_changed.emit(get_score())
	_refresh(true)


func _on_anchor_engaged() -> void:
	if _state != State.RUNNING and _state != State.TIME_UP:
		return
	if _arena == null or _passed.size() < _arena.get_ring_count():
		return
	var time_bonus: int = int(_time_left) * data.time_bonus_points_per_s \
			if _state == State.RUNNING else 0
	_final_score = get_score() + time_bonus
	_state = State.FINISHED
	objective_finished.emit(_final_score)
	score_changed.emit(_final_score)
	_refresh(true)


func _on_hard_landing(_descent_speed: float) -> void:
	if _state == State.RUNNING or _state == State.TIME_UP:
		_penalty += data.hard_landing_penalty
		score_changed.emit(get_score())
		_refresh(true)


func _on_cargo_changed(_kg: float) -> void:
	if _state == State.RUNNING or _state == State.TIME_UP:
		score_changed.emit(get_score())
		_refresh(true)


func _next_ring_index() -> int:
	var total: int = _arena.get_ring_count() if _arena != null else 3
	for index: int in total:
		if not _passed.has(index):
			return index
	return -1


func _refresh(force: bool) -> void:
	_last_shown_second = int(ceil(_time_left))
	var total: int = _arena.get_ring_count() if _arena != null else 3
	var cargo: int = _broom.get_cargo_score() if _broom != null else 0
	var text: String = ""
	var urgent: bool = false
	match _state:
		State.IDLE:
			text = tr("ENTREGA: %d anéis em %ds · carga no cesto pontua") % [
				total, int(data.time_limit_s)]
		State.RUNNING:
			urgent = _time_left <= 10.0
			text = tr("ENTREGA %s · ANÉIS %d/%d · %d pts") % [
				_format_time(_time_left), _passed.size(), total, get_score()]
			if cargo > 0:
				text += tr(" (carga +%d)") % cargo
		State.TIME_UP:
			urgent = true
			text = tr("TEMPO ESGOTADO · ANÉIS %d/%d · %d pts — pouse p/ fechar") % [
				_passed.size(), total, get_score()]
		State.FINISHED:
			text = tr("ENTREGA COMPLETA! %d pts\nanéis %d · carga +%d · penalidade −%d") % [
				_final_score, _ring_score, cargo, _penalty]
	if _counter != null:
		_counter.text = text
		_counter.modulate = Color(1.0, 0.45, 0.35) if urgent \
				else Color(1.0, 0.98, 0.9)
	if _hud != null and _hud.has_method(&"set_objective"):
		_hud.call(&"set_objective", text.replace("\n", " · "), urgent)


func _format_time(seconds: float) -> String:
	var whole: int = int(ceil(seconds))
	return "%d:%02d" % [whole / 60, whole % 60]
