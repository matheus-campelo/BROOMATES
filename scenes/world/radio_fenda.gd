class_name RadioFenda
extends Node
## Rádio Fenda FM (GDD 1.2.1): what its boards say and what it announces on the way, which is
## how the group hears of tonight's modifiers and of the closing time. Every computer works it
## out from what it already knows, and nothing of it travels.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- HubIsland > Radio, Route > Island > Radio (StaticBody3D in the group radios) > Visual
##       |  (Node3D), News (Label3D)
##       |- RouteChoice
##       '- RadioFenda (Node, after all of them)

const RADIOS: StringName = &"radios"
const CLOSING_S: int = 60
const CLOSING: String = "Fechamento da loja em 60 segundos.\nA Sombra de Fenda iniciará a limpeza do piso."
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

var _told: Array = []
var _is_closing: bool = false
var _announcing: Tween = null
var _muzak: Array[AudioStreamPlayer3D] = []
var _time_s: float = 0.0

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _routes: RouteChoice = $"../RouteChoice"


func _ready() -> void:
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
		player.pitch_scale = MUZAK_PITCH + MUZAK_DRIFT * sin(TAU * DRIFT_HZ * _time_s)


func _follow_route() -> void:
	if _game.phase != GameManagerNode.EXPEDITION:
		_told = []
		_is_closing = false
		_show(DAILY if _game.daily > 0 else AT_HOME[_game.nights % AT_HOME.size()])
	elif _told != _routes.flown:
		_told = _routes.flown
		var words: Array = _told.map(func(modifier: RouteModifierData) -> String:
			return modifier.announcement)
		if not _is_closing:
			_show("\n".join(words))
		_announce(words)


## Whoever enters in the last minute finds the closing on the board like everybody, but the 60
## seconds of the announcement are gone.
func _follow_storm(seconds_left: float) -> void:
	_is_closing = seconds_left <= CLOSING_S
	if _is_closing:
		_show(CLOSING)
	if int(seconds_left) == CLOSING_S:
		_announce([CLOSING])


func _show(words: String) -> void:
	for radio: Node in get_tree().get_nodes_in_group(RADIOS):
		(radio.get_node(^"News") as Label3D).text = words


func _announce(all: Array) -> void:
	if _announcing != null:
		_announcing.kill()
	_announcing = create_tween()
	for words: String in all:
		_announcing.tween_callback(_audio.announce.bind(&"radio_chime", words))
		_announcing.tween_interval(VOICE_AFTER_S)
		_announcing.tween_callback(_audio.play_ui.bind(&"radio_voice"))
		_announcing.tween_interval(APART_S - VOICE_AFTER_S)
