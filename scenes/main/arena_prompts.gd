class_name ArenaPrompts
extends RefCounted
## Prompts contextuais da arena (extraido de greybox_arena.gd pelo teto
## de linhas): texto principal do P1 + subtexto do P2 por contexto,
## com as mesmas distancias dos verbos (embarque 3,2 m, ajuda 2,4 m) e
## o item que as maos pegariam. P2 e o mesmo WizardPlayer com perfil
## p2_*; os prompts nomeiam as teclas dele (Enter/[,]/[.]/setas), nunca
## o E do P1.
## CrewPrompts says what is different online.

const BOARD_RANGE_M: float = 3.2
const PUT_BACK: Dictionary[StringName, String] = {
	&"hat": "[E] Pôr o chapéu de volta",
	&"beard": "[E] Pôr a barba de volta",
}

var _p1: CharacterBody3D = null
var _p2: CharacterBody3D = null
var _broom: Node3D = null
var _has_boarded_once: bool = false


func setup(p1: CharacterBody3D, p2: CharacterBody3D,
		broom: Node3D) -> void:
	_p1 = p1
	_p2 = p2
	_broom = broom


func _flag(node: Node, method: StringName) -> bool:
	return node != null and node.has_method(method) and bool(node.call(method))
func update_prompts() -> void:
	if _p1 == null or _broom == null: return
	var hud: Node = _p1.get_node_or_null(^"PlayerHud")
	if hud == null or not hud.has_method(&"set_prompt"): return
	var anchored: bool = _flag(_broom, &"is_anchored")
	var aboard: bool = _flag(_p1, &"is_seated") or _flag(_p2, &"is_seated")
	if hud.has_method(&"set_flight_context"):
		hud.call(&"set_flight_context", aboard)
	if aboard: _has_boarded_once = true
	hud.call(&"set_prompt", _main_text(anchored), _sub_text(anchored))
func _main_text(anchored: bool) -> String:
	if _flag(_p1, &"is_tumbled"):
		return "P1 tombado — P2 ajuda com [Enter] perto"
	if not _flag(_p1, &"is_seated"):
		return _on_foot_text(anchored)
	if anchored and not _flag(_p2, &"is_seated"):
		return "[E] Desembarcar · aguardando P2 — P2 [Enter] embarca"
	return "[E] Desembarcar" if anchored else "P1: [A/D] direção · [W] acelerar · [Shift] turbo"
func _on_foot_text(anchored: bool) -> String:
	var at_broom: bool = anchored and _near_broom(_p1)
	var use: String = _use_words()
	if _holding(_p1) and at_broom and not _cargo_full():
		return "[E] Guardar no cesto (%s)" % _worth_text(_p1) \
			+ ("" if use.is_empty() else " · [F] " + use)
	if _holding(_p1):
		return "[F] %s · [E] Soltar" % ("Arremessar (segure p/ força)" if use.is_empty() else use) \
			+ (" (cesto cheio)" if at_broom else "")
	if CarryHands.of(_p1).is_helping():
		return "[E] Soltar a sua ponta da caixa"
	var piece: DetachedProp = _piece_in_reach(_p1)
	if piece != null:
		return PUT_BACK[piece.slot]
	var item: RigidBody3D = _item_in_reach(_p1)
	if item != null:
		return "[E] Ajudar a carregar" if _is_carried(item) else "[E] Pegar"
	if at_broom and _cargo_count() > 0:
		return "[E] Embarcar · [F] Tirar %s do cesto" % _top_of_basket()
	if at_broom:
		return "[E] Embarcar na vassoura"
	var thing: Interactable = Interactable.near(_p1)
	if thing != null:
		return thing.words
	if not _has_boarded_once:
		return "Chegue perto da vassoura e aperte [E] p/ embarcar"
	return ""
## What [F] does with what P1 holds instead of throwing it.
func _use_words() -> String:
	return ""
func _sub_text(anchored: bool) -> String:
	if _p2 == null:
		return ""
	var at_broom: bool = anchored and _near_broom(_p2)
	if _flag(_p2, &"is_tumbled"):
		return "P2 tombado — já levanta"
	if _flag(_p2, &"is_seated"):
		return "P2: [↑] decolar · [Enter] desembarcar · [,] campainha" if anchored \
			else "P2: [↑/↓] altitude · [Enter] freio · [,] campainha"
	if _flag(_p1, &"is_tumbled"):
		return "P2: [Enter] ajudar P1 a levantar" \
			if _p2.global_position.distance_to(_p1.global_position) <= 2.4 \
			else "P2: corra até o P1 · [Enter] ajuda a levantar"
	if _holding(_p2) and at_broom and not _cargo_full():
		return "P2: [,] guardar no cesto (%s) · [M] arremessar" % _worth_text(_p2)
	if _holding(_p2):
		return "P2: [M] arremessar (segure p/ força) · [,] soltar · [.] agachar"
	if CarryHands.of(_p2).is_helping():
		return "P2: [,] soltar a sua ponta da caixa"
	var item: RigidBody3D = _item_in_reach(_p2)
	if _is_carried(item):
		return "P2: [,] ajudar a carregar"
	if at_broom and _cargo_count() > 0:
		return "P2: [Enter] embarcar · [,] tirar %s do cesto" % _top_of_basket()
	if at_broom:
		return "P2: [Enter] embarcar · [,] pegar · [.] agachar"
	if item != null:
		return "P2: [,] pegar · [.] agachar · setas andar"
	if anchored and (_flag(_p1, &"is_seated") or not _has_boarded_once):
		return "P2: setas andar até a vassoura · [Enter] embarcar"
	return ""
func _cargo_count() -> int:
	var cargo: BroomCargo = _broom.get_node_or_null(^"BroomCargo") as BroomCargo
	return cargo.get_count() if cargo != null else 0
func _cargo_full() -> bool:
	var cargo: BroomCargo = _broom.get_node_or_null(^"BroomCargo") as BroomCargo
	return cargo != null and cargo.is_full()
func _near_broom(wizard: CharacterBody3D) -> bool:
	return wizard != null and _broom != null \
		and wizard.global_position.distance_to(_broom.global_position) < BOARD_RANGE_M
func _holding(wizard: CharacterBody3D) -> bool:
	return wizard != null and _flag(wizard.get_node_or_null(^"HandsController"), &"is_holding")
func _item_in_reach(wizard: CharacterBody3D) -> RigidBody3D:
	return (CarryHands.of(wizard) as PlayerHands).get_item_in_reach()
func _piece_in_reach(wizard: CharacterBody3D) -> DetachedProp:
	return (CarryHands.of(wizard) as PlayerHands).get_piece_in_reach()
func _is_carried(item: RigidBody3D) -> bool:
	return item != null and not item.is_in_group(&"grabbable")
func _worth_text(wizard: CharacterBody3D) -> String:
	var held: RigidBody3D = CarryHands.of(wizard).get_held_body()
	return ("%d moedas" if held is LootItem else "+%d pts") % ItemWorth.points_of(held)
## What a hand at the basket would take out.
func _top_of_basket() -> String:
	return _name_of((_broom.get_node(^"BroomCargo") as BroomCargo).get_items()[-1].body)
func _name_of(body: RigidBody3D) -> String:
	if body is LootItem:
		return (body as LootItem).data.display_name
	return "Grimório" if body is Grimoire else str(body.get_meta(&"title", "caixa"))
