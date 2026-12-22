class_name TumbleTestPad
extends Area3D
## Pad greybox de teste (M0.2) na layer 7 (`trap_hazard`).
##
## Dispara `trigger_tumble` com soltura garantida de chapeu e barba via
## `call_deferred` para nao instanciar nos durante o flush de fisica.

@export var launch_speed: float = 7.5
@export var upward_speed: float = 4.5
@export var tumble_duration: float = 1.6


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var wizard: WizardPlayer = body as WizardPlayer
	if wizard == null or wizard.is_tumbled():
		return
	var offset: Vector3 = wizard.global_position - global_position
	offset.y = 0.0
	var push_dir: Vector3 = offset.normalized() if offset.length_squared() > 0.01 else Vector3.BACK
	var impulse: Vector3 = push_dir * launch_speed + Vector3.UP * upward_speed
	wizard.trigger_tumble.call_deferred(impulse, tumble_duration, true)
