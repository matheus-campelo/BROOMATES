class_name RouteChoice
extends Node
## Which of three routes the group flies tonight (GDD 2.1 and 4.2, CONTRACTS 7.11). The
## host draws them, any player picks at the Star Map until the broom leaves, and the same
## choice is on every computer. Only one number and the pick travel. From the moment the
## broom leaves until the next night, that route is what the night is like.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- WizardCrew
##       |- HubIsland (Haven) > Office > StarMap
##       '- RouteChoice (Node, after all of them)

## Look at tonight again. On every computer, and sometimes with nothing new in it.
signal tonight_changed

const ROUTES: int = 3
const LIGHT: int = 1
const HEAVY: int = 2
## Not the gale: until it blows, no route may promise it (docs/PROGRESS.md, M3.4b).
const MODIFIERS: Array[RouteModifierData] = [
	preload("res://data/modifiers/pigeon_flocks.tres"),
	preload("res://data/modifiers/fragile_loot.tres"),
	preload("res://data/modifiers/blackout.tres"),
	preload("res://data/modifiers/extra_inspectors.tres"),
	preload("res://data/modifiers/open_cold_room.tres"),
]

## All that the route does to this raid; nothing while the group is still home.
var tonight: RouteModifierData = RouteModifierData.new()

var _draw: int = 0
## The least risk, until somebody wants more.
var _picked: int = 0

@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _crew: WizardCrew = $"../WizardCrew"
@onready var _map: StarMap = $"../HubIsland/Office/StarMap"


func _ready() -> void:
	_map.point.used.connect(func(_wizard: WizardPlayer) -> void:
		request_route.rpc_id(NetworkManagerNode.HOST_ID))
	_game.phase_changed.connect(_show.unbind(1))
	if multiplayer.is_server():
		_crew.guest_entered.connect(func(guest: int) -> void:
			share_route.rpc_id(guest, _draw, _picked))
		_game.night_started.connect(_roll.unbind(2))
		_roll()
	_show()


## Any player to the host: the next route, or the first one after the last.
@rpc("any_peer", "call_local", "reliable")
func request_route() -> void:
	if (multiplayer.is_server() and _game.phase == GameManagerNode.PREPARATION
			and _map.point.is_used_by(_crew.wizard_of(multiplayer.get_remote_sender_id()),
			RescueSync.LATE_M)):
		_tell(_draw, (_picked + 1) % ROUTES)


## Host to guest: tonight's draw and the route picked. The cycle, which also counts in
## the draw, is already there: GameManager tells it first.
@rpc("authority", "call_remote", "reliable")
func share_route(draw: int, picked: int) -> void:
	_draw = draw
	_picked = picked
	_show()


## The modifiers of each route, from the least risk to the most, none of them on two
## routes: the same on every computer for the same draw and cycle.
static func routes_of(draw: int, cycle: int) -> Array[Array]:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = draw
	var light: Array[RouteModifierData] = _two_of(LIGHT, cycle, dice)
	var heavy: Array[RouteModifierData] = _two_of(HEAVY, cycle, dice)
	return [[light[0]], [heavy[0]], [light[1], heavy[1]]]


static func _two_of(risk: int, cycle: int, dice: RandomNumberGenerator) -> Array[RouteModifierData]:
	var offered: Array[RouteModifierData] = MODIFIERS.filter(
			func(modifier: RouteModifierData) -> bool:
				return modifier.risk == risk and modifier.tier_min <= cycle)
	var first: RouteModifierData = offered.pop_at(dice.randi_range(0, offered.size() - 1))
	return [first, offered[dice.randi_range(0, offered.size() - 1)]]


func _roll() -> void:
	_tell(randi(), 0)


func _tell(draw: int, picked: int) -> void:
	for guest: int in _crew.get_guests():
		share_route.rpc_id(guest, draw, picked)
	share_route(draw, picked)


func _show() -> void:
	var routes: Array[Array] = routes_of(_draw, _game.cycle)
	var is_open: bool = _game.phase == GameManagerNode.PREPARATION
	_map.show_routes(routes, _picked, is_open)
	tonight = RouteModifierData.joined([] if is_open else routes[_picked])
	tonight_changed.emit()
