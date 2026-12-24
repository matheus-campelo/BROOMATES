class_name SeatController
extends Node
## Embarque/assento do mago na vassoura compartilhada (M0.3). Componente
## proprio porque wizard_player.gd esta no teto; o mago expoe set_seated().
##
## Executor de embarque (Onda 3 arquitetura): quem decide o toque e o
## InteractionArbiter a partir do snapshot do PlayerInput; este no so
## executa try_board()/try_disembark(), trava no assento e nega legivel.
## Embarca perto da vassoura ANCORADA no assento amarrado ao jogador
## (preferred_seat_index: P1=Seat1 yaw/turbo, P2=Seat2 altitude/freio;
## embarcar primeiro nao rouba o assento do outro), ignorando o casco,
## desligando locomocao/maos e recentralizando a camera. Desembarca so
## ancorada. So avatar sem input proprio embarca em cascata. Segurando
## item nao embarca (hands_full). Prioridade 3: trava apos o arbitro.
##
## Arvore: WizardPlayer (CharacterBody3D) > SeatController (Node, este script)

signal boarded(seat_index: int)
signal disembarked
## Negacao legivel (HUD/som): E apertado sem efeito nao e mais silencio.
signal board_denied(reason: StringName)
signal disembark_denied(reason: StringName)

const BOARD_RANGE_M: float = 3.2
const HULL_LAYER_BIT: int = 4

## Assento amarrado a este jogador (0=Seat1/P1, 1=Seat2/P2, 2/3 rede).
@export_range(0, 3) var preferred_seat_index: int = 0

var _wizard: WizardPlayer
var _broom: Broom = null
var _seat_index: int = -1
var _saved_collision_mask: int = 0
var _saved_collision_layer: int = 0
var _hands: Node = null

func _ready() -> void:
	process_physics_priority = 3  # trava no assento apos arbitro/maos
	_wizard = get_parent() as WizardPlayer
	_hands = get_parent().get_node_or_null(^"HandsController")

func is_seated() -> bool: return _broom != null
func get_seat_index() -> int: return _seat_index
func get_broom() -> Broom: return _broom

func _physics_process(_delta: float) -> void:
	if _wizard == null:
		return
	if _broom != null and not is_instance_valid(_broom):
		_clear_invalid_broom()
	if is_seated():
		_lock_to_seat()

func _hands_holding() -> bool:
	return _hands != null and _hands.has_method(&"is_holding") \
		and bool(_hands.call(&"is_holding"))

## Por que nao pode desembarcar agora (&"" se pode): HUD mostra o porque.
func get_disembark_block_reason() -> StringName:
	if not is_seated():
		return &"not_seated"
	if not _broom.is_anchored():
		return &"broom_not_anchored"
	return &""

## Por que nao pode embarcar agora (&"" se pode): HUD mostra o porque.
func get_board_block_reason() -> StringName:
	if is_seated():
		return &"already_seated"
	if _hands_holding():
		return &"hands_full"
	var candidate: Broom = _find_boardable_broom()
	if candidate == null:
		return &"no_anchored_broom_in_range"
	if candidate.is_seat_occupied(preferred_seat_index):
		return &"seat_occupied"
	return &""

## Vassoura ancorada no alcance (o Enter do P2 aqui e embarque, nao pulo;
## o driver consulta p/ nao pular no mesmo toque).
func has_boardable_broom_in_range() -> bool:
	return _find_boardable_broom() != null

## Distancia da vassoura embarcavel mais perto (INF sem nenhuma): o
## arbitro compara com o alvo das maos p/ decidir o verbo do E.
func boardable_broom_distance() -> float:
	var candidate: Broom = _find_boardable_broom()
	if candidate == null:
		return INF
	return _wizard.global_position.distance_to(candidate.global_position)

## Negacoes legiveis emitidas pelo arbitro (HUD/som escutam aqui).
func notify_board_denied(reason: StringName) -> void:
	board_denied.emit(reason)

func notify_disembark_denied(reason: StringName) -> void:
	disembark_denied.emit(reason)

## Vassoura liberada da arvore com mago sentado: solta sem travar o mago.
func _clear_invalid_broom() -> void:
	_broom = null
	_seat_index = -1
	_wizard.collision_mask = _saved_collision_mask
	_wizard.collision_layer = _saved_collision_layer
	_wizard.set_seated(false)
	disembarked.emit()

## Embarca na vassoura ancorada mais proxima com assento livre. Retorna sucesso.
func try_board() -> bool:
	if is_seated() or _hands_holding():
		return false
	var candidate: Broom = _find_boardable_broom()
	if candidate == null:
		return false
	var index: int = candidate.claim_seat(_wizard, preferred_seat_index)
	if index < 0:
		return false
	return _occupy(candidate, index, true)

func _occupy(broom: Broom, index: int, cascade_crew: bool) -> bool:
	if is_seated():
		return false
	_broom = broom
	_seat_index = index
	_saved_collision_mask = _wizard.collision_mask
	_saved_collision_layer = _wizard.collision_layer
	# Passageiro travado no assento ignora colisao com o casco (CONTRACTS secao 1).
	_wizard.collision_mask = _saved_collision_mask & ~HULL_LAYER_BIT
	_wizard.collision_layer = 0
	_wizard.set_seated(true)
	_lock_to_seat()
	_recenter_camera()
	boarded.emit(_seat_index)
	if cascade_crew:
		_board_crew()
	return true

## Desembarca ao lado da vassoura; so com ela ancorada (pouso seguro no M0).
func try_disembark() -> bool:
	if not is_seated() or not is_instance_valid(_broom) or not _broom.is_anchored():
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

## Pouso duro (Onda 3): ejeta o mago p/ o lado em tombo coletivo, sem
## exigir ancora nem E. Chamado deferred pela vassoura (fora do flush).
func force_eject_tumble(impulse: Vector3, duration: float) -> bool:
	if not is_seated() or not is_instance_valid(_broom): return false
	var side: Vector3 = _broom.global_transform.basis.x * (1.0 if _seat_index == 0 else -1.0)
	var exit_pos: Vector3 = _broom.global_position + side * 1.7
	exit_pos.y = _wizard.global_position.y
	_broom.release_seat(_wizard)
	_broom = null
	_seat_index = -1
	_wizard.collision_mask = _saved_collision_mask
	_wizard.collision_layer = _saved_collision_layer
	_wizard.global_position = exit_pos
	_wizard.set_seated(false)
	disembarked.emit()
	_wizard.trigger_tumble(impulse + side * 3.2, duration, true)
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

## Camera atras do heading ao embarcar (so o dono da camera ativa ve;
## rig do P2 esta desligado e o chamado e inofensivo).
func _recenter_camera() -> void:
	var rig: Node = _wizard.get_node_or_null(^"CameraRig")
	if rig != null and rig.has_method(&"recenter_to_heading"):
		rig.call(&"recenter_to_heading")

## Embarca avatares sem input proprio na mesma vassoura, se houver assento.
## O P2 do split tem input proprio e nao entra na cascata.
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
