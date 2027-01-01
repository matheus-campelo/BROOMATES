class_name InteractDecision
extends RefCounted
## What a key of a local wizard would do now, to what, and in which words. The
## InteractionArbiter runs the answer and the prompts print it.

## INTERACT is E, or Enter for the second local player. HANDS is F, or [,].
enum Press { INTERACT, HANDS }
## BLOCKED is a press that only says why nobody boards.
enum Action { NONE, ASSIST, USE, PUT_DOWN, PUT_BACK, GRAB, TAKE_OUT, BOARD, LEAVE, BLOCKED }

const INTERACT: Array[String] = ["[{grab_interact}]", "[{p2_interact}]"]
const HANDS: Array[String] = ["[{throw_use}]", "[{p2_grab}]"]
const PUT_BACK_WORDS: Dictionary[StringName, String] = {
	&"hat": "Pôr o chapéu de volta",
	&"beard": "Pôr a barba de volta",
}

var action: Action = Action.NONE
## The partner, Interactable, piece or body; for PUT_DOWN the BroomCargo that takes it, or
## null to let go.
var target: Node3D = null
## As a prompt shows them after the key. An Interactable's name its key themselves.
var words: String = ""
var _cap: String = ""
var _is_second: bool = false


static func of(wizard: CharacterBody3D, key: Press) -> InteractDecision:
	var decision: InteractDecision = InteractDecision.new()
	decision._is_second = is_second(wizard)
	decision._cap = (INTERACT if key == Press.INTERACT else HANDS)[int(decision._is_second)]
	if bool(wizard.call(&"is_tumbled")):
		return decision
	var seat: SeatController = SeatController.of(wizard)
	if seat.is_seated():
		if key == Press.INTERACT and seat.get_disembark_block_reason() == &"":
			decision._set_to(Action.LEAVE, null, "Desembarcar")
	elif key == Press.HANDS:
		decision._decide_hands(wizard)
	elif decision._is_second:
		decision._decide_second(wizard, seat)
	else:
		decision._decide_first(wizard, seat)
	return decision


static func is_second(wizard: Node) -> bool:
	return (wizard.get_node(^"PlayerInput") as PlayerInput).local_player_index == 1


## The key is resolved only when the HUD displays this line.
func line() -> String:
	var said: String = tr(words)
	if words.is_empty() or action == Action.USE:
		return said
	# The second player's line runs on from "P2:".
	return "%s %s" % [_cap, said.left(1).to_lower() + said.substr(1) if _is_second else said]


func _set_to(what: Action, to: Node3D, says: String) -> void:
	action = what
	target = to
	words = says


## One press, one verb: help, a thing that comes first, the hands, the thing, the broom.
func _decide_first(wizard: CharacterBody3D, seat: SeatController) -> void:
	var hands: PlayerHands = CarryHands.of(wizard) as PlayerHands
	var friend: CharacterBody3D = _tumbled_friend(wizard)
	if friend != null and not hands.is_busy():
		_help(friend)
		return
	var thing: Interactable = Interactable.near(wizard)
	if thing != null and thing.comes_first:
		_set_to(Action.USE, thing, thing.words)
	elif hands.is_busy():
		_put_down(hands)
	elif not _pick_up(hands):
		if thing != null:
			_set_to(Action.USE, thing, thing.words)
		else:
			_board(wizard, seat)


## Enter helps before it boards, and far from both it is only the jump.
func _decide_second(wizard: CharacterBody3D, seat: SeatController) -> void:
	var friend: CharacterBody3D = _tumbled_friend(wizard)
	if friend != null:
		_help(friend)
	elif seat.has_boardable_broom_in_range():
		_board(wizard, seat)


## The basket first; [,] is also the second player's only key to take and put down.
func _decide_hands(wizard: CharacterBody3D) -> void:
	var hands: PlayerHands = CarryHands.of(wizard) as PlayerHands
	var cargo: BroomCargo = null if hands.is_busy() \
			else BroomCargo.find_retrieve_target(wizard.get_tree(), hands.global_position)
	if cargo != null:
		var top: RigidBody3D = cargo.get_items()[-1].body
		_set_to(Action.TAKE_OUT, top, tr("Tirar %s do cesto") % _name_of(top))
	elif not _is_second:
		return
	elif hands.is_busy():
		_put_down(hands)
	else:
		_pick_up(hands)


func _put_down(hands: PlayerHands) -> void:
	if hands.is_helping():
		_set_to(Action.PUT_DOWN, null, "Soltar a sua ponta da caixa")
		return
	var held: RigidBody3D = hands.get_held_body()
	var cargo: BroomCargo = BroomCargo.find_deposit_target(hands.get_tree(), hands.global_position)
	if cargo == null:
		_set_to(Action.PUT_DOWN, null, "Soltar o Grimório" if held is Grimoire else "Soltar")
	elif held is Grimoire:
		_set_to(Action.PUT_DOWN, cargo, "Guardar o Grimório no cesto")
	else:
		var worth: String = tr("%d moedas") if held is LootItem else tr("+%d pts")
		_set_to(Action.PUT_DOWN, cargo,
				tr("Guardar no cesto (%s)") % (worth % ItemWorth.points_of(held)))


func _pick_up(hands: PlayerHands) -> bool:
	var piece: DetachedProp = hands.get_piece_in_reach()
	if piece != null:
		_set_to(Action.PUT_BACK, piece, PUT_BACK_WORDS[piece.slot])
		return true
	var item: RigidBody3D = hands.get_item_in_reach()
	if item == null:
		return false
	var says: String = "Pegar"
	if item is Grimoire:
		says = "Pegar o Grimório"
	elif not item.is_in_group(&"grabbable"):
		says = "Ajudar a carregar"
	elif item is LootItem:
		says = tr("Pegar %s (%d moedas)") % [_name_of(item), ItemWorth.points_of(item)]
	_set_to(Action.GRAB, item, says)
	return true


func _board(wizard: CharacterBody3D, seat: SeatController) -> void:
	if seat.get_board_block_reason() != &"":
		action = Action.BLOCKED
		return
	var has_load: bool = BroomCargo.find_retrieve_target(
			wizard.get_tree(), wizard.global_position) != null
	_set_to(Action.BOARD, null, "Embarcar" if has_load else "Embarcar na vassoura")


func _help(friend: CharacterBody3D) -> void:
	var title: String = (friend as RemoteWizard).title() if friend is RemoteWizard \
			else "P2" if is_second(friend) else "P1"
	_set_to(Action.ASSIST, friend, tr("Ajudar %s a levantar") % title)


static func _tumbled_friend(wizard: CharacterBody3D) -> CharacterBody3D:
	for node: Node in wizard.get_tree().get_nodes_in_group(&"players"):
		var other: CharacterBody3D = node as CharacterBody3D
		if other == wizard or not bool(other.call(&"is_tumbled")):
			continue
		if wizard.global_position.distance_to(other.global_position) <= Reaches.ASSIST_M:
			return other
	return null


static func _name_of(body: RigidBody3D) -> String:
	if body is LootItem:
		return String(TranslationServer.translate((body as LootItem).data.display_name))
	return String(TranslationServer.translate(
			"Grimório" if body is Grimoire else str(body.get_meta(&"title", "caixa"))))
