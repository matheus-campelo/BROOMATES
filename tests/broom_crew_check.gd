extends BroomGamesCheck
## Three players, then four: the seats that the bigger groups have, a landing that
## throws them all off, and somebody who goes home in the air.
## Intent: docs/PROGRESS.md M1.3 "grupos de 2, 3 e 4 embarcam com a divisao
## eixo/verbo do GDD 3.2, Escudo frontal e Isca arremessavel", and docs/CONTRACTS.md
## 7 (a guest who leaves does not end the session).
## Run: godot --headless --path . --script res://tests/broom_crew_check.gd


func _play() -> void:
	await _enter_with(3)
	await _the_third_seat_has_the_shield()
	await _enter_with(4)
	await _the_fourth_seat_has_the_bait()
	await _a_hard_landing_throws_everybody_off()
	await _who_leaves_frees_the_seat()
	await _close_room()
	_finish("BROOM CREW")


## GDD 3.2, group of 3: seat 3 has the shield.
func _the_third_seat_has_the_shield() -> void:
	_tap(0, KEY_E)
	await _all_show("seats", [0, -1, -1], "three players have three seats")
	_tap(1, KEY_E)
	await _walk_aboard(2)
	await _all_show("seats", [0, 1, 2], "the third gets the third one")
	_tap(2, KEY_F)
	await _all_show("shield", true, "its F raises the shield in every game")
	await _all_show("shield", false, "for a moment")
	_tap(2, KEY_F)
	await _shows(2, "denied", "O escudo ainda está recarregando")
	_equal(_probe.shown_by(0, "denied"), "", "only who asked is told no")


## GDD 3.2, group of 4: seat 4 has the bait.
func _the_fourth_seat_has_the_bait() -> void:
	await _all_show("seats", [0, 1, 2, -1], "on the ground a fourth seat comes at once")
	await _walk_aboard(3)
	await _all_show("seats", [0, 1, 2, 3], "and the fourth gets it")
	await _until(_everybody_sits)
	_equal(_everybody_sits(), true, "everybody sits on a saddle, not in the air over it")
	await _until(_names_are_apart)
	_equal(_names_are_apart(), true, "no name is written over another, seen from behind")
	_tap(3, KEY_F)
	await _all_show("bait", true, "its F throws the bait in every game")
	await _until(func() -> bool: return _probe.all_show("squawks").min() >= 2)
	_equal(_probe.all_show("squawks").min() >= 2, true, "which hops and squawks in every game")
	_tap(3, KEY_F)
	await _shows(3, "denied", "A isca ainda está solta por aí")
	await _all_show("bait", false, "until it runs down")


func _everybody_sits() -> bool:
	return _probe.all_show("over_saddle_m").all(func(gaps: Array) -> bool:
		return gaps.size() == 4 and gaps.min() > 0.0 and gaps.max() < 0.3)


## A name is 0.2 m tall.
func _names_are_apart() -> bool:
	return _probe.all_show("name_heights").all(func(heights: Array) -> bool:
		return range(1, heights.size()).all(func(seat: int) -> bool:
			return absf(heights[seat] - heights[seat - 1]) > 0.2))


func _a_hard_landing_throws_everybody_off() -> void:
	_press(2, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > 5.0)
	_press(2, KEY_W, false)
	_press(2, KEY_S, true)
	await _all_show("hits", ["hard landing"], "every game sees the broom crash down")
	_press(2, KEY_S, false)
	await _all_show("seats", [-1, -1, -1, -1], "nobody is left aboard")
	for slot: int in 4:
		await _until(func() -> bool: return _probe.count(slot, "tumbled", true) == 4)
		_equal(_probe.count(slot, "tumbled", true), 4, "wizard %d falls over in every game" % (slot + 1))


func _who_leaves_frees_the_seat() -> void:
	await _until(func() -> bool: return range(4).all(func(slot: int) -> bool:
		return _probe.count(slot, "tumbled", false) == 4))
	var there: Vector3 = _probe.broom().global_position
	for slot: int in 4:  # the host puts them back beside the broom, as after a fall
		var beside: Vector3 = Vector3(1.6 * (1 - 2 * (slot % 2)), 0.0, 1.2 * (slot / 2) - 0.6)
		(current_scene.get_node(^"GreyboxArena") as GreyboxArena).place_wizard(
				_probe.crew().wizard_of(_net.peer_at(slot)), there + beside)
	await _until(_probe.at_rest)
	for slot: int in 4:
		for time: int in 3:  # the first E may pick up a hat that fell there
			if _probe.shown_by(0, "seats")[slot] != slot:
				await _tap(slot, KEY_E)
				await _until(func() -> bool: return _probe.shown_by(0, "seats")[slot] == slot, 1.0)
	await _all_show("seats", [0, 1, 2, 3], "everybody gets back on, in the order they come")
	_press(2, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > 2.0)
	_probe.close_game.rpc_id(_net.peer_at(2))
	await _until(func() -> bool: return _probe.players().size() == 3)
	await _all_show("seats", [0, 1, -1, 3], "the seat of a game that closed is free, the others fly on")
