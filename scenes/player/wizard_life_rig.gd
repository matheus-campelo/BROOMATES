class_name WizardLifeRig
extends Node
## Fiacao da camada de vida da animacao (passe de vida do M0.5): cria os
## tres SkeletonModifier3D aditivos (respiracao, secundario, bracos) como
## filhos do Skeleton3D e alimenta todos com o movimento real do corpo
## (velocidade derivada da posicao global: cobre andar, tombo e voo de
## vassoura sentado, onde a velocity do CharacterBody3D e zero).
##
## Arvore (criada em codigo pelo WizardVisual quando ha modelo):
##   Skeleton3D
##   |- WizardBreathModifier (idle vivo)
##   |- WizardSecondaryModifier (springs chapeu/barba/manto)
##   `- WizardArmModifier (cotovelo/lag/follow-through)

const LIFE_DATA_PATH: String = "res://data/animation/wizard_life.tres"

var _modifiers: Array[Node] = []
var _prev_position: Vector3 = Vector3.ZERO
var _prev_yaw: float = 0.0
var _has_prev: bool = false
var _velocity: Vector3 = Vector3.ZERO
var _yaw_rate: float = 0.0


func setup(skeleton: Skeleton3D, phase_offset: float) -> void:
	if skeleton == null:
		return
	var data: WizardLifeData = load(LIFE_DATA_PATH) as WizardLifeData
	if data == null:
		data = WizardLifeData.new()
	var breath: WizardBreathModifier = WizardBreathModifier.new()
	var secondary: WizardSecondaryModifier = WizardSecondaryModifier.new()
	var arms: WizardArmModifier = WizardArmModifier.new()
	for modifier: Node in [breath, secondary, arms]:
		skeleton.add_child(modifier)
		modifier.call(&"setup", skeleton, data, phase_offset)
		_modifiers.append(modifier)


func modifier_count() -> int:
	return _modifiers.size()


func feed(delta: float, body_position: Vector3, body_yaw: float, speed: float,
		grounded: bool, hold_weight: int, seated: bool, tumbled: bool) -> void:
	if delta > 0.0001 and _has_prev:
		var raw_velocity: Vector3 = (body_position - _prev_position) / delta
		# Suaviza teleporte/recolocacao do demo e ruido de tick.
		if raw_velocity.length() < 40.0:
			_velocity = _velocity.lerp(raw_velocity, clampf(18.0 * delta, 0.0, 1.0))
		_yaw_rate = lerpf(_yaw_rate,
			angle_difference(_prev_yaw, body_yaw) / delta,
			clampf(18.0 * delta, 0.0, 1.0))
	_prev_position = body_position
	_prev_yaw = body_yaw
	_has_prev = true
	var feed_speed: float = maxf(speed, Vector2(_velocity.x, _velocity.z).length())
	for modifier: Node in _modifiers:
		modifier.call(&"feed_motion", _velocity, _yaw_rate, feed_speed,
			grounded, hold_weight, seated, tumbled)
