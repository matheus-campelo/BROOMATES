extends BroomGamesCheck # seconds: 58 # green: ^CRATE SYNC SUMMARY: [1-9][0-9]* passed, 0 failed
## Three players and then a fourth pass the shared crate around: in hands, thrown,
## in the broom's basket, between two of them, dropped by who falls over or leaves.
## Intent: docs/PROGRESS.md M1.4 "a caixa compartilhada e vista igual por todos os
## clientes (host-autoridade, interpolacao)" and M2.9 "carregamento compartilhado por 2
## restaura velocidade/estabilidade", docs/CONTRACTS.md 7 (only the host decides; its
## gate for M1 allows 0.5 m between two games), and docs/PROGRESS.md M2.7c
## "faiscas em impacto fragil >4 m/s", which every game shows without a message for it.
## Run: godot --headless --path . --script res://tests/crate_sync_check.gd

const GATE_M: float = 0.5
## A heavy one is carried 1.25 m in front of the chest.
const ARMS_M: float = 1.4
## How far a prompt that forgets where the hands point would still offer a crate.
const NEAR_M: float = 1.9
const HELP_TEXT: String = "[E] Ajudar a carregar"


func _play() -> void:
	await _enter_with(3)
	await _a_guest_picks_it_up()
	await _the_throw_lands_in_one_place()
	await _two_carry_what_three_want()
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


## GDD 3.3: two hands and slow, and carried by two it gets its speed back.
func _two_carry_what_three_want() -> void:
	for slot: int in 3:
		await _walk_to(slot, _crate(), 1.2, 1.7)
	await _tap(0, KEY_E)
	await _held_by(0, "the host has it")
	await _the_screen_offers_what_e_does()
	_tap(1, KEY_E)
	await _tap(2, KEY_E)
	await _until(func() -> bool: return _probe.shown_by(0, "helpers")[WinchProbe.PAD] != NOBODY)
	var helper: int = _probe.shown_by(0, "helpers")[WinchProbe.PAD]
	await _all_show("helpers", [helper, NOBODY, NOBODY], "two more at once: one of them has its other end, in every game")
	_equal(helper in [1, 2], true, "one of the two who asked")
	await _shows(3 - helper, "denied", "Outro aprendiz pegou a caixa primeiro")
	var together: float = await _slowest_of([0, helper], KEY_W)
	await _all_show("helpers", [helper, NOBODY, NOBODY], "walking side by side neither lets go")
	await _tap(helper, KEY_E)
	await _all_show("helpers", [NOBODY, NOBODY, NOBODY], "the helper lets go of its end")
	await _held_by(0, "and the host still has it")
	await _tap(0, KEY_E)
	await _held_by(NOBODY, "put down again")
	await _walk_to(1, _crate(), 1.2, 1.7)
	await _tap(1, KEY_E)
	await _held_by(1, "a guest has it")
	var alone: float = await _slowest_of([1], KEY_S)
	_equal(together > alone * 1.25, true,
			"two walk faster with it than one alone (%.1f and %.1f m/s)" % [together, alone])


## A prompt that measured only the distance, up to NEAR_M, offered it to a back turned on
## the crate, and E then answered that there was no broom near.
func _the_screen_offers_what_e_does() -> void:
	await _shows(1, "prompt", HELP_TEXT)
	var side: Vector3 = _probe.own_place(1) - _crate()
	var away: Key = KEY_D if side.x > 0.0 else KEY_A
	_press(1, away, true)
	await _until(func() -> bool: return HELP_TEXT not in str(_probe.shown_by(1, "prompt")))
	var off_m: float = _probe.own_place(1).distance_to(_crate())
	_press(1, away, false)
	_equal(off_m < NEAR_M, true,
			"with the back to it (%.1f m) the screen no longer offers it" % off_m)
	await _walk_to(1, _crate(), 1.2, 1.5)
	await _shows(1, "prompt", HELP_TEXT)


## How fast the slowest of them walks there on its own screen, once on its way
## and before the next wall.
func _slowest_of(walkers: Array, key: Key) -> float:
	for slot: int in walkers:
		_press(slot, key, true)
	await _wait(0.3)
	var from: Array = walkers.map(_probe.own_place)
	var since: int = Time.get_ticks_msec()
	await _wait(0.7)
	var metres: Array = range(walkers.size()).map(func(index: int) -> float:
		return _probe.own_place(walkers[index]).distance_to(from[index]))
	var seconds: float = (Time.get_ticks_msec() - since) / 1000.0
	for slot: int in walkers:
		_press(slot, key, false)
	return metres.min() / seconds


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
	await _falls_while_lifting_it()


## While it still rises from the floor: the faller's screen lets go at once and shows the
## host's copy late, still on its way up, which is no hit.
func _falls_while_lifting_it() -> void:
	var sparks: Array = _probe.all_show("sparks").duplicate(true)
	for time: int in 4:
		await _walk_to(3, _crate(), 1.0, 1.4)
		await _pick_up(3)
		_probe.tumble.rpc_id(_net.peer_at(3))
		await _held_by(NOBODY, "dropped by a fall right after the pick-up")
		await _until(func() -> bool: return _probe.count(3, "tumbled", false) == 4)
	_equal(_probe.all_show("sparks"), sparks, "four such falls spark in no game")


## E takes the hat and the beard first if they came back there too.
func _pick_up(slot: int) -> void:
	for time: int in 3:
		if _probe.shown_by(slot, "holders")[WinchProbe.PAD] == NOBODY:
			await _tap(slot, KEY_E)
			await _until(func() -> bool:
				return _probe.shown_by(slot, "holders")[WinchProbe.PAD] == slot, 1.0)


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
			[_in_each_game([NOBODY, NOBODY, NOBODY]), _in_each_game([])], "forged messages give nobody a crate")
	_equal(_off_the_host(places) < SyncProbe.SAME_PLACE_M, true, "nor move one")
	# There is a ramp between them, which may stop it.
	_probe.stand_at.rpc_id(_net.peer_at(3), Vector3(_crate().x - 2.5, 0.1, _crate().z))
	await _until(func() -> bool: return _probe.place(3).distance_to(_crate()) < 3.0)
	await _walk_to(3, _crate(), 1.0, 1.4)
	await _pick_up(3)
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
	await _all_show("holders", [slot, NOBODY, NOBODY], text)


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


func _crate() -> Vector3:
	return _probe.crate(WinchProbe.PAD).global_position
