class_name WizardLifeRig
extends Node
## Fiacao da camada de vida da animacao (passe de vida do M0.5): cria os
## tres SkeletonModifier3D aditivos (respiracao, secundario, bracos) como
## filhos do Skeleton3D e alimenta todos com o movimento real do corpo
## (velocidade derivada da posicao global: cobre andar, tombo e voo de
## vassoura sentado, onde a velocity do CharacterBody3D e zero).
## Tambem entrega a FASE REAL do clip de gait (animator irmao
## "AnimationPlayer", se existir) p/ cotovelo/bob pulsarem em fase com
## o passo; sem animator, os modifiers usam a tabela de frequencia.
##
## Arvore (criada em codigo pelo WizardVisual quando ha modelo):
##   Skeleton3D
##   |- WizardBreathModifier (idle vivo)
##   |- WizardSecondaryModifier (springs chapeu/barba/inclinacao)
##   `- WizardArmModifier (cotovelo/lag/follow-through)
##
## Setup e idempotente (duplo nao duplica modifiers; troca de skeleton
## remove os antigos). `reset()` zera derivadas e springs p/ respawn/
## teleporte. Salto de posicao implausivel (>40 m/s derivados) e snap:
## velocidade/yaw zeram e springs resetam, nunca congelam no valor velho.

const LIFE_DATA_PATH: String = "res://data/animation/wizard_life.tres"
const MAX_DERIVED_SPEED: float = 40.0
const MAX_YAW_RATE: float = 12.0

var _breath: WizardBreathModifier = null
var _secondary: WizardSecondaryModifier = null
var _arms: WizardArmModifier = null
var _skeleton: Skeleton3D = null
var _animator: WizardAnimator = null
var _prev_position: Vector3 = Vector3.ZERO
var _prev_yaw: float = 0.0
var _has_prev: bool = false
var _velocity: Vector3 = Vector3.ZERO
var _yaw_rate: float = 0.0

func setup(skeleton: Skeleton3D, phase_offset: float) -> void:
	if skeleton == null:
		return
	if _skeleton == skeleton and _breath != null:
		reset()  # setup duplo no mesmo skeleton: nao duplica a vida
		return
	_teardown_modifiers()
	_skeleton = skeleton
	var data: WizardLifeData = load(LIFE_DATA_PATH) as WizardLifeData
	# Duplica por mago: tuning em runtime de um nao vaza p/ os outros.
	data = (data.duplicate() as WizardLifeData) if data != null \
		else WizardLifeData.new()
	_breath = WizardBreathModifier.new()
	_secondary = WizardSecondaryModifier.new()
	_arms = WizardArmModifier.new()
	skeleton.add_child(_breath)
	skeleton.add_child(_secondary)
	skeleton.add_child(_arms)
	_breath.setup(skeleton, data, phase_offset)
	_secondary.setup(skeleton, data, phase_offset)
	_arms.setup(skeleton, data, phase_offset)
	_animator = _find_animator()
	reset()

func modifier_count() -> int:
	var count: int = 0
	if _breath != null:
		count += 1
	if _secondary != null:
		count += 1
	if _arms != null:
		count += 1
	return count

## Respawn/teleporte: derivadas e springs zerados; proximo feed nao
## deriva velocidade do salto.
func reset() -> void:
	_velocity = Vector3.ZERO
	_yaw_rate = 0.0
	_has_prev = false
	if _breath != null:
		_breath.reset()
	if _secondary != null:
		_secondary.reset()
	if _arms != null:
		_arms.reset()

func reach(over_m: float) -> void:
	if _arms != null:
		_arms.reach(over_m)


func feed(delta: float, body_position: Vector3, body_yaw: float, speed: float,
		grounded: bool, hold_weight: int, seated: bool, tumbled: bool) -> void:
	if delta > 0.0001 and _has_prev:
		var raw_velocity: Vector3 = (body_position - _prev_position) / delta
		if raw_velocity.length() >= MAX_DERIVED_SPEED:
			reset()  # snap/teleporte: zera, nao congela velocidade antiga
		else:
			var blend: float = clampf(18.0 * delta, 0.0, 1.0)
			_velocity = _velocity.lerp(raw_velocity, blend)
			_yaw_rate = clampf(lerpf(_yaw_rate,
				angle_difference(_prev_yaw, body_yaw) / delta, blend),
				-MAX_YAW_RATE, MAX_YAW_RATE)
	_prev_position = body_position
	_prev_yaw = body_yaw
	_has_prev = true
	var feed_speed: float = maxf(speed, Vector2(_velocity.x, _velocity.z).length())
	var gait_phase: float = _animator.gait_phase() if _animator != null else -1.0
	if _breath != null:
		_breath.feed_motion(_velocity, _yaw_rate, feed_speed, grounded,
			hold_weight, seated, tumbled)
	if _secondary != null:
		_secondary.feed_motion(delta, _velocity, _yaw_rate, feed_speed, grounded,
			hold_weight, seated, tumbled, gait_phase)
	if _arms != null:
		_arms.feed_motion(delta, _velocity, _yaw_rate, feed_speed, grounded,
			hold_weight, seated, tumbled, gait_phase)

func _teardown_modifiers() -> void:
	for modifier: Node in [_breath, _secondary, _arms]:
		if modifier != null and is_instance_valid(modifier):
			modifier.queue_free()
			if modifier.get_parent() != null:
				modifier.get_parent().remove_child(modifier)
	_breath = null
	_secondary = null
	_arms = null

func _find_animator() -> WizardAnimator:
	var parent: Node = get_parent()
	if parent == null:
		return null
	return parent.get_node_or_null(^"AnimationPlayer") as WizardAnimator
