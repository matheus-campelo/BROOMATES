class_name GameManagerNode
extends Node
## Which night it is and what the group is doing in it (GDD 2.1 and 2.2, CONTRACTS 5.3).
## Only the host runs this; whoever calls has already checked who asked.

signal phase_changed(new_phase: StringName)
signal night_started(cycle: int, night: int)

const NIGHTS_PER_CYCLE: int = 3

## On the home island, before leaving.
const PREPARATION: StringName = &"preparation"
## From leaving the home island until landing back on it.
const EXPEDITION: StringName = &"expedition"
## Back home, selling what came along.
const SETTLEMENT: StringName = &"settlement"

var cycle: int = 1
var night: int = 1
var phase: StringName = PREPARATION

## Beside this node, not under /root: the checks run several games in one process.
@onready var _net: NetworkManagerNode = get_node(^"../NetworkManager")
@onready var _economy: EconomyManagerNode = get_node(^"../EconomyManager")


func _ready() -> void:
	_net.peer_connected_game.connect(_fit_quota.unbind(1))
	_net.peer_disconnected_game.connect(_fit_quota.unbind(1))
	_net.match_started.connect(_on_match_started)
	_fit_quota()


## Whatever was going on, the group is home and this night is ahead of it.
func start_night(new_cycle: int, new_night: int) -> void:
	cycle = new_cycle
	night = new_night
	_economy.cycle = cycle
	_set_phase(PREPARATION)
	_fit_quota()
	night_started.emit(cycle, night)


## Each step of the night answers false out of its turn: two players may ask at once.
func depart() -> bool:
	return _go(PREPARATION, EXPEDITION)


func come_home() -> bool:
	return _go(EXPEDITION, SETTLEMENT)


func end_night() -> bool:
	if phase != SETTLEMENT:
		return false
	_net.free_kept_slots()
	if night < NIGHTS_PER_CYCLE:
		start_night(cycle, night + 1)
	elif _economy.close_cycle():
		start_night(cycle + 1, 1)
	else:
		start_night(1, 1)
	return true


## A match may have ended in the middle of a night: the next one starts it over.
func _on_match_started() -> void:
	if multiplayer.is_server():
		start_night(cycle, night)


## The quota follows the group until it leaves for the first night, then stays.
func _fit_quota() -> void:
	if multiplayer.is_server() and night == 1 and phase == PREPARATION:
		_economy.set_quota_for(range(NetworkManagerNode.MAX_PLAYERS).filter(
				func(slot: int) -> bool: return _net.peer_at(slot) != 0).size())


func _go(from: StringName, to: StringName) -> bool:
	if phase != from:
		return false
	_set_phase(to)
	return true


func _set_phase(new_phase: StringName) -> void:
	phase = new_phase
	phase_changed.emit(phase)
