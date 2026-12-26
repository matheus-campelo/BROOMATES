class_name PigeonVisual
extends EnemyVisual
## The pigeon walks with its wings folded and its head nodding, and flies with its feet drawn
## up, flapping faster the faster it goes.

const STEP_RAD_PER_M: float = 5.0
const FLAP_RAD_PER_S: float = 13.0
const DIVE_FLAP: float = 1.6
const FLAP_RAD: float = 0.75
const FOLD_RAD: float = 1.45


func _pose(delta: float) -> void:
	match _enemy.state:
		BaseEnemy.State.IDLE:
			_stand(delta)
		BaseEnemy.State.STUNNED:
			_wings(0.3 + 0.2 * sin(_state_s * 20.0), 0.0, delta)
			_legs(0.6 * sin(_state_s * 14.0), delta)
		BaseEnemy.State.ATTACK when _enemy.velocity.length() < PigeonClaws.SITS_MPS:
			_stand(delta)
		_:
			_fly(delta)


func _stand(delta: float) -> void:
	_phase += _pace() * STEP_RAD_PER_M * delta
	_wings(0.25, FOLD_RAD, delta)
	_legs(0.5 * sin(_phase) if _pace() > 0.2 else 0.0, delta)
	var peck: float = maxf(sin(_state_s * 2.6), 0.0)
	_bend(&"chest", Vector3.ZERO, delta)
	_bend(&"neck", Vector3(-0.5 * peck * peck, 0.0, 0.0), delta)
	_bend(&"head", Vector3(0.0, 0.5 * sin(_state_s * 1.7), 0.0), delta)


func _fly(delta: float) -> void:
	var is_diving: bool = _enemy.state == BaseEnemy.State.CHASE
	_phase += FLAP_RAD_PER_S * (DIVE_FLAP if is_diving else 1.0) * delta
	_wings(FLAP_RAD * sin(_phase), 0.0, delta)
	_bend(&"chest", Vector3(-0.45 if is_diving else -0.25, 0.0, 0.0), delta)
	_bend(&"neck", Vector3(0.2, 0.0, 0.0), delta)
	_bend(&"head", Vector3.ZERO, delta)
	for leg: StringName in [&"leg_l", &"leg_r"]:
		_bend(leg, Vector3(0.5 if is_diving else -1.1, 0.0, 0.0), delta)


## Down by so much, and folded back along the body.
func _wings(down: float, folded: float, delta: float) -> void:
	_bend(&"wing_l_1", Vector3(0.0, folded, down), delta)
	_bend(&"wing_r_1", Vector3(0.0, -folded, -down), delta)
	_bend(&"wing_l_2", Vector3(0.0, 0.0, down * 0.6), delta)
	_bend(&"wing_r_2", Vector3(0.0, 0.0, -down * 0.6), delta)


func _legs(swing: float, delta: float) -> void:
	_bend(&"leg_l", Vector3(swing, 0.0, 0.0), delta)
	_bend(&"leg_r", Vector3(-swing, 0.0, 0.0), delta)
