class_name CrewPrompts
extends ArenaPrompts
## The prompts of an online arena: one player per screen, so they name what the
## player's own seat does, and who wants to trade seats.
##
## BroomSync writes here what only it knows. This script must not name BroomSync:
## the two would hold each other, and the engine then frees neither at exit.

const AXIS_TEXT: Dictionary[StringName, String] = {
	&"yaw": "[{p1_yaw_left}/{p1_yaw_right}] direção",
	&"altitude": "[{broom_pitch_up}/{broom_pitch_down}] altitude",
	&"yaw_altitude": "[{p1_yaw_left}/{p1_yaw_right}] direção · [{broom_pitch_up}/{broom_pitch_down}] altitude",
	&"yaw_throttle": "[{p1_yaw_left}/{p1_yaw_right}] direção · [{broom_pitch_up}] acelerar",
	&"throttle": "[{broom_pitch_up}] acelerar",
	&"nw_se": "[{broom_pitch_up}/{p1_yaw_left}] sobe à esquerda · [{broom_pitch_down}/{p1_yaw_right}] desce à direita",
	&"ne_sw": "[{broom_pitch_up}/{p1_yaw_right}] sobe à direita · [{broom_pitch_down}/{p1_yaw_left}] desce à esquerda",
	&"up_left": "[{broom_pitch_up}] sobe · [{p1_yaw_left}] esquerda",
	&"down_right": "[{broom_pitch_down}] desce · [{p1_yaw_right}] direita",
}
const HOLD_TEXT: Dictionary[StringName, String] = {
	&"nw_se": "[{broom_pitch_up}+{p1_yaw_right}] segura",
	&"ne_sw": "[{broom_pitch_up}+{p1_yaw_left}] segura",
}
const VERB_TEXT: Dictionary[StringName, String] = {
	&"turbo": "[{p1_turbo}] turbo",
	&"brake": "[{broom_brake}] freio",
	&"shield": "[{broom_action_primary}] escudo",
	&"bait": "[{broom_action_primary}] isca",
	&"winch": "[{broom_winch}] guincho",
	&"horn": "[{broom_horn}] buzina",
}

## The slot of whoever wants this player's seat, or -1.
var asker_slot: int = -1
## The slot of whoever this player is waiting for, or -1.
var asked_slot: int = -1
var bait_out: bool = false
## What a falling player reads instead of everything else. RescueSync writes it.
var fall_lines: PackedStringArray = ["", ""]
## The spell that a player on foot has ready, if any. SpellSync writes it.
var spell_line: String = ""
## What came in the contract, until this player reads it or gets aboard. NightSale
## writes it.
var stamps_line: String = ""

var _has_read_contract: bool = false
var _seat: SeatController = null


func setup(p1: CharacterBody3D, p2: CharacterBody3D,
		broom: Node3D) -> void:
	super(p1, p2, broom)
	_seat = SeatController.of(p1)
	(p1.get_node(^"PlayerHud") as PlayerHud).set_landing_hint("")


func _main_text(anchored: bool) -> String:
	if not fall_lines[0].is_empty():
		return fall_lines[0]
	if _flag(_p1, &"is_tumbled"):
		return ""
	if not _seat.is_seated():
		return _on_foot_text(anchored)
	var words: PackedStringArray = []
	var leave: InteractDecision = InteractDecision.of(_p1, InteractDecision.Press.INTERACT)
	if leave.action == InteractDecision.Action.LEAVE:
		words.append(leave.line().to_lower())
	var seat: BroomSeatData = (_broom as Broom).get_seat_definition(_seat.get_seat_index())
	if AXIS_TEXT.has(seat.axis):
		words.append(tr(AXIS_TEXT[seat.axis]))
	if HOLD_TEXT.has(seat.axis) and not anchored:
		words.append(tr(HOLD_TEXT[seat.axis]))
	if not _is_line_full(seat):
		words.append_array(_verb_words(seat))
	if seat.drives_axis(&"yaw") and not anchored:
		words.append(tr("[{broom_crane}] soltar") if (_broom as Broom).get_crane().is_on()
				else tr("[{broom_crane}] pairar"))
	return " · ".join(words)


func _on_foot_text(anchored: bool) -> String:
	var hands: CarryHands = CarryHands.of(_p1)
	if hands.raised.is_up():
		return ""
	var altar: SpellAltar = SpellAltar.near(_p1)
	var use: InteractDecision = InteractDecision.of(_p1, InteractDecision.Press.INTERACT)
	if hands.get_held_body() is Grimoire and use.action == InteractDecision.Action.PUT_DOWN:
		if altar != null and altar.state == SpellAltar.State.COPYING:
			return tr("Copiando %s: fique perto do altar") % tr(altar.spell.display_name)
		if use.target != null:
			return use.line() + tr(" · [{inspect_grimoire}] Ler")
		return tr("[{inspect_grimoire}] Ler · [{throw_use}] Arremessar · ") + use.line()
	var text: String = super(anchored)
	if text == "" and altar != null and altar.state == SpellAltar.State.LIT:
		return tr("Traga o Grimório para copiar %s") % tr(altar.spell.display_name)
	return text


func _use_words() -> String:
	var held: LootItem = CarryHands.of(_p1).get_held_body() as LootItem
	return "" if held == null else held.use_words()


func _sub_text(_anchored: bool) -> String:
	if asker_slot >= 0:
		return tr("Aprendiz %d quer o seu lugar · [{broom_seat_swap}] aceitar") % (asker_slot + 1)
	if asked_slot >= 0:
		return tr("Esperando o Aprendiz %d trocar de lugar") % (asked_slot + 1)
	if not _seat.is_seated():
		if not fall_lines[0].is_empty():
			return fall_lines[1]
		var page: RaisedPage.Page = CarryHands.of(_p1).raised.page
		if page == RaisedPage.Page.CONTRACT:
			_has_read_contract = true
			stamps_line = ""
			return ""
		if not stamps_line.is_empty():
			return stamps_line
		if not spell_line.is_empty():
			return spell_line
		return (tr("[{inspect_contract}] Contrato da Guilda") if not _has_read_contract
				and page == RaisedPage.Page.NONE else "")
	stamps_line = ""
	var words: PackedStringArray = []
	var seat: BroomSeatData = (_broom as Broom).get_seat_definition(_seat.get_seat_index())
	if _is_line_full(seat):
		words.append_array(_verb_words(seat))
	if (_broom as Broom).group_size > 1:
		words.append(tr("[{broom_seat_swap}] trocar de lugar"))
	return " · ".join(words)


## Two ways to steer take the whole first line, so the verbs move to the second.
func _is_line_full(seat: BroomSeatData) -> bool:
	return " · " in str(AXIS_TEXT.get(seat.axis, ""))


func _is_pulling() -> bool:
	return (_broom as Broom).get_crew().get_pulls().is_on()


func _verb_words(seat: BroomSeatData) -> PackedStringArray:
	var words: PackedStringArray = []
	for verb: StringName in VERB_TEXT:
		if seat.has_verb(verb):
			words.append(_verb_text(verb))
	return words


func _verb_text(verb: StringName) -> String:
	if verb == &"turbo" and _is_pulling():
		return tr("[{p1_turbo}] acelerar, juntos turbo")
	if verb == &"bait" and bait_out:
		return tr("isca solta")
	if verb == &"winch" and (_broom as Broom).get_winch().get_state() == Winch.State.CAUGHT:
		return tr("[{broom_winch}] soltar o gancho")
	return _shield_text() if verb == &"shield" else tr(VERB_TEXT[verb])


func _shield_text() -> String:
	var shield: BroomShield = (_broom as Broom).get_shield()
	if shield.is_up():
		return tr("escudo erguido")
	var wait_s: float = (1.0 - shield.get_charge()) * (_broom as Broom).data.shield_cooldown_s
	return tr(VERB_TEXT[&"shield"]) if wait_s <= 0.0 else tr("escudo em %d s") % ceili(wait_s)
