extends BroomGamesCheck
## Two players share the broom, and a third finds them flying.
## Intent: docs/PROGRESS.md M1.3 "divisao eixo/verbo do GDD 3.2, incluindo troca de
## assento em voo; passageiros travam no assento; clientes interpolam a vassoura",
## and docs/CONTRACTS.md 7 (only the host decides).
## Run: godot --headless --path . --script res://tests/broom_sync_check.gd

## The gate of M1 allows 0.5 m. At this speed a broom that only jumps from one packet
## to the next moves 0.15 m too far in a tick, so a smooth one must stay below that.
const SMOOTH_M: float = 0.1


func _play() -> void:
	await _enter_with(2)
	await _the_second_climbs()
	await _it_flies_smoothly()
	await _the_first_steers()
	await _they_trade_seats_in_the_air()
	await _enter_with(3)
	await _the_third_finds_the_broom_flying()
	await _a_stranger_cannot_touch_it()
	await _close_room()
	_finish("BROOM SYNC")


## GDD 3.2, group of 2: seat 1 steers and has the turbo, seat 2 has the altitude.
func _the_second_climbs() -> void:
	_tap(0, KEY_E)
	await _all_show("seats", [0, -1], "the first to press E sits in seat 1")
	_tap(1, KEY_E)
	await _all_show("seats", [0, 1], "the guest gets the seat that is left")
	_press(1, KEY_W, true)
	_press(1, KEY_D, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > 6.0)
	_press(1, KEY_W, false)
	_press(1, KEY_D, false)
	_equal([_probe.all_show("height").min() > 6.0, _farthest_heading() < 0.05], [true, true],
			"seat 2 climbs and cannot steer")
	await _hover()


func _it_flies_smoothly() -> void:
	_press(0, KEY_SHIFT, true)
	await _all_show("turbo", true, "the turbo of seat 1 is seen in every game")
	await _flies_smoothly("straight ahead", 2.0)
	_press(0, KEY_D, true)
	await _flies_smoothly("in a curve", 1.5)
	_press(0, KEY_D, false)
	_press(0, KEY_SHIFT, false)
	_press(1, KEY_CTRL, true)  # from here on it stands still, or it would drift out of the arena
	await _flies_smoothly("braking", 1.5)


func _the_first_steers() -> void:
	var height: float = _probe.broom().global_position.y
	var heading: float = _probe.all_show("heading").max()
	_press(0, KEY_W, true)
	_press(0, KEY_A, true)
	await _until(func() -> bool: return _probe.all_show("heading").min() > heading + 0.5)
	_press(0, KEY_W, false)
	_press(0, KEY_A, false)
	_equal([_probe.all_show("heading").min() > heading + 0.5, absf(_probe.broom().global_position.y - height) < 1.0],
			[true, true], "seat 1 steers and cannot climb")


func _flies_smoothly(how: String, seconds: float) -> void:
	_probe.forget_measures.rpc()
	await _wait(seconds)
	var correction_m: float = _probe.all_show("correction_m").max()
	var off_seat_m: float = _probe.all_show("off_seat_m").max()
	_equal([correction_m < SMOOTH_M, off_seat_m < 0.01], [true, true],
			"%s nothing jumps and nobody is off the seat (%.3f and %.4f m, now at %.1f m/s)" % [
			how, correction_m, off_seat_m, _probe.broom().linear_velocity.length()])


## GDD 3.2 "Troca de assento em voo": permitted, and only if both want it.
func _they_trade_seats_in_the_air() -> void:
	_probe.forget_measures.rpc()
	_tap(0, KEY_R)
	await _shows(1, "prompt", "Aprendiz 1 quer o seu lugar · [R] aceitar")
	await _shows(0, "prompt", "Esperando o Aprendiz 2 trocar de lugar")
	_equal(_probe.all_show("seats"), [[0, 1], [0, 1]], "asking does not take the seat")
	_tap(1, KEY_R)
	await _all_show("seats", [1, 0], "accepting trades the seats in every game")
	_press(1, KEY_CTRL, false)
	_press(0, KEY_CTRL, true)
	await _all_show("slid", true, "both slide over")
	await _all_show("sliding", false, "and settle")
	var height: float = _probe.broom().global_position.y
	_press(0, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > height + 1.0)
	_press(0, KEY_W, false)
	_equal(_probe.all_show("height").min() > height + 1.0, true, "the controls went with the seats")


func _the_third_finds_the_broom_flying() -> void:
	await _all_show("seats", [1, 0], "who enters later sees who is aboard")
	_equal(_probe.all_show("anchored"), [false, false, false], "and the seats wait for the landing")


func _a_stranger_cannot_touch_it() -> void:
	var heading: float = _probe.broom().global_rotation.y
	_probe.cheat_at_broom.rpc_id(_net.peer_at(2), _net.peer_at(1))
	await _wait(1.0)
	_equal([_probe.all_show("seats"), _probe.all_show("hits"), absf(_probe.broom().global_rotation.y - heading) < 0.05],
			[[[1, 0], [1, 0], [1, 0]], [[], [], []], true], "forged messages change nothing in any game")
	var height: float = _probe.broom().global_position.y
	_press(0, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > height + 1.0)
	_press(0, KEY_W, false)
	_equal(_probe.all_show("height").min() > height + 1.0, true, "and every game goes on seeing where the broom flies")


func _farthest_heading() -> float:
	return _probe.all_show("heading").map(func(yaw: float) -> float: return absf(yaw)).max()
