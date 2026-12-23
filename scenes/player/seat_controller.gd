class_name SeatController
extends Node
## Embarque/assento do mago na vassoura compartilhada (M0.3, emenda ao PROGRESS:
## sem embarque o M0.4 e impossivel). Componente proprio porque wizard_player.gd
## esta no teto de linhas; o mago so expoe set_seated()/is_seated().
##
## Regras M0: embarca com grab_interact perto da vassoura ANCORADA (estacionada),
## ocupa o primeiro assento livre (Seat1/Seat2), trava na transformacao do
## assento ignorando colisao com o casco, desliga locomocao e maos (A/D e Shift
## sao move/sprint canonicos e viram yaw/turbo ao pilotar). A camera e filha do
## mago, entao segue a vassoura automaticamente. Desembarca com grab_interact
## apenas com a vassoura ancorada de novo (pouso seguro); troca de assento em
## voo e queda recuperavel sao do M1.3/GDD 3.2, nao do M0. Integracao M0: o
## avatar P2 (accepts_local_input=false, sem locomocao) nao le a tecla do P1;
## embarca/desembarca junto com a tripulacao (senao nunca alcanca o pad).
##
## Arvore: WizardPlayer (CharacterBody3D) > SeatController (Node, este script)

signal boarded(seat_index: int)
signal disembarked

const BOARD_RANGE_M: float = 3.2
const HULL_LAYER_BIT: int = 4

var _wizard: WizardPlayer
var _broom: Broom = null
var _seat_index: int = -1
var _saved_collision_mask: int = 0
var _saved_collision_layer: int = 0


func _ready() -> void:
	_wizard = get_parent() as WizardPlayer


func is_seated() -> bool:
	return _broom != null


func get_seat_index() -> int:
	return _seat_index


func get_broom() -> Broom:
	return _broom


func _physics_process(_delta: float) -> void:
	if _wizard == null or _wizard.is_tumbled():
		return
	if _accepts_input(_wizard) and Input.is_action_just_pressed(&"grab_interact"):
		if is_seated():
			try_disembark()
		else:
			try_board()
	if is_seated():
		_lock_to_seat()


## Embarca na vassoura ancorada mais proxima com assento livre. Retorna sucesso.
func try_board() -> bool:
	if is_seated():
		return false
	var candidate: Broom = _find_boardable_broom()
	if candidate == null:
		return false
	var index: int = candidate.claim_seat(_wizard)
	if index < 0:
		return false
	return _occupy(candidate, index, true)


func _occupy(broom: Broom, index: int, cascade_crew: bool) -> bool:
	_broom = broom
	_seat_index = index
	_saved_collision_mask = _wizard.collision_mask
	_saved_collision_layer = _wizard.collision_layer
	# Passageiro travado no assento ignora colisao com o casco (CONTRACTS secao 1).
	_wizard.collision_mask = _saved_collision_mask & ~HULL_LAYER_BIT
	_wizard.collision_layer = 0
	_wizard.set_seated(true)
	_lock_to_seat()
	boarded.emit(_seat_index)
	if cascade_crew:
		_board_crew()
	return true


## Desembarca ao lado da vassoura; so com ela ancorada (pouso seguro no M0).
func try_disembark() -> bool:
	if not is_seated() or not _broom.is_anchored():
		return false
	var side: Vector3 = _broom.global_transform.basis.x * (1.0 if _seat_index == 0 else -1.0)
	var exit_pos: Vector3 = _broom.global_position + side * 1.6
	exit_pos.y = _wizard.global_position.y
	_broom.release_seat(_wizard)
	_broom = null
	_seat_index = -1
	_wizard.collision_mask = _saved_collision_mask
	_wizard.collision_layer = _saved_collision_layer
	_wizard.global_position = exit_pos
	_wizard.velocity = Vector3.ZERO
	_wizard.set_seated(false)
	disembarked.emit()
	_disembark_crew()
	return true


func _lock_to_seat() -> void:
	var marker: Marker3D = _broom.get_seat_marker(_seat_index)
	if marker == null:
		return
	_wizard.global_transform = marker.global_transform
	_wizard.velocity = Vector3.ZERO


func _find_boardable_broom() -> Broom:
	var best: Broom = null
	var best_dist: float = BOARD_RANGE_M
	for node: Node in get_tree().get_nodes_in_group(&"broom"):
		var broom: Broom = node as Broom
		if broom == null or not broom.is_anchored():
			continue
		var dist: float = _wizard.global_position.distance_to(broom.global_position)
		if dist < best_dist:
			best = broom
			best_dist = dist
	return best

## Embarca avatares sem input proprio (P2) na mesma vassoura, se houver assento.
func _board_crew() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: WizardPlayer = node as WizardPlayer
		if other == null or other == _wizard or _accepts_input(other):
			continue
		var seat: SeatController = other.get_node_or_null(^"SeatController") as SeatController
		if seat != null and not seat.is_seated():
			var index: int = _broom.claim_seat(other)
			if index >= 0:
				seat._occupy(_broom, index, false)


func _disembark_crew() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: WizardPlayer = node as WizardPlayer
		if other == null or other == _wizard or _accepts_input(other):
			continue
		var seat: SeatController = other.get_node_or_null(^"SeatController") as SeatController
		if seat != null and seat.is_seated():
			seat.try_disembark()

## accepts_local_input e do M0.4; sem a propriedade (branch M0.3 sozinha) = true.
func _accepts_input(wizard: WizardPlayer) -> bool:
	var value: Variant = wizard.get(&"accepts_local_input")
	return value == null or bool(value)
