extends BroomGamesCheck
## Two players fly the broom: the guest hooks a crate and they tow it, then they hoist
## another one through a shop's torn roof. Then four, for the horn.
## Intent: docs/PROGRESS.md M1.4 "operador dispara, engata alvo da layer winch_target,
## reboca com forca de mola simulada no host; a caixa compartilhada e vista igual por
## todos os clientes. Modo Guindaste e Buzina Arcana", and docs/GDD.md 3.2 for whose
## each of them is.
## Run: godot --headless --path . --script res://tests/winch_sync_check.gd

const GATE_M: float = 0.5
const ROOF_M: float = 3.4
const PILOT: int = 0
const OPERATOR: int = 1


func _play() -> void:
	await _enter_with(2)
	await _the_guest_hooks_a_crate()
	await _they_tow_it()
	await _letting_go_leaves_it_there()
	await _the_crane_waits_over_the_roof()
	await _the_crate_comes_out_of_the_roof()
	await _each_control_has_its_seat()
	await _land(OPERATOR)
	await _enter_with(4)
	await _the_pilot_of_four_has_the_horn()
	_reads_the_hosts_speed()
	await _close_room()
	_finish("WINCH SYNC")


func _the_guest_hooks_a_crate() -> void:
	_tap(PILOT, KEY_E)
	await _all_show("seats", [PILOT, -1], "the host steers")
	_tap(OPERATOR, KEY_E)
	await _all_show("seats", [PILOT, OPERATOR], "the guest has the altitude and the winch")
	_press(OPERATOR, KEY_CTRL, true)
	_press(OPERATOR, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > 2.6)
	_press(OPERATOR, KEY_W, false)
	await _hover()
	_aim(OPERATOR, Vector3(0.0, 6.0, -10.0))
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("tools", ["fired"], "a shot at nothing flies out in every game")
	await _all_show("hook", Winch.State.STOWED, "and comes back")
	_equal(_probe.all_show("tools"), [["fired"], ["fired"]], "with nothing on it")
	for slot: int in [PILOT, OPERATOR]:
		_aim(slot, _crate(WinchProbe.PAD))
	await _until(func() -> bool: return _probe.shown_by(OPERATOR, "aims"))
	_equal(_probe.all_show("aims"), [false, true], "both look at the crate, and the ring is on the operator's screen only")
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("hook", Winch.State.CAUGHT, "the hook holds the crate in every game")


func _they_tow_it() -> void:
	var before: Vector3 = _crate(WinchProbe.PAD)
	_probe.forget_crates()
	_press(OPERATOR, KEY_CTRL, false)
	_press(PILOT, KEY_SHIFT, true)
	await _until(func() -> bool: return _crate(WinchProbe.PAD).distance_to(before) > 8.0)
	_press(PILOT, KEY_SHIFT, false)
	_press(OPERATOR, KEY_CTRL, true)
	_equal(_crate(WinchProbe.PAD).distance_to(before) > 8.0, true,
			"the crate follows the broom (%.1f m)" % _crate(WinchProbe.PAD).distance_to(before))
	await _all_show("hook", Winch.State.CAUGHT, "still on the hook")
	_equal(_probe.worst_off_path_m < GATE_M, true,
			"along the same way in every game (%.2f m off at worst)" % _probe.worst_off_path_m)


func _letting_go_leaves_it_there() -> void:
	await _hover()
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("tools", ["fired", "fired", "caught", "let go"], "the same click lets go of it")
	await _comes_to_rest(_probe.crate(WinchProbe.PAD))
	var there: Vector3 = _crate(WinchProbe.PAD)
	await _fly_to(_crate(WinchProbe.SHOP) + Vector3.UP * 7.0)
	_equal(_crate(WinchProbe.PAD).distance_to(there) < 0.05, true,
			"and it stays behind where it came to rest (%.3f m away)" % _crate(WinchProbe.PAD).distance_to(there))
	_equal(_apart(WinchProbe.PAD) < SyncProbe.SAME_PLACE_M, true,
			"in the same place in every game (%.3f m)" % _apart(WinchProbe.PAD))


func _the_crane_waits_over_the_roof() -> void:
	_tap(PILOT, KEY_SPACE)
	await _all_show("crane", true, "the pilot hovers as a crane, in every game")
	_press(OPERATOR, KEY_CTRL, false)
	await _until(_stands_still)
	var there: Vector3 = _probe.broom().global_position
	_probe.broom().apply_central_impulse(Vector3(1.5, 0.0, 1.0) * _probe.broom().mass)
	await _until(func() -> bool: return _probe.broom().global_position.distance_to(there) > 0.1)
	_equal(_probe.broom().global_position.distance_to(there) > 0.1, true, "a gust pushes it")
	await _until(func() -> bool:
		return _stands_still() and _probe.broom().global_position.distance_to(there) < 0.05)
	_equal(_probe.broom().global_position.distance_to(there) < 0.05, true,
			"and it goes back to its place (%.3f m)" % _probe.broom().global_position.distance_to(there))


func _the_crate_comes_out_of_the_roof() -> void:
	var over: Vector3 = _probe.broom().global_position
	_probe.forget_crates()
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _until(func() -> bool: return _lowest(WinchProbe.SHOP) > ROOF_M)
	_equal(_lowest(WinchProbe.SHOP) > ROOF_M, true,
			"the hook lifts the crate out through the roof in every game (%.1f m up)" % _lowest(WinchProbe.SHOP))
	_equal(_probe.broom().global_position.distance_to(over) < 0.04, true,
			"and the broom bears the weight (%.2f m)" % _probe.broom().global_position.distance_to(over))
	_tap(PILOT, KEY_SPACE)
	await _all_show("crane", false, "the pilot flies on")
	await _fly_to(Vector3(-4.0, 6.0, 8.0))
	_equal([_probe.all_show("hook"), _lowest(WinchProbe.SHOP) > 1.0], [[Winch.State.CAUGHT, Winch.State.CAUGHT], true],
			"with the crate hanging from the nose")
	_equal(_probe.worst_off_path_m < GATE_M, true,
			"on the same way in every game (%.2f m off at worst)" % _probe.worst_off_path_m)
	_probe.click.rpc_id(_net.peer_at(OPERATOR))
	await _all_show("hook", Winch.State.STOWED, "and is let go")


func _each_control_has_its_seat() -> void:
	_probe.click.rpc_id(_net.peer_at(PILOT))
	await _shows(PILOT, "denied", "O guincho é de outro assento")
	_tap(OPERATOR, KEY_SPACE)
	await _shows(OPERATOR, "denied", "Quem paira a vassoura é o assento da direção")
	_tap(PILOT, KEY_H)
	await _shows(PILOT, "denied", "A buzina é do piloto, com quatro a bordo")
	_equal([_probe.all_show("hook"), _probe.all_show("crane")], [[0, 0], [false, false]], "and nothing happens")


func _the_pilot_of_four_has_the_horn() -> void:
	await _all_show("seats", [PILOT, OPERATOR, -1, -1], "two more seats on the ground")
	for slot: int in [2, 3]:
		await _walk_aboard(slot)
		await _until(func() -> bool: return _probe.shown_by(0, "seats")[slot] == slot)
	await _all_show("seats", [0, 1, 2, 3], "four aboard")
	_tap(2, KEY_H)
	await _shows(2, "denied", "A buzina é do piloto, com quatro a bordo")
	await _tap(PILOT, KEY_H)
	await _until(func() -> bool: return _horns() == [1, 1, 1, 1])
	_equal(_horns(), [1, 1, 1, 1], "the pilot's horn sounds once in every game")
	_tap(PILOT, KEY_H)
	await _shows(PILOT, "denied", "A buzina ainda está tomando fôlego")
	_equal(_horns(), [1, 1, 1, 1], "and needs its breath back")


func _stands_still() -> bool:
	return _probe.broom().linear_velocity.length() < 0.01


func _horns() -> Array:
	return _probe.all_show("tools").map(func(heard: Array) -> int: return heard.count("horn"))


## Steers and climbs there with the keys of the two seats, and brakes over it. The
## guest's keys arrive late, so it lets go of them before the broom is there.
func _fly_to(there: Vector3) -> void:
	var keys: Dictionary[Key, int] = {KEY_A: PILOT, KEY_D: PILOT, KEY_SHIFT: PILOT,
			KEY_W: OPERATOR, KEY_S: OPERATOR, KEY_CTRL: OPERATOR}
	var held: Dictionary[Key, bool] = {}
	var limit: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limit:
		await physics_frame
		var broom: Broom = _probe.broom()
		var way: Vector3 = there - broom.global_position
		way.y -= broom.linear_velocity.y * 0.6
		var flat_m: float = Vector2(way.x, way.z).length()
		if flat_m < 0.8 and absf(way.y) < 0.4 and broom.linear_velocity.length() < 0.4:
			break
		var off: float = angle_difference(broom.global_rotation.y, atan2(-way.x, -way.z))
		var stop_m: float = broom.linear_velocity.length() * 0.9
		var wanted: Dictionary[Key, bool] = {
			KEY_A: flat_m > 1.0 and off > 0.08, KEY_D: flat_m > 1.0 and off < -0.08,
			KEY_SHIFT: flat_m > 6.0 and absf(off) < 0.3,
			KEY_W: way.y > 0.3, KEY_S: way.y < -0.3,
			KEY_CTRL: flat_m < stop_m or flat_m < 0.6 or absf(off) > 0.5}
		for key: Key in keys:
			if wanted[key] != held.get(key, false):
				held[key] = wanted[key]
				_press(keys[key], key, wanted[key])
	for key: Key in keys:
		_press(keys[key], key, key == KEY_CTRL)


func _aim(slot: int, there: Vector3) -> void:
	_probe.look_at.rpc_id(_net.peer_at(slot), there)


func _crate(index: int) -> Vector3:
	return _probe.crate(index).global_position


func _lowest(index: int) -> float:
	return _probe.all_show("crates").map(func(places: Array) -> float: return places[index].y).min()


func _apart(index: int) -> float:
	return _probe.all_show("crates").map(func(places: Array) -> float:
		return places[index].distance_to(_crate(index))).max()
