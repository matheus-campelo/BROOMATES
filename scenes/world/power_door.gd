class_name PowerDoor
extends Node3D
## The shutter of a shop without electricity: a running generator nearby rolls it up, and
## it comes down when the power goes, but never on a wizard or with one inside. What it
## does follows from where everybody already is, so each computer works it out alone and
## nothing about it travels.
##
## Tree: PowerDoor (Node3D, power_door.tscn; its front is +Z)
##       |- Shutter (layers world_static and vision_occluder > CollisionShape3D, Leaf, Note)
##       |- Panel (Node3D > Case, Bulb), Walls (StaticBody3D > Room)
##       '- LockedSpot (Marker3D, group locked_spots)

const REACH_M: float = 8.0

@export var bulb_on: Material
## Under the shutter and everything behind it, from here.
@export var inside: AABB

@onready var _shutter: Shutter = $Shutter
@onready var _bulb: MeshInstance3D = $Panel/Bulb


func _ready() -> void:
	MeshMerge.merge(self, [_shutter, _bulb])
	MeshMerge.merge(_shutter)


func _physics_process(delta: float) -> void:
	var is_powered: bool = get_tree().get_nodes_in_group(GeneratorMotor.RUNNING).any(
			func(motor: Node) -> bool:
				return global_position.distance_to((motor as Node3D).global_position) <= REACH_M)
	_bulb.material_override = bulb_on if is_powered else null
	_shutter.move(is_powered or _is_anybody_inside(), delta)


func is_open() -> bool:
	return _shutter.is_up()


func _is_anybody_inside() -> bool:
	return get_tree().get_nodes_in_group(&"players").any(func(wizard: Node) -> bool:
		return inside.has_point(to_local((wizard as Node3D).global_position)))
