class_name UnstableLevitation
extends SpellEffect
## Levitação Instável: a friend or an enemy in the aim, or the caster when there is none,
## pops up and then weighs a third of itself for a while, with little say in where the air
## takes it.

const AURA: PackedScene = preload("res://scenes/vfx/spell_float_aura.tscn")
const REACH_M: float = 14.0
const CONE_COS: float = 0.94
const FLOAT_S: float = 6.0
const POP_SPEED: float = 5.5


func find(caster: CharacterBody3D, aim: Vector3) -> Array[PhysicsBody3D]:
	for body: PhysicsBody3D in _in_aim(caster, aim, REACH_M, CONE_COS):
		if body is CharacterBody3D and is_on_its_own(body as CharacterBody3D):
			return [body]
	return [caster]


## Each wizard moves on its own player's computer, so there show_cast does it.
func act(_caster: CharacterBody3D, _aim: Vector3, targets: Array[PhysicsBody3D]) -> Vector3:
	if targets[0] is BaseEnemy:
		(targets[0] as BaseEnemy).float_up(POP_SPEED, FLOAT_S)
	return targets[0].global_position


func show_cast(_from: Vector3, to: Vector3, who: CharacterBody3D) -> void:
	_audio.play_at(&"spell_float", to + Vector3.UP)
	if who == null:
		return
	if who is WizardPlayer:
		(who as WizardPlayer).velocity.y = POP_SPEED
		(who as WizardPlayer).air.set_adrift(FLOAT_S)
	var aura: SpellFloatAura = who.get_node_or_null(^"SpellFloatAura") as SpellFloatAura
	if aura == null:
		aura = AURA.instantiate() as SpellFloatAura
		aura.tuning = _vfx.tuning
		who.add_child(aura)
	aura.play(FLOAT_S)
