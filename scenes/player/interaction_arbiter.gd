class_name InteractionArbiter
extends Node
## The only node that acts on the interact, grab and throw keys. PlayerHands and
## SeatController carry out, and read no Input; the snapshot comes whole from PlayerInput
## (the profile of P1 or P2, or one a test injects). One verb per key per tick.
## InteractDecision says what a key means on foot; in a seat it is decided here. Help and
## the bell emit signals for the arena's sound and effects.
##
## Arvore: WizardPlayer > InteractionArbiter (este) + PlayerInput +
## HandsController + SeatController. Prioridade -5: apos a amostragem
## do PlayerInput (-10), antes da locomocao do mago (0).

signal bell_rung(pitch_mult: float)
signal assist_given(partner: CharacterBody3D)
## Only the friend's own computer can shorten that tumble: RescueSync asks the host.
signal assist_asked(partner: RemoteWizard)

const BELL_COOLDOWN_SEC: float = 0.35
const BELL_COMBO_WINDOW_SEC: float = 2.0

var _wizard: WizardPlayer = null
var _input: PlayerInput = null
var _hands: PlayerHands = null
var _seat: SeatController = null
var _bell_cooldown: float = 0.0
var _bell_combo: int = 0
var _bell_combo_timer: float = 0.0
var _bell_count: int = 0
var _was_contract_held: bool = false


func _ready() -> void:
	process_physics_priority = -5
	_wizard = get_parent() as WizardPlayer
	_input = get_parent().get_node_or_null(^"PlayerInput") as PlayerInput
	_hands = get_parent().get_node_or_null(^"HandsController") as PlayerHands
	_seat = get_parent().get_node_or_null(^"SeatController") as SeatController


func get_bell_count() -> int:
	return _bell_count


func _physics_process(delta: float) -> void:
	if _wizard == null or _input == null or _hands == null or _seat == null:
		return
	_arbitrate(delta)
	_show_target()


## The reticle lights when a key would take something or board, and so does what it takes.
func _show_target() -> void:
	if not _hands.is_busy():
		for key: InteractDecision.Press in [InteractDecision.Press.INTERACT,
				InteractDecision.Press.HANDS]:
			var decision: InteractDecision = _decide(key)
			if decision.action in [InteractDecision.Action.PUT_BACK,
					InteractDecision.Action.GRAB, InteractDecision.Action.BOARD]:
				_hands.show_target(true, decision.target)
				return
	_hands.show_target(false, null)


func _arbitrate(delta: float) -> void:
	_bell_cooldown = maxf(0.0, _bell_cooldown - delta)
	_bell_combo_timer = maxf(0.0, _bell_combo_timer - delta)
	if _bell_combo_timer <= 0.0:
		_bell_combo = 0
	_hands.raised.page = _arbitrate_reading()
	if _wizard.is_tumbled():
		return
	if _seat.is_seated():
		_arbitrate_seated()
		return
	_arbitrate_on_foot(delta)


## Raised for as long as the key is held. The book is read by whoever has it in hands,
## and the contract by anyone whose hands are not full.
func _arbitrate_reading() -> RaisedPage.Page:
	var asks_now: bool = _input.inspect_contract_held and not _was_contract_held
	_was_contract_held = _input.inspect_contract_held
	if _wizard.is_tumbled() or _seat.is_seated():
		return RaisedPage.Page.NONE
	if _input.inspect_contract_held and _hands.has_room_for_contract():
		return RaisedPage.Page.CONTRACT
	if asks_now:
		_seat.notify_board_denied(&"contract_hands_full")
	if _input.inspect_grimoire_held and _hands.get_held_body() is Grimoire:
		return RaisedPage.Page.BOOK
	return RaisedPage.Page.NONE


func _arbitrate_seated() -> void:
	if _input.seat_swap_just_pressed:
		_seat.ask(SeatController.Act.SWAP)
	if _input.seat_winch_just_pressed:
		_seat.ask(SeatController.Act.WINCH)
	if _input.seat_crane_just_pressed:
		_seat.ask(SeatController.Act.CRANE)
	if _input.seat_flight_just_pressed:
		_seat.ask(SeatController.Act.FLIGHT)
	# The gamepad's X is both E and the verb of the seat: it leaves an anchored
	# broom, and in the air there is no leaving, so it is the verb.
	if _input.seat_verb_just_pressed and not (_input.interact_just_pressed
			and _seat.get_disembark_block_reason() == &""):
		_seat.ask(SeatController.Act.VERB)
	elif _input.interact_just_pressed:
		_input.discard_jump_buffer()
		if not _seat.try_disembark():
			# P2 em voo: Enter e freio (seat_brake no snapshot), nao
			# negacao. P1 em voo: negacao legivel no HUD.
			if _input.local_player_index == 0:
				_seat.notify_disembark_denied(_seat.get_disembark_block_reason())
		return
	if _input.local_player_index == 1 and (_input.grab_just_pressed
			or _input.bell_just_pressed):
		_ring_bell()
	elif _input.local_player_index == 0 and _input.bell_just_pressed:
		_ring_bell()
		_seat.ask(SeatController.Act.HORN)


func _arbitrate_on_foot(delta: float) -> void:
	var split_verbs: bool = _input.local_player_index == 1
	# Arremesso/cesto: F livre tira do cesto e nao comeca carga; [,] do
	# P2 tira do cesto antes de agarrar (verbo de maos, abaixo).
	var retrieved: bool = false
	if not split_verbs and _input.throw_just_pressed \
			and _decide(InteractDecision.Press.HANDS).action == InteractDecision.Action.TAKE_OUT:
		retrieved = _hands.try_retrieve_cargo()
	_hands.process_throw_input(delta, _input.throw_held,
		_input.throw_just_pressed and not retrieved)
	if split_verbs and _input.grab_just_pressed:
		_run(_decide(InteractDecision.Press.HANDS))
	if _input.interact_just_pressed:
		_run(_decide(InteractDecision.Press.INTERACT))


func _decide(key: InteractDecision.Press) -> InteractDecision:
	return InteractDecision.of(_wizard, key)


func _run(decision: InteractDecision) -> void:
	# The second player's Enter is also the jump, dropped when it means something else.
	if _input.local_player_index == 1 and decision.action in [InteractDecision.Action.ASSIST,
			InteractDecision.Action.BOARD, InteractDecision.Action.BLOCKED]:
		_input.discard_jump_buffer()
	match decision.action:
		InteractDecision.Action.ASSIST:
			_help_up(decision.target as CharacterBody3D)
		InteractDecision.Action.USE:
			(decision.target as Interactable).used.emit(_wizard)
		InteractDecision.Action.PUT_DOWN, InteractDecision.Action.PUT_BACK, \
				InteractDecision.Action.GRAB:
			_hands.try_grab_or_release()
		InteractDecision.Action.TAKE_OUT:
			_hands.try_retrieve_cargo()
		InteractDecision.Action.BOARD, InteractDecision.Action.BLOCKED:
			if not _seat.try_board():
				_seat.notify_board_denied(_seat.get_board_block_reason())


func _help_up(partner: CharacterBody3D) -> void:
	if partner is RemoteWizard:
		assist_asked.emit(partner)
	elif (partner as WizardPlayer).assist_recovery():
		assist_given.emit(partner)


func _ring_bell() -> void:
	if _bell_cooldown > 0.0:
		return
	_bell_cooldown = BELL_COOLDOWN_SEC
	_bell_combo = mini(_bell_combo + 1, 6)
	_bell_combo_timer = BELL_COMBO_WINDOW_SEC
	_bell_count += 1
	bell_rung.emit(1.0 + 0.12 * float(_bell_combo - 1))
