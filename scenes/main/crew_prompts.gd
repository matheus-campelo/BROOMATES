class_name CrewPrompts
extends ArenaPrompts
## The prompts of an online arena: one player per screen, so they name what the
## player's own seat does, and who wants to trade seats.

const AXIS_TEXT: Dictionary[StringName, String] = {
	&"yaw": "[A/D] direção",
	&"altitude": "[W/S] altitude",
}
const VERB_TEXT: Dictionary[StringName, String] = {
	&"turbo": "[Shift] turbo",
	&"brake": "[Ctrl] freio",
	&"shield": "[F] escudo",
	&"bait": "[F] isca",
}

var _sync: BroomSync = null
var _seat: SeatController = null


func _init(sync: BroomSync) -> void:
	_sync = sync


func setup(tree: SceneTree, p1: CharacterBody3D, p2: CharacterBody3D,
		broom: Node3D) -> void:
	super(tree, p1, p2, broom)
	_seat = SeatController.of(p1)
	(p1.get_node(^"PlayerHud") as PlayerHud).set_landing_hint("")


func _main_text(anchored: bool) -> String:
	if _flag(_p1, &"is_tumbled"):
		return ""
	if not _seat.is_seated():
		return _on_foot_text(anchored)
	var words: PackedStringArray = ["[E] desembarcar"] if anchored else []
	var seat: BroomSeatData = (_broom as Broom).get_seat_definition(_seat.get_seat_index())
	if AXIS_TEXT.has(seat.axis):
		words.append(AXIS_TEXT[seat.axis])
	for verb: StringName in VERB_TEXT:
		if seat.has_verb(verb):
			words.append(_verb_text(verb))
	return " · ".join(words)


func _sub_text(_anchored: bool) -> String:
	if _sync.get_asker_slot() >= 0:
		return "Aprendiz %d quer o seu lugar · [R] aceitar" % (_sync.get_asker_slot() + 1)
	if _sync.get_asked_slot() >= 0:
		return "Esperando o Aprendiz %d trocar de lugar" % (_sync.get_asked_slot() + 1)
	return "[R] trocar de lugar" if _seat.is_seated() else ""


func _verb_text(verb: StringName) -> String:
	if verb == &"bait" and _sync.is_bait_out():
		return "isca solta"
	return _shield_text() if verb == &"shield" else VERB_TEXT[verb]


func _shield_text() -> String:
	var shield: BroomShield = (_broom as Broom).get_shield()
	if shield.is_up():
		return "escudo erguido"
	var wait_s: float = (1.0 - shield.get_charge()) * (_broom as Broom).data.shield_cooldown_s
	return VERB_TEXT[&"shield"] if wait_s <= 0.0 else "escudo em %d s" % ceili(wait_s)
