class_name ArenaPrompts
extends RefCounted
## Prompts contextuais da arena (extraido de greybox_arena.gd pelo teto
## de linhas): texto principal do P1 + subtexto do P2 por contexto,
## com as mesmas distancias dos verbos (embarque 3,2 m, grab 1,9 m,
## ajuda 2,4 m). P2 e o mesmo WizardPlayer com perfil p2_*; os prompts
## nomeiam as teclas dele (Enter/[,]/[.]/setas), nunca o E do P1.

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
	var p1_seated: bool = _flag(_p1, &"is_seated")
	var p2_seated: bool = _flag(_p2, &"is_seated")
	if hud.has_method(&"set_flight_context"):
		hud.call(&"set_flight_context", p1_seated or p2_seated)
	if p1_seated or p2_seated: _has_boarded_once = true
	var cargo: BroomCargo = _broom.get_node_or_null(^"BroomCargo") as BroomCargo
	var cargo_count: int = cargo.get_count() if cargo != null else 0
	var cargo_full: bool = cargo != null and cargo.is_full()
	var main_text: String = ""
	if _flag(_p1, &"is_tumbled"):
		main_text = "P1 tombado — P2 ajuda com [Enter] perto"
	elif p1_seated and anchored and not p2_seated:
		main_text = "[E] Desembarcar · aguardando P2 — P2 [Enter] embarca"
	elif p1_seated:
		main_text = "[E] Desembarcar" if anchored else "P1: [A/D] direção · [Shift] turbo"
	elif _holding(_p1) and anchored and _near_broom(_p1) and not cargo_full:
		main_text = "[E] Guardar no cesto (+%d pts)" % _held_value(_p1)
	elif _holding(_p1):
		main_text = "[F] Arremessar (segure p/ força) · [E] Soltar" \
			+ (" (cesto cheio)" if anchored and _near_broom(_p1) else "")
	elif anchored and _near_broom(_p1) and cargo_count > 0:
		main_text = "[E] Embarcar · [F] Tirar caixa do cesto"
	elif anchored and _near_broom(_p1):
		main_text = "[E] Embarcar na vassoura"
	elif _grabbable_near(_p1):
		main_text = "[E] Pegar"
	elif not _has_boarded_once:
		main_text = "Chegue perto da vassoura e aperte [E] p/ embarcar"
	var sub_text: String = ""
	if _flag(_p2, &"is_tumbled"):
		sub_text = "P2 tombado — já levanta"
	elif p2_seated:
		sub_text = "P2: [↑] decolar · [Enter] desembarcar · [,] campainha" if anchored \
			else "P2: [↑/↓] altitude · [Enter] freio · [,] campainha"
	elif _flag(_p1, &"is_tumbled"):
		sub_text = "P2: [Enter] ajudar P1 a levantar" \
			if _p2 != null and _p2.global_position.distance_to(_p1.global_position) <= 2.4 \
			else "P2: corra até o P1 · [Enter] ajuda a levantar"
	elif _holding(_p2) and anchored and _near_broom(_p2) and not cargo_full:
		sub_text = "P2: [,] guardar no cesto (+%d pts) · [M] arremessar" % _held_value(_p2)
	elif _holding(_p2):
		sub_text = "P2: [M] arremessar (segure p/ força) · [,] soltar · [.] agachar"
	elif _p2 != null and anchored and _near_broom(_p2) and cargo_count > 0:
		sub_text = "P2: [Enter] embarcar · [,] tirar caixa do cesto"
	elif _p2 != null and anchored and _near_broom(_p2):
		sub_text = "P2: [Enter] embarcar · [,] pegar · [.] agachar"
	elif _grabbable_near(_p2):
		sub_text = "P2: [,] pegar · [.] agachar · setas andar"
	elif _p2 != null and anchored and (p1_seated or not _has_boarded_once):
		sub_text = "P2: setas andar até a vassoura · [Enter] embarcar"
	hud.call(&"set_prompt", main_text, sub_text)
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
