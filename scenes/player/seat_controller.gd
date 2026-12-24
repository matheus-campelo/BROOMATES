class_name SeatController
extends Node
## Embarque/assento do mago na vassoura compartilhada (M0.3). Quem decide o
## toque e o InteractionArbiter; este no so executa e nega legivel.
##
## The crew list of the broom says who sits where, and this node follows it: it
## sits the wizard down, slides it to another seat or puts it beside the broom.
## Embarca perto da vassoura ANCORADA no assento amarrado ao jogador
## (preferred_seat_index: P1=Seat1, P2=Seat2; -1 = o primeiro livre), ignorando
## o casco e recentralizando a camera. Desembarca so ancorada. Segurando item
## nao embarca (hands_full).
##
## Online the host decides who boards, leaves, swaps and uses a verb, also for its
## own player: asked goes to BroomSync, which changes the crew list or refuses.
##
## Tree: WizardPlayer or RemoteWizard (CharacterBody3D) > SeatController (Node)

signal boarded(seat_index: int)
signal disembarked
## Sliding to another seat, and safe in it.
signal seat_changed(seat_index: int)
signal settled
## Negacao legivel (HUD/som): E apertado sem efeito nao e mais silencio.
signal board_denied(reason: StringName)
signal disembark_denied(reason: StringName)
signal asked(act: Act)

enum Act { BOARD, LEAVE, SWAP, VERB, WINCH, CRANE, HORN, FLIGHT }

const BOARD_RANGE_M: float = 3.2
const HULL_LAYER_BIT: int = 4
const EXIT_SIDE_M: float = 1.6
const EJECT_SPEED: float = 3.2

## Assento amarrado a este jogador; -1 = the first free one.
@export_range(-1, 3) var preferred_seat_index: int = 0

## Set by BroomSync.
var host_decides: bool = false

var _broom: Broom = null
var _seat_index: int = -1
var _anchor: SeatAnchor = null
var _saved_collision_mask: int = 0
var _saved_collision_layer: int = 0

@onready var _wizard: CharacterBody3D = get_parent() as CharacterBody3D
@onready var _hands: CarryHands = get_node_or_null(^"../HandsController") as CarryHands


## Null for a wizard without one, such as a stand-in of a test.
static func of(wizard: Node) -> SeatController:
	return wizard.get_node_or_null(^"SeatController") as SeatController


func _ready() -> void:
	process_physics_priority = 3  # apos arbitro/maos


func is_seated() -> bool: return _broom != null
func get_seat_index() -> int: return _seat_index
func get_broom() -> Broom: return _broom


## Off its seat for a moment, although the seat is still its own.
func is_sliding() -> bool:
	return is_seated() and not _anchor.is_home()


func _physics_process(_delta: float) -> void:
	if not is_seated():
		return
	if not is_instance_valid(_broom):
		_stand_up()
		return
	_broom.get_crew().set_arriving(_wizard, is_sliding())
	if is_sliding():
		for other: Node in _broom.get_crew().occupants():
			var seat: SeatController = of(other)
			if seat != null and seat != self:
				seat._anchor.shove(_anchor)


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
	if _hands != null and _hands.is_holding():
		return &"hands_full"
	var candidate: Broom = _find_boardable_broom()
	if candidate == null:
		return &"no_anchored_broom_in_range"
	if is_my_seat_taken(candidate):
		return &"seat_occupied"
	return &""


func is_my_seat_taken(broom: Broom) -> bool:
	return not broom.has_free_seat() if preferred_seat_index < 0 \
			else broom.is_seat_occupied(preferred_seat_index)


## Vassoura ancorada no alcance (o Enter do P2 aqui e embarque, nao pulo;
## o driver consulta p/ nao pular no mesmo toque).
func has_boardable_broom_in_range() -> bool:
	return _find_boardable_broom() != null


## Negacoes legiveis emitidas pelo arbitro (HUD/som escutam aqui).
func notify_board_denied(reason: StringName) -> void:
	board_denied.emit(reason)


func notify_disembark_denied(reason: StringName) -> void:
	disembark_denied.emit(reason)


## Embarca na vassoura ancorada mais proxima. False = nao pode agora.
func try_board() -> bool:
	if get_board_block_reason() != &"":
		return false
	if host_decides:
		asked.emit(Act.BOARD)
	else:
		_find_boardable_broom().claim_seat(_wizard, preferred_seat_index)
	return true


## Desembarca ao lado da vassoura; so com ela ancorada (pouso seguro no M0).
func try_disembark() -> bool:
	if get_disembark_block_reason() != &"":
		return false
	if host_decides:
		asked.emit(Act.LEAVE)
	else:
		_broom.release_seat(_wizard)
	return true


## Pouso duro (Onda 3): ejeta o mago p/ o lado em tombo coletivo, sem
## exigir ancora nem E. Chamado deferred pela vassoura (fora do flush).
func force_eject_tumble(impulse: Vector3, duration: float) -> bool:
	if not is_seated() or not is_instance_valid(_broom):
		return false
	var side: Vector3 = _broom.global_basis.x * _exit_side()
	_broom.release_seat(_wizard)
	_wizard.call(&"trigger_tumble", impulse + side * EJECT_SPEED, duration, true)
	return true


## A swap or one of the seat's verbs: these exist only where the host decides.
func ask(act: Act) -> void:
	if host_decides and is_seated() and not is_sliding():
		asked.emit(act)


## Called by the broom whenever its crew list changes and this wizard is on it.
func sit(broom: Broom, index: int) -> void:
	if is_seated():
		if index != _seat_index:
			_seat_index = index
			_anchor.slide_to(index)
			# At once: the broom flies before this node's turn comes, and would obey
			# keys that were held for the old seat.
			_broom.get_crew().set_arriving(_wizard, true)
			seat_changed.emit(index)
		return
	_broom = broom
	_seat_index = index
	_broom.crew_changed.connect(_leave_if_released)
	_saved_collision_mask = _wizard.collision_mask
	_saved_collision_layer = _wizard.collision_layer
	# Passageiro travado no assento ignora colisao com o casco (CONTRACTS secao 1).
	_wizard.collision_mask = _saved_collision_mask & ~HULL_LAYER_BIT
	_wizard.collision_layer = 0
	_anchor = SeatAnchor.hold(_wizard, broom, index)
	_anchor.homed.connect(settled.emit)
	boarded.emit(index)
	_recenter_camera()


func _leave_if_released() -> void:
	if _broom.get_crew().seat_of(_wizard) >= 0:
		return
	var beside: Vector3 = Vector3(EXIT_SIDE_M * _exit_side(), 0.0,
			_broom.get_seat_marker(_seat_index).position.z)
	var height: float = _wizard.global_position.y
	_broom.crew_changed.disconnect(_leave_if_released)
	_anchor.free()
	_wizard.global_position = _broom.global_transform * beside
	_wizard.global_position.y = height
	_stand_up()


## The broom may be gone already, taking the anchor with it.
func _stand_up() -> void:
	_broom = null
	_seat_index = -1
	_wizard.collision_mask = _saved_collision_mask
	_wizard.collision_layer = _saved_collision_layer
	_wizard.velocity = Vector3.ZERO
	disembarked.emit()


## Neighbours leave to opposite sides.
func _exit_side() -> float:
	return 1.0 if _seat_index % 2 == 0 else -1.0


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
	var rig: ThirdPersonCamera = _wizard.get_node_or_null(^"CameraRig") as ThirdPersonCamera
	if rig != null:
		rig.recenter_to_heading()


func _exit_tree() -> void:
	if is_seated() and is_instance_valid(_broom) and _broom.is_inside_tree():
		_broom.release_seat(_wizard)
