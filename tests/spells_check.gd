extends SpellGamesCheck # seconds: 74 # green: ^SPELLS SUMMARY: [1-9][0-9]* passed, 0 failed
## Two players and then a third with the spells: they copy the four, spend the charges of
## the first three on each other, on crates and on the book, and are left with none. What
## the fourth does has a check of its own (magnet_check).
## Intent: docs/GDD.md 3.4 for what each spell does to friends, crates and the book ("fogo
## amigo físico sempre ativo", "rouba o assento seguro", "gravidade reduzida por 6s") and
## for short rests or charges per raid, 3.3 for a charge per copy, for the torn pages and
## for magic as a rescue of the book, and docs/CONTRACTS.md 7 for a host that decides.
## Run: godot --headless --path . --script res://tests/spells_check.gd

const EDGE_OF_THE_PIT: Vector3 = Vector3(12.5, 0.05, 9.4)
const NORTH_OF_THE_EDGE: Vector3 = Vector3(12.5, 0.05, 6.4)
## A jump without magic is 6.2 m/s against 18 m/s²: a metre.
const JUMP_M: float = 1.07
## At how many altars the guest copies each spell. The island may have more of them.
const COPIES: Dictionary[String, int] = {SWAP: 2, PUSH: 2, FLOAT: 1, MAGNET: 1}


func _play() -> void:
	await _enter_with(2)
	await _without_a_charge_nothing_is_cast()
	await _each_copy_and_each_page_is_a_charge()
	await _a_swap_trades_places_and_then_rests()
	await _who_enters_later_has_the_same_charges()
	await _a_swap_takes_the_safe_seat()
	await _a_changed_game_casts_nothing()
	await _a_swap_saves_who_falls()
	await _a_swap_rescues_the_book()
	await _a_push_throws_a_friend_off_the_edge()
	await _a_push_moves_a_heavy_crate()
	await _a_friend_floats_for_six_seconds()
	await _nobody_in_the_aim_floats_the_caster()
	await _a_new_night_starts_over()
	await _close_room()
	_finish("SPELLS")


func _without_a_charge_nothing_is_cast() -> void:
	_put(CASTER, HERE)
	_put(HOST, THERE)
	await _click(CASTER)
	await _shows(CASTER, "denied", "Sem carga de magia")
	_equal("[Clique direito]" in str(_probe.shown_by(CASTER, "prompt")), false, "and offers no spell")


func _each_copy_and_each_page_is_a_charge() -> void:
	await _take_from(CASTER, _pedestal() + Vector3(0.0, 0.1, 2.5))
	await _held_by(CASTER, "the guest takes the book")
	var copied: Array[String] = []
	for altar: int in _altars.size():
		var spell: String = (_altars[altar] as SpellAltar).spell.display_name
		if copied.count(spell) == COPIES[spell]:
			continue
		copied.append(spell)
		_put_beside_altar(CASTER, altar)
		await _until(func() -> bool: return _state_of(altar) == DARK)
	await _has_left(CASTER, SWAP, 2, "the first spell copied is in hand, with a charge from each altar")
	await _tap(CASTER, KEY_R)
	await _has_left(CASTER, FLOAT, 1, "R brings the next one, copied once")
	await _tap(CASTER, KEY_R)
	await _has_left(CASTER, MAGNET, 1, "then the fourth, copied once too")
	await _tap(CASTER, KEY_R)
	await _has_left(CASTER, PUSH, 2, "and the last, copied twice")
	await _tap(CASTER, KEY_Q)
	await _tap(CASTER, KEY_Q)
	_economy.pages = {&"swap": 2, &"unstable_levitation": 2, &"telekinetic_push": 2}
	_economy.equip_page(&"swap")
	_economy.equip_page(&"unstable_levitation")
	await _has_left(CASTER, FLOAT, 3, "a page equipped for the night brings its two charges")
	await _tap(CASTER, KEY_Q)
	await _has_left(CASTER, SWAP, 4, "to every spell on one")
	await _all_show("page", "%s\n4 cargas · 112 moedas\n\u2060\n%s\n2 cargas · 112 moedas\n\u2060\n%s\n3 cargas · 70 moedas\n\u2060\n%s\n1 carga · 70 moedas" % [
			SWAP, PUSH, FLOAT, MAGNET], "the book says so in every game")
	await _tap(CASTER, KEY_E)
	await _held_by(NOBODY, "nobody has to hold it to cast")


func _a_swap_trades_places_and_then_rests() -> void:
	_put(CASTER, HERE)
	_put(HOST, THERE)
	await _aim_at(CASTER, HOST)
	await _until(func() -> bool: return _probe.shown_by(CASTER, "marked") == "Aprendiz 1")
	_equal(_probe.all_show("marked"), [NOTHING, "Aprendiz 1"],
			"a ring marks the friend, on the caster's screen alone")
	await _click(CASTER)
	await _stands_at(CASTER, THERE, "the caster is where the friend was")
	await _stands_at(HOST, HERE, "and the friend where the caster was")
	await _has_left(CASTER, SWAP, 3, "for one charge")
	await _shows(CASTER, "prompt", " em 2 s")
	await _aim_at(CASTER, HOST)
	await _click(CASTER)
	await _shows(CASTER, "denied", "Sua magia ainda está recarregando")
	await _wait(0.3)
	await _stands_at(CASTER, THERE, "so that nobody moves")
	await _has_left(CASTER, SWAP, 3, "nor pays")
	await _only_a_fall_is_heard()


## The ask: a swap plays no abyss sound, and a fall still does, on guests as on the host
## (CONTRACTS 12).
func _only_a_fall_is_heard() -> void:
	await _all_show("abyss", 0, "no game hears the abyss for a swap")
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_probe.broom())
	await _all_show("abyss", 1, "every game hears the broom that the abyss gives back")


func _who_enters_later_has_the_same_charges() -> void:
	await _enter_with(3)
	await _has_left(LATE, PUSH, 2, "who enters later has what the group has")
	await _tap_pad(LATE, JOY_BUTTON_RIGHT_SHOULDER)
	await _has_left(LATE, SWAP, 3, "RB of a gamepad brings the next spell")
	await _tap_pad(LATE, JOY_BUTTON_LEFT_SHOULDER)
	await _has_left(LATE, PUSH, 2, "and LB the one before")


func _a_swap_takes_the_safe_seat() -> void:
	_probe.broom().claim_seat(_probe.wizard())
	await _all_show("seats", [HOST, -1, -1], "the host sits in the broom's first seat")
	var beside: Vector3 = _pad() + Vector3(5.0, 0.0, 1.5)
	_put(CASTER, beside)
	await _aim_at(CASTER, HOST)
	await _cast(SWAP)
	await _all_show("seats", [CASTER, -1, -1], "a swap gives that seat to the caster in every game")
	await _stands_at(HOST, beside, "and leaves the friend out there")


func _a_changed_game_casts_nothing() -> void:
	await _wait(3.0)
	var probe: SpellProbe = _probe as SpellProbe
	probe.cast_anyway.rpc_id(_net.peer_at(CASTER))
	probe.cheat_at_spells.rpc_id(_net.peer_at(CASTER), _net.peer_at(LATE))
	await _wait(0.6)
	_equal([_probe.all_show("seats"), _probe.all_show("floating")],
			[_in_each_game([CASTER, -1, -1]), _in_each_game([])], "from a seat nobody casts, whatever they send")
	await _has_left(LATE, PUSH, 2, "and forged charges are not the group's")
	await _tap(CASTER, KEY_E)
	await _all_show("seats", [-1, -1, -1], "the caster gets off the broom")


func _a_swap_saves_who_falls() -> void:
	_put(CASTER, EDGE_OF_THE_PIT)
	_put(LATE, OVER_THE_PIT + Vector3.BACK * 2.0)  # in sight, and not under the floor's edge
	await _all_show("falls", _falls(LATE, RescueSync.Fall.GLIDING), "a friend falls into the pit")
	await _aim_at(CASTER, LATE)
	await _cast(SWAP)
	await _all_show("falls", _falls(CASTER, RescueSync.Fall.GLIDING), "a swap puts the caster there instead")
	await _stands_at(LATE, EDGE_OF_THE_PIT, "and the friend safe at the edge")


func _a_swap_rescues_the_book() -> void:
	_put(CASTER, EDGE_OF_THE_PIT)
	_drop(UNDER_THE_PIT)
	await _floats("the book falls")
	await _shows(CASTER, "prompt", "[Clique direito] " + SWAP)
	await _aim_at_place(CASTER, _book())
	await _cast(SWAP)
	await _all_show("clock", "", "a swap is a rescue")
	await _until(func() -> bool: return _book().distance_to(EDGE_OF_THE_PIT) < 1.0)
	_equal(_book().distance_to(EDGE_OF_THE_PIT) < 1.0, true, "that leaves it where the caster stood")
	await _all_show("falls", _falls(CASTER, RescueSync.Fall.GLIDING), "while the caster falls for it")


func _a_push_throws_a_friend_off_the_edge() -> void:
	_put(CASTER, NORTH_OF_THE_EDGE)
	_put(LATE, EDGE_OF_THE_PIT + Vector3.BACK * 0.2)
	await _until(func() -> bool: return _probe.own_place(LATE).z > 9.0)
	CarryHands.of(_probe.crew().wizard_at(LATE)).grab_body(_probe.crate(WinchProbe.BOOK))
	await _held_by(LATE, "a friend holds the book at the edge")
	await _tap(CASTER, KEY_Q)
	await _aim_at(CASTER, LATE)
	await _cast(PUSH)
	await _until(func() -> bool: return _probe.count(LATE, "tumbled", true) == 3)
	_equal([_probe.count(LATE, "tumbled", true), _probe.count(LATE, "hat", false)], [3, 3],
			"a push knocks the friend over and the hat off in every game")
	await _held_by(NOBODY, "the book leaves their hands")
	await _until(func() -> bool: return _book().z > EDGE_OF_THE_PIT.z + 5.0)
	_equal(_book().z > EDGE_OF_THE_PIT.z + 5.0, true, "and flies the way of the push")
	await _all_show("falls", _falls(LATE, RescueSync.Fall.GLIDING), "and they go down the pit")
	_put(LATE, THERE)  # before the group pays for a rescue
	await _has_left(CASTER, PUSH, 1, "for one charge")


func _a_push_moves_a_heavy_crate() -> void:
	var crate: Vector3 = _probe.crate(WinchProbe.PAD).global_position
	_put(CASTER, crate + Vector3(0.0, 0.1 - crate.y, 3.0))
	await _aim_at_place(CASTER, crate)
	await _shows(CASTER, "prompt", "[Clique direito] " + PUSH)
	(_probe as SpellProbe).pull_trigger.rpc_id(_net.peer_at(CASTER))
	await _until(func() -> bool: return _probe.all_show("crates").all(func(crates: Array) -> bool:
		return crates[WinchProbe.PAD].distance_to(crate) > 1.5))
	_equal(_probe.all_show("crates").map(func(crates: Array) -> bool:
		return crates[WinchProbe.PAD].z < crate.z - 1.5), _in_each_game(true),
			"with RT of a gamepad a push sends the heavy crate away in every game")


func _a_friend_floats_for_six_seconds() -> void:
	_put(CASTER, HERE)
	await _aim_at(CASTER, LATE)
	# Issue 100: the last push used RT. Aiming alone does not switch back to the mouse.
	await _cast(FLOAT + " ×3", "RT")
	await _all_show("floating", [LATE], "a friend floats in every game")
	var start: int = Engine.get_physics_frames()
	var popped_m: float = await _highest(LATE, 1.6)
	var jumped_m: float = await _jump(LATE, 2.0)
	_equal([popped_m > JUMP_M * 1.8, jumped_m > JUMP_M * 2.4], [true, true],
			"pops up (%.2f m) and jumps three times as high (%.2f m)" % [popped_m, jumped_m])
	await _all_show("floating", [], "until it wears off")
	var seconds: float = float(Engine.get_physics_frames() - start) / Engine.physics_ticks_per_second
	_equal(absf(seconds - 6.0) < 0.3, true, "after 6 s (%.2f)" % seconds)
	await _wait(0.8)
	jumped_m = await _jump(LATE, 0.8)
	_equal(jumped_m < JUMP_M * 1.2, true, "and a jump is a jump again (%.2f m)" % jumped_m)


func _nobody_in_the_aim_floats_the_caster() -> void:
	await _aim_at_place(CASTER, HERE + Vector3(0.0, 9.0, 6.0))
	await _cast("%s em você ×2" % FLOAT)
	await _all_show("floating", [CASTER], "with nobody in the aim the caster floats")


func _a_new_night_starts_over() -> void:
	_game.start_night(1, 2)
	await _all_show("page", "Em branco", "a new night has a blank book")
	await _has_left(CASTER, FLOAT, 2, "the pages are charged again")
	await _tap(CASTER, KEY_R)
	await _has_left(CASTER, SWAP, 2, "and with only two spells left, R goes round them")
