class_name Interactable
extends Area3D
## Something a wizard on foot uses with the key of always (E, X on the gamepad): it says
## what for, and whoever put it there hears that it was used. Only on the screen of the
## player who used it. In the layer interactable and in the group of the same name.

signal used(wizard: WizardPlayer)

const GROUP: StringName = &"interactable"
const REACH_M: float = 2.4

## As the prompt shows it, key and all.
@export var words: String

## Its key works with full hands too, before putting down or picking up what is there.
var comes_first: bool = false


func _ready() -> void:
	add_to_group(GROUP)


## Whether whoever asks the host for it is there, late_m more for a guest's wizard, which
## the host sees where it was a moment ago.
func is_used_by(wizard: Node3D, late_m: float) -> bool:
	return (wizard != null
			and wizard.global_position.distance_to(global_position) <= REACH_M + late_m)


## The closest one within a wizard's reach, or null.
static func near(wizard: Node3D) -> Interactable:
	return closest_in(GROUP, wizard, REACH_M) as Interactable


static func closest_in(group: StringName, wizard: Node3D, reach_m: float) -> Node3D:
	var closest: Node3D = null
	var closest_m: float = reach_m
	for node: Node in wizard.get_tree().get_nodes_in_group(group):
		var away_m: float = (node as Node3D).global_position.distance_to(wizard.global_position)
		if away_m < closest_m:
			closest = node as Node3D
			closest_m = away_m
	return closest
