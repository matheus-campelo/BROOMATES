extends BroomGamesCheck
## Three players and then a fourth pass the shared crate around: in hands, thrown,
## in the broom's basket, dropped by who falls over or leaves.
## Intent: docs/PROGRESS.md M1.4 "a caixa compartilhada e vista igual por todos os
## clientes (host-autoridade, interpolacao)", docs/CONTRACTS.md 7 (only the host
## decides; its gate for M1 allows 0.5 m between two games), and docs/PROGRESS.md M2.7c
## "faiscas em impacto fragil >4 m/s", which every game shows without a message for it.
## Run: godot --headless --path . --script res://tests/crate_sync_check.gd

const GATE_M: float = 0.5
## A heavy one is carried 1.25 m in front of the chest.
const ARMS_M: float = 1.4
const NOBODY: int = -1


func _play() -> void:
	await _enter_with(3)
	await _a_guest_picks_it_up()
	await _the_throw_lands_in_one_place()
	await _only_one_of_two_gets_it()
	await _it_goes_in_the_basket()
	await _enter_with(4)
	await _who_enters_later_sees_it_there()
	await _somebody_else_takes_it_out()
	await _who_falls_drops_it()
	await _nothing_is_lost_over_the_edge()
	await _a_changed_game_gets_nothing()
	await _who_leaves_drops_it()
	_reads_the_hosts_speed()
	await _close_room()
	_finish("CRATE SYNC")


func _a_guest_picks_it_up() -> void:
	await _walk_to(1, _crate(), 1.4, 1.7)
	await _tap(1, KEY_E)
	await _held_by(1, "a guest picks the crate up and every game shows it in those hands")
	await _wait(0.5)
	_probe.forget_crates()
	_press(1, KEY_A, true)
	await _wait(1.0)
	_press(1, KEY_A, false)
	_equal(_probe.worst_off_hands_m < ARMS_M, true,
			"carried around it stays in them (%.2f m from the chest)" % _probe.worst_off_hands_m)
	await _is_in_one_place("when they stop")


func _the_throw_lands_in_one_place() -> void:
	var before: Vector3 = _crate()
	_probe.forget_crates()
	_press(1, KEY_F, true)
	await _wait(0.5)
	_press(1, KEY_F, false)
	await _held_by(NOBODY, "thrown, it is in nobody's hands")
	await _until(func() -> bool: return _crate().distance_to(before) > 2.0)
	_equal(_crate().distance_to(before) > 2.0, true, "and flies (%.1f m)" % _crate().distance_to(before))
	await _is_in_one_place("once it lies still")
	_equal(_probe.worst_off_path_m < GATE_M, true,
			"and flew the same way there (%.2f m off at worst)" % _probe.worst_off_path_m)
	var first: Array = _probe.all_show("sparks").map(func(sparks: Array) -> Vector3:
		return sparks.front() if not sparks.is_empty() else Vector3.INF)
	_equal(first.map(func(at: Vector3) -> bool: return at.distance_to(first[0]) < GATE_M),
			_in_each_game(true), "every game shows the sparks where it hit (%s)" % [first])


func _only_one_of_two_gets_it() -> void:
	for slot: int in [1, 2]:
		await _walk_to(slot, _crate(), 1.2, 1.7)
	_tap(1, KEY_E)
	await _tap(2, KEY_E)
	await _until(func() -> bool: return _probe.shown_by(0, "holders")[WinchProbe.PAD] != NOBODY)
	var winner: int = _probe.shown_by(0, "holders")[WinchProbe.PAD]
	await _held_by(winner, "two at once: one of them has it")
	_equal(winner in [1, 2], true, "one of the two who asked")
	await _shows(3 - winner, "denied", "Outro aprendiz pegou a caixa primeiro")
	if winner == 2:
		await _tap(2, KEY_E)
		await _held_by(NOBODY, "put down again")
		await _tap(1, KEY_E)
	await _held_by(1, "the first one has it")


func _it_goes_in_the_basket() -> void:
	await _walk_to(1, _probe.broom().global_position, 1.2, 2.4)
	await _tap(1, KEY_E)
	await _all_show("basket", [WinchProbe.PAD], "beside the broom it goes in the basket, in every game")


func _who_enters_later_sees_it_there() -> void:
	await _all_show("basket", [WinchProbe.PAD], "who enters later finds it in the basket")
	await _is_in_one_place("in the basket")


func _somebody_else_takes_it_out() -> void:
	await _walk_to(3, _probe.broom().global_position, 1.2, 2.4)
	await _tap(3, KEY_F)
	await _held_by(3, "another player takes it out")
	await _all_show("basket", [], "and the basket is empty in every game")


## Away from the broom, which would otherwise be nearer than the crate.
func _who_falls_drops_it() -> void:
	await _walk_to(3, _probe.broom().global_position + Vector3(7.0, 0.0, 0.0), 0.5, 1.0)
	var sparks: Array = _probe.all_show("sparks").duplicate(true)
	_probe.tumble.rpc_id(_net.peer_at(3))
	await _held_by(NOBODY, "whoever falls over drops it, in every game")
	await _until(func() -> bool: return _probe.count(3, "tumbled", false) == 4)
	await _is_in_one_place("on the floor")
	_equal(_probe.all_show("sparks"), sparks, "and a fall from the hands, 3.3 m/s, sparks in no game")


func _nothing_is_lost_over_the_edge() -> void:
	var arena: GreyboxArena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	var hat: DetachedProp = get_nodes_in_group(&"detached_cosmetic").front() as DetachedProp
	var lost: Array[RigidBody3D] = [_probe.crate(WinchProbe.PAD), hat]
	for body: RigidBody3D in lost:
		body.global_position = Vector3(arena.reach.position.x - 1.0, 1.0, 0.0)
	await _until(func() -> bool: return lost.all(func(body: RigidBody3D) -> bool:
		return arena.is_position_inside_bounds(body.global_position)))
	_equal(lost.map(func(body: RigidBody3D) -> bool:
		return arena.is_position_inside_bounds(body.global_position)), [true, true],
			"what falls off the arena comes back, crates and hats")
	await _is_in_one_place("back again")


func _a_changed_game_gets_nothing() -> void:
	var places: Array = _probe.shown_by(0, "crates")
	_probe.stand_at.rpc_id(_net.peer_at(2), Vector3(12.0, 0.1, 16.0))
	await _wait(0.5)
	_probe.cheat_at_crates.rpc_id(_net.peer_at(2), _net.peer_at(1))
	await _wait(0.6)
	_equal([_probe.all_show("holders"), _probe.all_show("basket")],
			[_in_each_game([NOBODY, NOBODY]), _in_each_game([])], "forged messages give nobody a crate")
	_equal(_off_the_host(places) < SyncProbe.SAME_PLACE_M, true, "nor move one")
	# There is a ramp between them, which may stop it.
	_probe.stand_at.rpc_id(_net.peer_at(3), Vector3(_crate().x - 2.5, 0.1, _crate().z))
	await _until(func() -> bool: return _probe.place(3).distance_to(_crate()) < 3.0)
	await _walk_to(3, _crate(), 1.0, 1.4)
	for time: int in 3:  # E takes the hat and the beard first if they came back there too
		if _probe.shown_by(3, "holders")[WinchProbe.PAD] == NOBODY:
			await _tap(3, KEY_E)
			await _until(func() -> bool: return _probe.shown_by(3, "holders")[WinchProbe.PAD] == 3, 1.0)
	await _held_by(3, "asked for from beside it, the same message works")
	_probe.throw_nowhere.rpc_id(_net.peer_at(3))
	await _wait(0.4)
	await _held_by(3, "a throw without numbers is no throw")


func _who_leaves_drops_it() -> void:
	_probe.crash_game.rpc_id(_net.peer_at(3))
	await _until(func() -> bool: return _probe.players().size() == 3, 20.0)
	await _held_by(NOBODY, "whoever is gone holds nothing")
	await _until(func() -> bool: return _crate().y < 0.6)
	await _is_in_one_place("where they stood")
	_equal([_crate().y > 0.4, _crate().y < 0.6], [true, true], "and it lies on the floor")


func _held_by(slot: int, text: String) -> void:
	await _all_show("holders", [slot, NOBODY], text)


func _is_in_one_place(when: String) -> void:
	await _until(func() -> bool: return _apart_now() < SyncProbe.SAME_PLACE_M)
	_equal(_apart_now() < SyncProbe.SAME_PLACE_M, true,
			"%s every game shows it in the same place (%.3f m apart)" % [when, _apart_now()])


func _apart_now() -> float:
	return _probe.all_show("crates").map(_off_the_host).max()


func _off_the_host(places: Array) -> float:
	var there: Array = _probe.shown_by(0, "crates")
	return range(places.size()).map(func(index: int) -> float:
		return (places[index] as Vector3).distance_to(there[index])).max()


func _in_each_game(value: Variant) -> Array:
	return _probe.players().map(func(_slot: int) -> Variant: return value)


func _crate() -> Vector3:
	return _probe.crate(WinchProbe.PAD).global_position
