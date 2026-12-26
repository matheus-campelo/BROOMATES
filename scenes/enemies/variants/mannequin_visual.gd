class_name MannequinVisual
extends EnemyVisual
## The mannequin bends only as it moves, one dry plastic step after the other, so whoever turns
## around finds it halfway through one. Its joints click into place, with no easing: it would
## go on moving under their eyes.

const STEP_M: float = 0.85
## Each limb jumps to the next step in this share of it, and waits there for the rest.
const SNAP_SHARE: float = 0.35
## Below this speed it stands.
const STANDS_MPS: float = 0.05
## How many steps it takes to have the arms up, or down again.
const REACH_AFTER: float = 3.5
## In degrees. The first is how it stood in the shop window.
const SHOP: Dictionary[StringName, Vector3] = {&"arm_l_upper": Vector3(-12.0, 0.0, 28.0),
		&"arm_l_lower": Vector3(35.0, 0.0, -48.0), &"arm_r_upper": Vector3(38.0, 0.0, -10.0),
		&"head": Vector3(0.0, 24.0, 6.0), &"spine": Vector3(0.0, -8.0, 0.0)}
const ARM_SWING: float = 26.0
const LEG_SWING: float = 34.0
const KNEE_BEND: float = 38.0
const ARMS_UP: float = 62.0
const ARMS_GRAB: float = 88.0
const LEAN: float = 9.0
const HEAD_TILT: float = 26.0

## From 0, with the arms down, to 1 with both of them out for somebody.
var _reach: float = 0.0

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	super()
	for bone: StringName in SHOP:
		_click(bone, SHOP[bone])
	_enemy.state_changed.connect(func(state: BaseEnemy.State) -> void:
		if state == BaseEnemy.State.ATTACK:
			_reach = 1.0
			_stand(ARMS_GRAB)
			_audio.play_at(&"mannequin_grab", _enemy.global_position))


func _pose(delta: float) -> void:
	if _pace() < STANDS_MPS or _enemy.state == BaseEnemy.State.STUNNED:
		return
	var steps: float = _pace() * delta / STEP_M
	_reach = move_toward(_reach, float(_enemy.state == BaseEnemy.State.CHASE), steps / REACH_AFTER)
	if floori(_phase + steps) != floori(_phase):
		_audio.play_at(&"mannequin_step", _enemy.global_position)
	_phase += steps
	_stand(ARMS_UP)


func _stand(arms_out: float) -> void:
	var step: int = floori(_phase)
	var share: float = smoothstep(0.0, SNAP_SHARE, _phase - step)
	var side: float = 1.0 if step % 2 == 0 else -1.0
	var swing: float = lerpf(-side, side, share)
	var arms: float = lerpf(0.0, arms_out, _reach)
	var arm_swing: float = ARM_SWING * (1.0 - _reach)
	_click(&"leg_l_upper", Vector3(LEG_SWING * swing, 0.0, 0.0))
	_click(&"leg_r_upper", Vector3(-LEG_SWING * swing, 0.0, 0.0))
	_click(&"leg_l_lower", Vector3(-KNEE_BEND * maxf(-swing, 0.0), 0.0, 0.0))
	_click(&"leg_r_lower", Vector3(-KNEE_BEND * maxf(swing, 0.0), 0.0, 0.0))
	_click(&"arm_l_upper", Vector3(arms - arm_swing * swing, 0.0, 6.0 * _reach))
	_click(&"arm_r_upper", Vector3(arms + arm_swing * swing, 0.0, -6.0 * _reach))
	_click(&"arm_l_lower", Vector3.ZERO)
	_click(&"arm_r_lower", Vector3.ZERO)
	_click(&"spine", Vector3(-LEAN, 10.0 * swing, 0.0))
	# The head hangs to another side at each step, the same one on every computer.
	_click(&"head", Vector3(LEAN, 0.0, HEAD_TILT * lerpf(sin((step - 1) * 2.4), sin(step * 2.4), share)))


## In degrees, and there at once.
func _click(bone: StringName, degrees: Vector3) -> void:
	_bend(bone, degrees * (PI / 180.0), INF)
