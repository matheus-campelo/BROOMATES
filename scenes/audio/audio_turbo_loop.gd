class_name AudioTurboLoop
extends RefCounted
## The turbo's wind, coming from the broom itself. Volume and pitch follow the broom's
## speed, never the charge it has left, so a turbo pressed against a wall stays quiet.
##
## Tree: Broom > TurboLoop (AudioStreamPlayer3D)

const FADE_PER_SEC: float = 2.5
const SILENT: float = 0.01

var _broom: Broom
var _player: AudioStreamPlayer3D
var _full_db: float
var _level: float = 0.0


func _init(broom: Broom, audio: AudioManagerNode) -> void:
	_broom = broom
	_player = audio.player_on(&"turbo_loop", broom)
	_player.name = "TurboLoop"
	_full_db = _player.volume_db


## From 0 at cruise speed to 1 at the broom's fastest, as VfxDirector shows it.
func speed_ratio() -> float:
	return VfxDirector.speed_ratio_for(_broom.linear_velocity.length(), _broom.data.max_speed)


func advance(delta: float) -> void:
	var ratio: float = speed_ratio()
	_level = move_toward(_level, ratio if _broom.is_turbo_active() else 0.0, delta * FADE_PER_SEC)
	if _level <= SILENT:
		_player.stop()
		return
	_player.volume_db = _full_db + linear_to_db(_level)
	_player.pitch_scale = 0.82 + 0.55 * ratio
	if not _player.playing:
		_player.play()
