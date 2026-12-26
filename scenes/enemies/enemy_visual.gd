@abstract
class_name EnemyVisual
extends Node3D
## How the model of a variant moves. No model of an enemy has animations: the pose comes from
## what every computer knows of it, its state and its speed. Its pieces are drawn as one
## (MeshMerge).
##
## Tree: BaseEnemy > Visual (this) > the model > ... > Skeleton3D > MeshInstance3D

## From farther it is a few pixels, and costs a draw call and one in each shadow.
const SHOW_M: float = 60.0
## 1/s: how fast a bone gets to where the pose has it.
const EASE: float = 14.0
const LYING_RAD: float = 1.35

var _state_s: float = 0.0
## Goes on with the steps, or with the beats of the wings.
var _phase: float = 0.0

@onready var _enemy: BaseEnemy = get_parent() as BaseEnemy
@onready var _skeleton: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _ready() -> void:
	MeshMerge.merge_bent(_skeleton, SHOW_M)
	_enemy.state_changed.connect(func(_state: BaseEnemy.State) -> void: _state_s = 0.0)


func _process(delta: float) -> void:
	_state_s += delta
	var is_down: bool = _enemy.state == BaseEnemy.State.STUNNED
	rotation.x = lerp_angle(rotation.x, LYING_RAD if is_down else 0.0, _share(delta))
	_pose(delta)


@abstract func _pose(delta: float) -> void


## Along the ground, in m/s.
func _pace() -> float:
	return Vector2(_enemy.velocity.x, _enemy.velocity.z).length()


## The angles are about the axes of the model as it stands, X to its right and -Z ahead, and
## not about the bone's own, which point along each bone.
func _bend(bone: StringName, angles: Vector3, delta: float) -> void:
	var index: int = _skeleton.find_bone(bone)
	var above: int = _skeleton.get_bone_parent(index)
	var frame: Quaternion = Quaternion.IDENTITY if above < 0 \
			else _skeleton.get_bone_global_rest(above).basis.get_rotation_quaternion()
	var rest: Quaternion = _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
	var there: Quaternion = frame.inverse() * Quaternion.from_euler(angles) * frame * rest
	_skeleton.set_bone_pose_rotation(index,
			_skeleton.get_bone_pose_rotation(index).slerp(there, _share(delta)))


static func _share(delta: float) -> float:
	return 1.0 - exp(-EASE * delta)
