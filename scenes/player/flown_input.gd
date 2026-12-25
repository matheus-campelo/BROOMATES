class_name FlownInput
extends InputSnapshot
## What another player does with the broom, as their computer tells the host.
##
## Tree: RemoteWizard > PlayerInput (this)

## Without news for this long, the player let go of everything.
const SILENCE_SEC: float = 0.5

var _tick: int = -1
var _left: float = 0.0


## Whoever comes back does it in another run of the game, which counts ticks from zero.
func start_over() -> void:
	_tick = -1


func fly(tick: int, axes: Vector2, turbo: bool, brake: bool) -> void:
	if tick <= _tick or not axes.is_finite():
		return
	_tick = tick
	_left = SILENCE_SEC
	_hold(axes.clampf(-1.0, 1.0), turbo, brake)


func let_go_in_silence(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_hold(Vector2.ZERO, false, false)


func _hold(axes: Vector2, turbo: bool, brake: bool) -> void:
	seat_yaw_axis = axes.x
	seat_alt_axis = axes.y
	seat_turbo_held = turbo
	seat_brake_held = brake
