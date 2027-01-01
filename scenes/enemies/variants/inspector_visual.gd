class_name InspectorVisual
extends EnemyVisual
## The inspector walks with the clipboard before it, leans into a chase, and raises the stamp
## over its head to bring it down.

const STEP_RAD_PER_M: float = 3.2
const STRIDE_RAD: float = 0.6
## Below this speed it stands.
const STANDS_MPS: float = 0.2
## How long the arm stays down after a stamp.
const DOWN_S: float = 0.35

var _down_s: float = 0.0


func _ready() -> void:
	super()
	var was: Array[BaseEnemy.State] = [_enemy.state]
	_enemy.state_changed.connect(func(state: BaseEnemy.State) -> void:
		if was[0] == BaseEnemy.State.ATTACK and state != BaseEnemy.State.STUNNED:
			_down_s = DOWN_S
		was[0] = state)


func _pose(delta: float) -> void:
	_down_s -= delta
	_phase += _pace() * STEP_RAD_PER_M * delta
	var stride: float = STRIDE_RAD * sin(_phase) if _pace() > STANDS_MPS else 0.0
	var is_after_them: bool = _enemy.state in [BaseEnemy.State.CHASE, BaseEnemy.State.ATTACK]
	_leg(&"l", stride, delta)
	_leg(&"r", -stride, delta)
	_bend(&"spine", Vector3(-0.3 if is_after_them or _down_s > 0.0 else 0.0, 0.0, 0.0), delta)
	_bend(&"arm_l_upper", Vector3(0.1, 0.0, 0.0), delta)
	_bend(&"arm_l_lower", Vector3(0.25, 0.0, 0.0), delta)
	_bend(&"head", Vector3(-0.35 * float(not is_after_them) * float(_pace() <= STANDS_MPS),
			0.35 * sin(_state_s * 1.3) * float(not is_after_them), 0.0), delta)
	if _enemy.state == BaseEnemy.State.ATTACK:
		_stamp_arm(2.0, 0.0, delta)
	elif _down_s > 0.0:
		_stamp_arm(0.1, -0.8, delta)
	else:
		_stamp_arm(0.7 if is_after_them else -stride * 0.5, 0.0, delta)


func _leg(side: String, swing: float, delta: float) -> void:
	_bend(StringName("leg_%s_upper" % side), Vector3(swing, 0.0, 0.0), delta) # untranslated: bone name
	_bend(StringName("leg_%s_lower" % side), Vector3(-maxf(-swing, 0.0) * 1.2, 0.0, 0.0), delta) # untranslated: bone name


func _stamp_arm(up: float, elbow: float, delta: float) -> void:
	_bend(&"arm_r_upper", Vector3(up, 0.0, 0.0), delta)
	_bend(&"arm_r_lower", Vector3(elbow, 0.0, 0.0), delta)
