class_name StormBuildUp
extends Node
## The night tells that the Arcane Storm is near (issue 84): in the last seconds of the raid,
## RouteData.storm_build_s of them, the light of the island goes, the ambience turns into a
## tense hum and the radios lose their tune. It lasts until the group is home. Every computer
## works it out from the clock that the host tells to all of them.
##
## Tree: OnlineWorld (online_world.tscn)
##       |- Route, MarketLight, RadioFenda
##       '- StormBuildUp (Node, after all of them)

## Of the storm's clock. It runs here too between one second told and the next, or the light
## would go in steps.
var _left_s: float = INF

@onready var _game: GameManagerNode = get_node(^"/root/GameManager")
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")
@onready var _route: Route = $"../Route"
@onready var _light: MarketLight = $"../MarketLight"
@onready var _radio: RadioFenda = $"../RadioFenda"


func _ready() -> void:
	_game.storm_timer_updated.connect(func(seconds_left: float) -> void: _left_s = seconds_left)
	_game.phase_changed.connect(func(_phase: StringName) -> void: _left_s = INF)


func _process(delta: float) -> void:
	_left_s = maxf(_left_s - delta, 0.0)
	var level: float = _route.data.storm_level(_left_s)
	_light.storm = level * _route.data.storm_darkness
	_radio.storm = level
	_audio.set_storm(level)


func _exit_tree() -> void:
	_audio.set_storm(0.0)
