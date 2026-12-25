class_name TruckHorn
extends ItemUse
## The truck horn is heard from very far, which is how to draw the inspector away from
## whoever has the book, and makes friends who are close jump (GDD 3.5).
##
## Tree: Use (this) > Bell (Node3D > MeshInstance3D)

const SCARE_M: float = 5.0
const HOP_SPEED: float = 4.0
const SHAKE: float = 0.5
const SQUASH_S: float = 0.07

@onready var _bell: Node3D = $Bell


func _switched() -> void:
	super()
	if not is_on:
		return
	var blow: Tween = create_tween()
	blow.tween_property(_bell, ^"scale", Vector3(1.3, 1.3, 1.12), SQUASH_S)
	blow.tween_interval(burst_s - SQUASH_S * 4.0)
	blow.tween_property(_bell, ^"scale", Vector3.ONE, SQUASH_S * 3.0)
	_scare_own_wizard()


## The only WizardPlayer in the group is the one of this computer, and how the others jump
## comes from theirs.
func _scare_own_wizard() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var wizard: WizardPlayer = node as WizardPlayer
		if (wizard != null and CarryHands.on(body) != CarryHands.of(wizard)
				and wizard.is_on_floor() and not wizard.is_seated() and not wizard.is_tumbled()
				and wizard.global_position.distance_to(global_position) <= SCARE_M):
			wizard.velocity.y = HOP_SPEED
			(wizard.get_node(^"CameraRig") as ThirdPersonCamera).add_shake(SHAKE)
