class_name PowerDoor
extends Node3D
## The shutter of a shop without electricity: a running generator nearby rolls it up, and
## it comes down when the power goes, but never on a wizard or with one inside. What it
## does follows from where everybody already is, so each computer works it out alone and
## nothing about it travels.
##
## Tree: PowerDoor (Node3D, power_door.tscn; its front is +Z)
##       |- Shutter (AnimatableBody3D, layer world_static > CollisionShape3D, meshes, Note)
##       |- Panel (Node3D > meshes, Bulb), Walls (StaticBody3D)
##       '- LockedSpot (Marker3D, group locked_spots)

const REACH_M: float = 8.0
const OPEN_M: float = 3.3
const SPEED: float = 2.4

@export var bulb_on: Material
## Under the shutter and everything behind it, from here.
@export var inside: AABB

var _goal_m: float = 0.0

@onready var _shutter: AnimatableBody3D = $Shutter
@onready var _bulb: MeshInstance3D = $Panel/Bulb
@onready var _audio: AudioManagerNode = get_node(^"/root/AudioManager")


func _ready() -> void:
	MeshMerge.merge(self, [_shutter, _bulb])
	MeshMerge.merge(_shutter)


func _physics_process(delta: float) -> void:
	var is_powered: bool = get_tree().get_nodes_in_group(GeneratorMotor.RUNNING).any(
			func(motor: Node) -> bool:
				return global_position.distance_to((motor as Node3D).global_position) <= REACH_M)
	_bulb.material_override = bulb_on if is_powered else null
	var goal_m: float = OPEN_M if is_powered or _is_anybody_inside() else 0.0
	if goal_m != _goal_m:
		_goal_m = goal_m
		_audio.play_at(&"shutter", global_position + Vector3.UP * 2.0)
	_shutter.position.y = move_toward(_shutter.position.y, goal_m, SPEED * delta)


func is_open() -> bool:
	return _shutter.position.y >= OPEN_M


func _is_anybody_inside() -> bool:
	return get_tree().get_nodes_in_group(&"players").any(func(wizard: Node) -> bool:
		return inside.has_point(to_local((wizard as Node3D).global_position)))
