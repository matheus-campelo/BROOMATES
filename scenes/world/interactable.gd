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


func _ready() -> void:
	add_to_group(GROUP)


## The closest one within a wizard's reach, or null.
static func near(wizard: Node3D) -> Interactable:
	var closest: Interactable = null
	var closest_m: float = REACH_M
	for node: Node in wizard.get_tree().get_nodes_in_group(GROUP):
		var away_m: float = (node as Node3D).global_position.distance_to(wizard.global_position)
		if away_m < closest_m:
			closest = node as Interactable
			closest_m = away_m
	return closest
