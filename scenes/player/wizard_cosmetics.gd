class_name WizardCosmetics
extends Node
## Chapeu/barba desprendiveis do mago (extraido de wizard_player.gd
## pelo teto de linhas): estado por slot, spawn do DetachedProp fisico
## ao tombar/voo duro e recolha. O mago decide QUANDO (tombo, impacto);
## aqui mora o COMO. Sinal proprio, repassado pelo WizardPlayer.
##
## Arvore: WizardPlayer > WizardCosmetics (este script)

signal cosmetic_detached(slot: StringName, prop: DetachedProp)

const SLOT_HAT: StringName = &"hat"
const SLOT_BEARD: StringName = &"beard"

var _visual: WizardVisual = null
var _prop_scene: PackedScene = null
var _detach_chance: float = 0.85
var _detached: Dictionary = {SLOT_HAT: false, SLOT_BEARD: false}
var _loose: Dictionary[StringName, DetachedProp] = {}


func setup(visual: WizardVisual, prop_scene: PackedScene,
		detach_chance: float) -> void:
	_visual = visual
	_prop_scene = prop_scene
	_detach_chance = detach_chance


func is_detached(slot: StringName) -> bool:
	return bool(_detached.get(slot, false))


## On the floor, in the air or in a pigeon's claws. Null while it is worn.
func loose_piece(slot: StringName) -> DetachedProp:
	return _loose[slot] if is_detached(slot) and is_instance_valid(_loose[slot]) else null


## Solta o slot sem tombar (voo duro/colisao sentado). True se soltou.
func detach(slot: StringName, base_velocity: Vector3 = Vector3.ZERO) -> bool:
	if is_detached(slot):
		return false
	maybe_detach(slot, true, base_velocity)
	return is_detached(slot)


func maybe_detach(slot: StringName, guaranteed: bool,
		base_velocity: Vector3 = Vector3.ZERO) -> void:
	if is_detached(slot):
		return
	if not guaranteed and randf() > _detach_chance:
		return
	var wizard: Node = get_parent()
	var parent_node: Node = wizard.get_parent() if wizard != null else null
	if parent_node == null and get_tree() != null:
		parent_node = get_tree().current_scene
	if parent_node == null or _prop_scene == null or _visual == null:
		return
	var prop: DetachedProp = _prop_scene.instantiate() as DetachedProp
	if prop == null:
		return
	_detached[slot] = true
	_loose[slot] = prop
	_visual.set_cosmetic_visible(slot, false)
	parent_node.add_child(prop)
	prop.global_position = _visual.get_cosmetic_spawn_position(slot)
	var side: float = -1.0 if slot == SLOT_HAT else 1.0
	var launch: Vector3 = base_velocity * 0.85 + Vector3(
		side * randf_range(1.6, 3.0), randf_range(4.2, 5.8),
		randf_range(-2.2, 2.2))
	var spin: Vector3 = Vector3(
		randf_range(-9.0, 9.0), randf_range(-6.0, 6.0),
		randf_range(-9.0, 9.0))
	var radius: float = 0.38 if slot == SLOT_HAT else 0.26  # aba de 1,11 m
	prop.setup(slot, _visual.get_cosmetic_template(slot), launch, spin, radius)
	cosmetic_detached.emit(slot, prop)


func reattach(slot: StringName) -> void:
	if not _detached.has(slot):
		return
	_detached[slot] = false
	if _visual != null:
		_visual.set_cosmetic_visible(slot, true)
		_visual.play_pickup()


## Back on the head from wherever it lies.
func recover(slot: StringName) -> void:
	if not is_detached(slot):
		return
	if is_instance_valid(_loose[slot]):
		_loose[slot].collect()
	reattach(slot)
