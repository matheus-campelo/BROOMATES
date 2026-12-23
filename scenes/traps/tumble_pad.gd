class_name TumblePad
extends Area3D
## Pad de tombo da arena (produção, Onda 3): resolve a placa TOMBO órfã
## — a placa agora anuncia este pad de verdade. Pisar nele a pé dispara
## o tombo animado com chapéu e barba garantidos voando (GDD §3.2),
## recolhíveis com [E]. Sentado na vassoura não dispara (mask só player
## e o mago sentado está com layer 0 no assento).
##
## Árvore: GreyboxArena > TumblePad (este) > CollisionShape3D + meshes;
## placa SignTumble ao lado aponta para cá.

@export var launch_speed: float = 7.5
@export var upward_speed: float = 4.5
@export var tumble_duration: float = 1.6


func _init() -> void:
	collision_layer = 64  # layer 7 trap_hazard (CONTRACTS §1)
	collision_mask = 2  # só player


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var wizard: WizardPlayer = body as WizardPlayer
	if wizard == null or wizard.is_tumbled() or wizard.is_seated():
		return
	var offset: Vector3 = wizard.global_position - global_position
	offset.y = 0.0
	var push_dir: Vector3 = offset.normalized() \
			if offset.length_squared() > 0.01 else Vector3.BACK
	var impulse: Vector3 = push_dir * launch_speed + Vector3.UP * upward_speed
	# Deferred: instanciar chapéu/barba fora do flush de física.
	wizard.trigger_tumble.call_deferred(impulse, tumble_duration, true)
