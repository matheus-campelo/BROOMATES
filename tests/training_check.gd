extends BroomGamesCheck # seconds: 58 # green: ^TRAINING SUMMARY: [1-9][0-9]* passed, 0 failed
## One player trains at home and tries to leave without a crew.
## Intent: docs/PROGRESS.md M2.3 "Ilha-Base tambem e o Treino Livre solo (vassoura
## simplificada de piloto unico + alvos de guincho; expedicoes seguem co-op 2-4)".
## "atalho de convite": the phone of the village. Free: a fall there does not touch the
## coins that the save keeps for the group (docs/CONTRACTS.md 7.6).
## Run: godot --headless --path . --script res://tests/training_check.gd

const ALONE: int = 0
const IN_THE_PIT: Vector3 = Vector3(14.0, -1.2, 16.2)


func _play() -> void:
	await _enter_with(1)
	await _one_seat_does_it_all()
	await _the_winch_has_a_target()
	await _alone_there_is_no_expedition()
	await _the_phone_calls_a_friend()
	await _a_fall_costs_nothing()
	await _close_room()
	_finish("TRAINING")


func _one_seat_does_it_all() -> void:
	await _all_show("anchored", true, "the broom waits on its pad")
	_tap(ALONE, KEY_E)
	await _all_show("seats", [ALONE], "alone, the broom has a single seat")
	var there: Vector3 = _pad() + Vector3(4.0, 5.0, -8.0)
	await _fly([there], ALONE, ALONE)
	_equal(_probe.broom().global_position.distance_to(there) < 1.5, true,
			"and whoever sits in it climbs, steers, speeds up and brakes")


func _the_winch_has_a_target() -> void:
	_probe.look_at(_probe.crate(WinchProbe.PAD).global_position)
	await _all_show("aims", true, "the crate of the yard is in the sight")
	_probe.click()
	await _all_show("hook", Winch.State.CAUGHT, "and the same player hooks it")
	_probe.click()
	await _all_show("hook", Winch.State.STOWED, "and lets go of it")


func _alone_there_is_no_expedition() -> void:
	var game: GameManagerNode = root.get_node(^"GameManager") as GameManagerNode
	await _fly([_pad() + Vector3(0.0, 9.0, -49.0)], ALONE, ALONE)
	_press(ALONE, KEY_CTRL, false)
	await _until(func() -> bool: return "Expedição é de 2 a 4" in str(_probe.shown_by(ALONE, "denied")))
	_equal(["Expedição é de 2 a 4" in str(_probe.shown_by(ALONE, "denied")), game.phase],
			[true, GameManagerNode.PREPARATION], "leaving home alone is refused, and the night has not begun")
	await _until(func() -> bool: return _probe.broom().global_position.distance_to(_pad()) < 3.0)
	_equal(_probe.broom().global_position.distance_to(_pad()) < 3.0, true, "the broom is back at home")
	var rings: RingSequence = current_scene.get_node(^"Route/Rings") as RingSequence
	var next: Array[int] = [rings.get_next_ring_index()]
	await _all_show("anchored", true, "it waits there")
	_press(ALONE, KEY_W, true)
	await _all_show("anchored", false, "and takes off again")
	next.append(rings.get_next_ring_index())
	_equal(next, [1, 0], "the first ring, crossed before the refusal, shows the way again")
	_press(ALONE, KEY_W, false)
	await _land(ALONE)


func _the_phone_calls_a_friend() -> void:
	var village: Phone = current_scene.get_node(^"HubIsland/Phone") as Phone
	await _tap(ALONE, KEY_E)
	await _all_show("seats", [-1], "the player gets off")
	_probe.stand_at(village.to_global(Vector3(0.0, 0.1, -1.6)))
	await _shows(ALONE, "prompt", "[E] Chamar um amigo")
	await _tap(ALONE, KEY_E)
	var address: Button = village.get_node(^"Screen/Panel/Box/Rows/Room/AddressButton") as Button
	await _until(func() -> bool: return root.gui_get_focus_owner() == address)
	_equal([address.is_visible_in_tree(), address.text], [true, _net.transport.room_addresses()[0]],
			"the phone gives the address that a friend types")
	_push_key(KEY_ESCAPE)
	_equal(address.is_visible_in_tree(), false, "and hangs up")


func _a_fall_costs_nothing() -> void:
	var economy: EconomyManagerNode = root.get_node(^"EconomyManager") as EconomyManagerNode
	var before: int = economy.balance
	_probe.stand_at(IN_THE_PIT)
	await _shows(ALONE, "prompt", "grátis no treino")
	# The rescue takes as long as _all_show waits, so a slow computer would miss it.
	await _all_show("seats", [ALONE], "who falls alone comes back on the broom",
			RescueSync.RESCUE_SEC + WAIT_SEC)
	_equal(economy.balance, before, "and the group's coins stay as they were")
