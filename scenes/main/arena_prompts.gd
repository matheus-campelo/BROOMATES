class_name ArenaPrompts
extends RefCounted
## The arena's prompts: P1's line, and P2's under it. What a key does on foot comes from
## InteractDecision, which the arbiter runs too. P2 is the same WizardPlayer with the
## p2_* profile, so its line follows its own device.
## CrewPrompts says what is different online.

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
	hud.call(&"set_prompt", InputGlyphs.live.text(_main_text(anchored)),
			InputGlyphs.live.text(_sub_text(anchored)))
func _main_text(anchored: bool) -> String:
	if _flag(_p1, &"is_tumbled"):
		return tr("P1 tombado · P2 ajuda com [{p2_interact}] perto")
	if not _flag(_p1, &"is_seated"):
		return _on_foot_text(anchored)
	if not anchored:
		return tr("P1: [{p1_yaw_left}/{p1_yaw_right}] direção · [{broom_pitch_up}] acelerar · [{p1_turbo}] turbo")
	var leave: String = InteractDecision.of(_p1, InteractDecision.Press.INTERACT).line()
	return leave if _flag(_p2, &"is_seated") else leave + tr(" · P2: [{p2_interact}] embarcar")
func _on_foot_text(anchored: bool) -> String:
	if CarryHands.of(_p1).raised.is_up():
		return ""
	var use: InteractDecision = InteractDecision.of(_p1, InteractDecision.Press.INTERACT)
	var at_broom: bool = anchored and _near_broom(_p1)
	if _holding(_p1) and use.action == InteractDecision.Action.PUT_DOWN:
		var tool: String = _use_words()
		if use.target != null:
			return use.line() + ("" if tool.is_empty() else " · [{throw_use}] " + tool)
		return "[{throw_use}] %s · %s" % [tr("Arremessar (segure p/ força)") if tool.is_empty() else tool,
				use.line()] + (tr(" (cesto cheio)") if at_broom else "")
	var text: String = _joined([use.line(),
			InteractDecision.of(_p1, InteractDecision.Press.HANDS).line()])
	if text.is_empty() and not _has_boarded_once and not at_broom:
		return tr("Chegue perto da vassoura e aperte [{grab_interact}] p/ embarcar")
	return text
## What the use action does with what P1 holds instead of throwing it.
func _use_words() -> String:
	return ""
func _sub_text(anchored: bool) -> String:
	if _p2 == null:
		return ""
	if _flag(_p2, &"is_tumbled"):
		return tr("P2 tombado — já levanta")
	var use: InteractDecision = InteractDecision.of(_p2, InteractDecision.Press.INTERACT)
	if _flag(_p2, &"is_seated"):
		return tr("P2: [{p2_alt_up}] decolar · %s · [{p2_bell}] campainha") % use.line() if anchored \
				else tr("P2: [{p2_alt_up}/{p2_alt_down}] altitude · [{p2_winch}] freio · [{p2_bell}] campainha")
	if _flag(_p1, &"is_tumbled"):
		if use.action == InteractDecision.Action.ASSIST:
			return "P2: " + use.line()
		if use.action == InteractDecision.Action.NONE:
			return tr("P2: corra até o P1 · [{p2_interact}] ajuda a levantar")
	var hands: InteractDecision = InteractDecision.of(_p2, InteractDecision.Press.HANDS)
	if _holding(_p2) and hands.target != null:
		return tr("P2: %s · [{p2_throw}] arremessar") % hands.line()
	if _holding(_p2):
		return tr("P2: [{p2_throw}] arremessar (segure p/ força) · %s · [{p2_crouch}] agachar") % hands.line()
	var text: String = _joined([use.line(), hands.line()])
	if text.is_empty():
		var is_due: bool = anchored and (_flag(_p1, &"is_seated") or not _has_boarded_once)
		return tr("P2: {p2_move_left}{p2_move_forward}{p2_move_back}{p2_move_right} andar até a vassoura · [{p2_interact}] embarcar") \
				if is_due and use.action == InteractDecision.Action.NONE else ""
	if use.action == InteractDecision.Action.BOARD and hands.action == InteractDecision.Action.NONE:
		text += tr(" · [{p2_crouch}] agachar")
	elif use.action == InteractDecision.Action.NONE and hands.action in [
			InteractDecision.Action.GRAB, InteractDecision.Action.PUT_BACK]:
		text += tr(" · [{p2_crouch}] agachar · {p2_move_left}{p2_move_forward}{p2_move_back}{p2_move_right} andar")
	return "P2: " + text
func _joined(lines: Array[String]) -> String:
	return " · ".join(lines.filter(func(line: String) -> bool: return not line.is_empty()))
func _near_broom(wizard: CharacterBody3D) -> bool:
	return wizard != null and _broom != null \
		and wizard.global_position.distance_to(_broom.global_position) < Reaches.BROOM_M
func _holding(wizard: CharacterBody3D) -> bool:
	return wizard != null and _flag(wizard.get_node_or_null(^"HandsController"), &"is_holding")
