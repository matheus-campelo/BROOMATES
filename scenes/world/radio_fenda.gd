class_name RadioFenda
extends Node
## Rádio Fenda FM (GDD 1.2.1): what its boards say and what it announces on the way, which is
## how the group hears of tonight's modifiers, of half the raid being gone and of the last minute,
## second by second. Every computer works it out from what it already knows, and nothing of it travels.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- HubIsland > Radio, Route > Island > Radio (StaticBody3D in the group radios) > Visual
##       |  (Node3D), News (SignBoard)
##       |- RouteChoice
##       '- RadioFenda (Node, after all of them)

const RADIOS: StringName = &"radios"
const CLOSING_S: int = 60
const CLOSING: String = "Fechamento da loja em 60 segundos.\nA Sombra de Fenda iniciará a limpeza do piso."
## Once half of the raid is gone.
const HALFWAY: String = "Metade do expediente já passou.\nA tempestade não espera a fila do caixa."
## What is announced with that many seconds to the storm, from the first to the last.
const COUNTDOWN: Dictionary[int, String] = {
	CLOSING_S: CLOSING,
	30: "Fechamento em 30 segundos.\nLarguem o carrinho e corram para a vassoura.",
	10: "10 segundos.\nA A.R.C.A. não paga hora extra a fantasma.",
	0: "Loja fechada.\nA Sombra de Fenda está varrendo o piso.",
}
const DAILY: String = "Expedição Diária da A.R.C.A.: hoje a ilha\né a mesma para todos os estagiários."
## One for each night at home, in turn.
const AT_HOME: Array[String] = [
	"A A.R.C.A. não reembolsa perda\nde barba por ataque aviário.",
	"A loja fecha quando a tempestade\nchegar. A Guilda não busca ninguém.",
	"Cota não paga? A Guilda leva a vassoura.\nO F.I.E.S. Arcano continua com você.",
	"Achados e perdidos: um chapéu, três barbas\ne um estagiário. Retirar no guichê 2.",
	"Reprovado no exame de pilotagem?\nDivida a vassoura. A multa não se divide.",
]
## From one announcement to the next, so that nobody has to read two at once.
const APART_S: float = 6.0
const VOICE_AFTER_S: float = 0.7
## The game's own music, slow and off its pitch, from a small box that only sounds near it.
const MUZAK_REACH_M: float = 12.0
const MUZAK_DB: float = -14.0
const MUZAK_PITCH: float = 0.8
const MUZAK_DRIFT: float = 0.025
const DRIFT_HZ: float = 0.35
## How much further it drifts when the storm is here.
const STORM_DRIFT: float = 0.2

## How near the Arcane Storm is, from 0 to 1.
var storm: float = 0.0

## HALFWAY and then COUNTDOWN, by the seconds left.
var _marks: Dictionary[int, String] = {}
var _told: Array = []
## Since the first of the marks the boards are about the storm.
var _is_counting: bool = false
## The last mark announced tonight.
var _counted: int = -1
## Still to be announced, in this order.
var _waiting: Array[String] = []
var _announcing: Tween = null
var _muzak: Array[AudioStreamPlayer3D] = []
var _time_s: float = 0.0

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _routes: RouteChoice = $"../RouteChoice"
@onready var _route: Route = $"../Route"


func _ready() -> void:
	_marks[_route.data.half_raid_s()] = HALFWAY
	_marks.merge(COUNTDOWN)
	for radio: Node in get_tree().get_nodes_in_group(RADIOS):
		_muzak.append(_audio.music_on(radio.get_node(^"Visual") as Node3D, MUZAK_REACH_M))
		_muzak[-1].volume_db = MUZAK_DB
		_muzak[-1].play()
	_routes.tonight_changed.connect(_follow_route)
	_game.storm_timer_updated.connect(_follow_storm)
	_follow_route()


func _process(delta: float) -> void:
	_time_s += delta
	for player: AudioStreamPlayer3D in _muzak:
		player.pitch_scale = MUZAK_PITCH + (MUZAK_DRIFT + STORM_DRIFT * storm) * sin(TAU * DRIFT_HZ * _time_s)


func _follow_route() -> void:
	if _game.phase != GameManagerNode.EXPEDITION:
		_told = []
		_is_counting = false
		_counted = -1
		_waiting.clear()
		_announce()
		_show(DAILY if _game.daily > 0 else AT_HOME[_game.nights % AT_HOME.size()])
	elif _told != _routes.flown:
		_told = _routes.flown
		var words: Array = _told.map(func(modifier: RouteModifierData) -> String:
			return modifier.announcement)
		if not _is_counting:
			_show("\n".join(words.map(func(line: String) -> String: return tr(line))))
		_waiting.append_array(words)
		if _announcing == null or not _announcing.is_running():
			_announce()


## Whoever enters in the last minute finds the count on the board like everybody, but the
## announcements already made are gone. The host may tell somebody new the same second twice.
func _follow_storm(seconds_left: float) -> void:
	var whole: int = int(seconds_left)
	if _marks.has(whole) and whole != _counted:
		_counted = whole
		# A count that still waits behind another announcement is no longer true.
		_waiting.assign(_waiting.filter(func(words: String) -> bool:
			return not words in _marks.values()))
		_waiting.push_front(_marks[whole])
		_announce()
	var said: String = _said_by(whole)
	_is_counting = not said.is_empty()
	if _is_counting:
		_show(said)


## The last of the marks with that many seconds to the storm. Empty before the first.
func _said_by(seconds_left: int) -> String:
	var words: String = ""
	for mark: int in _marks:
		if seconds_left <= mark:
			words = _marks[mark]
	return words


func _show(words: String) -> void:
	for radio: Node in get_tree().get_nodes_in_group(RADIOS):
		(radio.get_node(^"News") as SignBoard).body = words


## The first of those that wait, over whatever is on, and then the others in turn.
func _announce() -> void:
	if _announcing != null:
		_announcing.kill()
	if _waiting.is_empty():
		return
	_announcing = create_tween()
	_announcing.tween_callback(func() -> void: _audio.announce(&"radio_chime", _waiting.pop_front()))
	_announcing.tween_interval(VOICE_AFTER_S)
	_announcing.tween_callback(_audio.play_ui.bind(&"radio_voice"))
	_announcing.tween_interval(APART_S - VOICE_AFTER_S)
	_announcing.tween_callback(_announce)
