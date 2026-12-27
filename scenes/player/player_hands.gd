class_name PlayerHands
extends CarryHands
## Maos do mago deste jogador: escolhem o alvo, recolhem acessorios e carregam o
## arremesso, que segue a mira; CarryHands segura. Grab exige LOS.
##
## Arvore: WizardPlayer > HandsController (este) > HoldPoint + GrabArea.
##
## Executor de maos (Onda 3 arquitetura): sem leitura de Input — o InteractionArbiter
## decide o verbo a partir do snapshot e chama
## try_grab_or_release()/try_retrieve_cargo()/process_throw_input(). Segurando perto
## da vassoura ancorada guarda no cesto, longe solta; livre, alvo de maos vs
## vassoura, o mais perto vence.
##
## Online the host decides who takes, lets go of and throws what, also for its own
## player: asked goes to CrateSync, and the hands do it once the host says so.

signal cosmetic_reattached(slot: StringName)
signal throw_charge_changed(ratio: float, charging: bool)
signal interact_target_changed(has_target: bool)
## body is null for everything but GRAB, and charge is 0 for everything but THROW. USE and
## STOP_USE are the key of a tool going down and up.
signal asked(act: Act, body: RigidBody3D, charge: float)

enum Act { GRAB, PUT_DOWN, THROW, TAKE_OUT, USE, STOP_USE }

@export var throw_charge_time: float = 0.85

## Set by CrateSync.
var host_decides: bool = false

var _camera_rig: ThirdPersonCamera = null
var _seat: SeatController = null
var _targeting: GrabTargeting = GrabTargeting.new()
var _throw: PlayerThrow = PlayerThrow.new()
var _had_interact_target: bool = false
var _input_enabled: bool = true
var _is_using: bool = false

@onready var _grab_area: Area3D = $GrabArea


func setup(camera_rig: ThirdPersonCamera, can_reattach_slot: Callable) -> void:
	_camera_rig = camera_rig
	_seat = SeatController.of(get_parent())
	_targeting.setup(self, _grab_area, _collision, can_reattach_slot)


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled: _cancel_throw_charge()


func _physics_process(delta: float) -> void:
	super(delta)
	if not host_decides: drop_lost_helper()
	_update_interact_hint()


## Verbo de maos (o arbitro chama). True = maos consumiram o toque.
func try_grab_or_release() -> bool:
	if is_busy():
		if host_decides:
			asked.emit(Act.PUT_DOWN, null, 0.0)
		else:
			put_down()
		return true
	var piece: DetachedProp = get_piece_in_reach()
	var item: RigidBody3D = get_item_in_reach()
	if piece == null and item == null:
		return false  # sem alvo, ou vassoura mais perto: embarque vence
	if piece != null:
		cosmetic_reattached.emit(piece.collect())
	elif host_decides:
		asked.emit(Act.GRAB, item, 0.0)
	else:
		take(item)
	return true


## Tira a ultima caixa do cesto p/ as maos (F do P1, [,] do P2).
func try_retrieve_cargo() -> bool:
	if is_busy(): return false
	if not host_decides:
		return take_out()
	if BroomCargo.find_retrieve_target(get_tree(), global_position) == null:
		return false
	asked.emit(Act.TAKE_OUT, null, 0.0)
	return true


func release_held(launch_velocity: Vector3) -> void:
	_cancel_throw_charge()
	super(launch_velocity)


## Where this player looks.
func aim() -> Vector3:
	return -_camera_rig.get_aim_basis().z


## Velocidade de arremesso p/ carga 0..1, na mira da camera.
func get_throw_velocity(charge: float) -> Vector3:
	return throw_velocity(aim(), charge)


## Carga do arremesso alimentada pelo snapshot (arbitro chama todo
## tick a pe; sentado/tombado as maos estao desligadas e cancela).
func process_throw_input(delta: float, held: bool, edge: bool) -> void:
	if _use_tool(held, edge):
		return
	if not _input_enabled:
		_cancel_throw_charge()
		return
	var result: PlayerThrow.Result = _throw.update(
		delta, is_holding(), held, edge, throw_charge_time)
	match result:
		PlayerThrow.Result.STARTED:
			throw_charge_changed.emit(0.0, true)
		PlayerThrow.Result.CHARGING:
			throw_charge_changed.emit(_throw.charge, true)
		PlayerThrow.Result.RELEASE:
			throw_charge_changed.emit(0.0, false)
			if host_decides:
				asked.emit(Act.THROW, null, _throw.charge)
			else:
				release_held(get_throw_velocity(_throw.charge))


## The key of the throw uses a tool instead (GDD 3.5), and it lets go of the key too when
## the tool or this player's say in it is gone. True while a tool is in these hands.
func _use_tool(held: bool, edge: bool) -> bool:
	var has_tool: bool = is_holding() and bool(get_held_body().get_meta(&"tool", false))
	var may_use: bool = has_tool and _input_enabled
	if _is_using and not (may_use and held):
		_is_using = false
		asked.emit(Act.STOP_USE, null, 0.0)
	elif may_use and edge:
		_is_using = true
		asked.emit(Act.USE, null, 0.0)
	return has_tool


## Looking up lifts it. Online nobody else sees where this camera looks, and a crate
## is in the same place for everybody.
func _hold_pitch() -> float:
	return 0.0 if host_decides else clampf(_camera_rig.get_pitch() * 0.45, -0.35, 0.35)


func _boardable_broom_distance() -> float:
	if _seat.is_seated(): return INF
	var best: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"broom"):
		var broom: Broom = node as Broom
		if broom == null or not broom.is_anchored() or _seat.is_my_seat_taken(broom):
			continue
		var dist: float = global_position.distance_to(broom.global_position)
		if dist <= Reaches.BROOM_M: best = minf(best, dist)
	return best


## The reticle lights when a key would take something or board.
func _update_interact_hint() -> void:
	var has_target: bool = not is_busy() and (_takes(InteractDecision.Press.INTERACT)
			or _takes(InteractDecision.Press.HANDS))
	if has_target != _had_interact_target:
		_had_interact_target = has_target
		interact_target_changed.emit(has_target)


func _takes(key: InteractDecision.Press) -> bool:
	return InteractDecision.of(get_parent() as CharacterBody3D, key).action in [
			InteractDecision.Action.PUT_BACK, InteractDecision.Action.GRAB,
			InteractDecision.Action.BOARD]


## What these hands would take now, loose or the free end of a heavy one. The prompts
## read it too, so they never promise what the press does not do.
func get_item_in_reach() -> RigidBody3D:
	var item: RigidBody3D = _targeting.closest_grabbable(_chest_position())
	return item if _distance_to(item) <= _boardable_broom_distance() else null


## The hat or beard on the ground that these hands would put back on now, for the prompts
## too.
func get_piece_in_reach() -> DetachedProp:
	var piece: DetachedProp = _targeting.closest_cosmetic(_chest_position())
	return piece if _distance_to(piece) <= minf(_boardable_broom_distance(),
			_distance_to(get_item_in_reach())) else null


func _distance_to(body: RigidBody3D) -> float:
	return global_position.distance_to(body.global_position) if body != null else INF


func _cancel_throw_charge() -> void:
	if _throw.cancel():
		throw_charge_changed.emit(0.0, false)
