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
## In degrees.
const ARMS_UP: float = 62.0
const ARMS_GRAB: float = 88.0
## How far an ankle turns to lay the foot flat.
const ANKLE: float = 48.0
const LEGS: Dictionary[StringName, Array] = {&"foot_l": [&"leg_l_upper", &"leg_l_lower"],
		&"foot_r": [&"leg_r_upper", &"leg_r_lower"]}
## Under the heel and under the toes, in the model as it stands, from the foot's own bone.
const SOLE: Array[Vector3] = [Vector3(0.0, -0.035, 0.05), Vector3(0.0, -0.035, -0.17)]

## From 0, with the arms down, to 1 with both of them out for somebody.
var _reach: float = 0.0

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	super()
	_take(MannequinPoses.SHOP)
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
	_take(MannequinPoses.at(step, smoothstep(0.0, SNAP_SHARE, _phase - step), _reach, arms_out))


func _take(pose: Dictionary[StringName, Vector3]) -> void:
	for bone: StringName in pose:
		_click(bone, pose[bone])
	var lowest_m: float = INF
	for foot: StringName in LEGS:
		var leg: Vector3 = pose.get(LEGS[foot][0], Vector3.ZERO) + pose.get(LEGS[foot][1], Vector3.ZERO)
		_click(foot, Vector3(clampf(-leg.x, -ANKLE, ANKLE), 0.0, 0.0))
		var bone: int = _skeleton.find_bone(foot)
		var rest: Transform3D = _skeleton.get_bone_global_rest(bone)
		for under: Vector3 in SOLE:
			var point: Vector3 = rest.affine_inverse() * (rest.origin + under)
			lowest_m = minf(lowest_m, (_skeleton.get_bone_global_pose(bone) * point).y)
	# A bent leg is shorter, and it would hang in the air over the other one.
	_skeleton.position.y = -lowest_m


## In degrees, and there at once.
func _click(bone: StringName, degrees: Vector3) -> void:
	_bend(bone, degrees * (PI / 180.0), INF)
