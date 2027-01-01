class_name Shutter
extends AnimatableBody3D
## The leaf of a door that goes up into the wall and comes back down, with the rattle of a
## steel one. What calls it up is the door's to know, and each computer moves its own.
##
## Tree: Shutter (AnimatableBody3D) > CollisionShape3D and whatever is seen of it

const SPEED: float = 2.4

@export var open_m: float = 0.0

var _goal_m: float = 0.0

@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	# With it a door put somewhere else would leave its solid leaf where it was.
	sync_to_physics = false


## One physics tick.
func move(is_called_up: bool, delta: float) -> void:
	var goal_m: float = open_m if is_called_up else 0.0
	if goal_m != _goal_m:
		_goal_m = goal_m
		_audio.play_at(&"shutter", global_position + Vector3.UP * 2.0)
	position.y = move_toward(position.y, goal_m, SPEED * delta)


func is_up() -> bool:
	return is_equal_approx(position.y, open_m)


func is_shut() -> bool:
	return is_zero_approx(position.y)
