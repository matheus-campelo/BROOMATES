class_name SprintNoise
extends Node
## Whoever runs is heard (GDD 5.1). Only the host counts, by how fast each wizard goes.
##
## Tree: OnlineWorld > WizardCrew, SprintNoise (Node)

## By slot: seconds until that wizard is heard again.
var _quiet_s: PackedFloat32Array = []

@onready var _noise: NoiseSystemNode = get_node(^"/root/NoiseSystem")
@onready var _crew: WizardCrew = $"../WizardCrew"


func _ready() -> void:
	_quiet_s.resize(NetworkManagerNode.MAX_PLAYERS)
	set_physics_process(multiplayer.is_server())


func _physics_process(delta: float) -> void:
	for slot: int in _quiet_s.size():
		_quiet_s[slot] -= delta
		var wizard: CharacterBody3D = _crew.wizard_at(slot)
		if wizard != null and _quiet_s[slot] <= 0.0 and _is_running(wizard):
			_quiet_s[slot] = NoiseSystemNode.DATA.repeat_s
			_noise.emit_noise(wizard.global_position, NoiseSystemNode.DATA.sprint_m, &"sprint")


func _is_running(wizard: CharacterBody3D) -> bool:
	return (Vector2(wizard.velocity.x, wizard.velocity.z).length() > NoiseSystemNode.DATA.sprint_from_mps
			and bool(wizard.call(&"is_grounded")) and not SeatController.of(wizard).is_seated())
