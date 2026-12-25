class_name ArenaPrompts
extends RefCounted
## Prompts contextuais da arena (extraido de greybox_arena.gd pelo teto
## de linhas): texto principal do P1 + subtexto do P2 por contexto,
## com as mesmas distancias dos verbos (embarque 3,2 m, grab 1,9 m,
## ajuda 2,4 m). P2 e o mesmo WizardPlayer com perfil p2_*; os prompts
## nomeiam as teclas dele (Enter/[,]/[.]/setas), nunca o E do P1.
## CrewPrompts says what is different online.

const BOARD_RANGE_M: float = 3.2

var _tree: SceneTree = null
var _p1: CharacterBody3D = null
var _p2: CharacterBody3D = null
var _broom: Node3D = null
var _has_boarded_once: bool = false


func setup(tree: SceneTree, p1: CharacterBody3D, p2: CharacterBody3D,
		broom: Node3D) -> void:
	_tree = tree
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
	return "[E] Desembarcar" if anchored else "P1: [A/D] direção · [Shift] turbo"
func _on_foot_text(anchored: bool) -> String:
	var at_broom: bool = anchored and _near_broom(_p1)
	if _holding(_p1) and at_broom and not _cargo_full():
		return "[E] Guardar no cesto (+%d pts)" % _held_value(_p1)
	if _holding(_p1):
		return "[F] Arremessar (segure p/ força) · [E] Soltar" \
			+ (" (cesto cheio)" if at_broom else "")
	if at_broom and _cargo_count() > 0:
		return "[E] Embarcar · [F] Tirar caixa do cesto"
	if at_broom:
		return "[E] Embarcar na vassoura"
	if _grabbable_near(_p1):
		return "[E] Pegar"
	var thing: Interactable = Interactable.near(_p1)
	if thing != null:
		return thing.words
	if not _has_boarded_once:
		return "Chegue perto da vassoura e aperte [E] p/ embarcar"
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
		return "P2: [,] guardar no cesto (+%d pts) · [M] arremessar" % _held_value(_p2)
	if _holding(_p2):
		return "P2: [M] arremessar (segure p/ força) · [,] soltar · [.] agachar"
	if at_broom and _cargo_count() > 0:
		return "P2: [Enter] embarcar · [,] tirar caixa do cesto"
	if at_broom:
		return "P2: [Enter] embarcar · [,] pegar · [.] agachar"
	if _grabbable_near(_p2):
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
func _grabbable_near(wizard: CharacterBody3D) -> bool:
	if wizard == null: return false
	for node: Node in _tree.get_nodes_in_group(&"grabbable"):
		var item: Node3D = node as Node3D
		if item != null and item.global_position.distance_to(wizard.global_position) < 1.9:
			return true
	return false

## Valor da caixa na mao, espelhando BroomCargo.get_score (meta
## score_value vence; pesada 150, leve 50) sem acoplar ao cesto.
func _held_value(wizard: CharacterBody3D) -> int:
	var hands: Node = wizard.get_node_or_null(^"HandsController") \
			if wizard != null else null
	if hands == null or not hands.has_method(&"get_held_body"): return 0
	var body: RigidBody3D = hands.call(&"get_held_body") as RigidBody3D
	if body == null: return 0
	return int(body.get_meta(&"score_value",
			150 if bool(body.get_meta(&"heavy", false)) else 50))
