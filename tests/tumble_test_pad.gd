class_name TumbleTestPad
extends Area3D
## Pad de teste do tombo (M0.2) na layer 7 (`trap_hazard`) — só testes.
##
## Fora da cena de produção desde a Operação Nota 10 (Onda 1): quem
## precisar do pad instancia este script numa cena/fixture de teste.
## Dispara `trigger_tumble` com soltura garantida de chapeu e barba via
## `call_deferred` para nao instanciar nos durante o flush de fisica.

@export var launch_speed: float = 7.5
@export var upward_speed: float = 4.5
@export var tumble_duration: float = 1.6


func _init() -> void:
	# Contrato que antes vivia no game_world.tscn, agora no fixture.
	collision_layer = 64
	collision_mask = 2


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
