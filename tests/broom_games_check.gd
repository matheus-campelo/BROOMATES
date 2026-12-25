@abstract
class_name BroomGamesCheck
extends GamesCheck
## Base of the checks that fly the shared broom in several real games: who comes,
## what they press and what every game shows.

## The gate of M1 allows 0.5 m. At full speed a broom that only jumps from one packet
## to the next moves 0.15 m too far in a tick, so a smooth one must stay below that.
const SMOOTH_M: float = 0.1
## The slots, and so the seats, of whoever flies: the operator has altitude and winch.
const PILOT: int = 0
const OPERATOR: int = 1

var _probe: WinchProbe = WinchProbe.new()


func _add_probe() -> void:
	_probe.name = &"Probe"
	root.add_child(_probe)


func _enter_with(players: int) -> void:
	for slot: int in range(_probe.players().size(), players):
		await _open_game(slot)
	if current_scene.scene_file_path != SyncProbe.ONLINE_PATH:
		current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.games_showing(players) == players, ARENA_SEC)


## Up into a hover, with the brake on.
func _take_off() -> void:
	_press(OPERATOR, KEY_CTRL, true)
	_press(OPERATOR, KEY_W, true)
	await _until(func() -> bool: return _probe.all_show("height").min() > 2.6)
	_press(OPERATOR, KEY_W, false)
	await _hover()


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


## Down until the ground is near, then in short taps: faster is a hard landing.
func _land(pilot: int) -> void:
	_press(pilot, KEY_S, true)
	await _until(func() -> bool: return _probe.broom().get_ground_clearance_m() >= 0.0)
	_press(pilot, KEY_S, false)
	await _hover()
	while not _probe.broom().is_anchored():
		await _tap(pilot, KEY_S)
		await _hover()


func _back_to_the_pad() -> void:
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_probe.broom())
	await _all_show("anchored", true, "the broom is back on its pad")


## Where the broom waits for the group: at home, or on the island they moored at.
func _pad() -> Vector3:
	return (current_scene.get_node(^"GreyboxArena") as GreyboxArena).get_broom_spawn_point()


## Steers and climbs through those places with the keys of the two seats, one player
## or two, with the turbo whenever it has breath, and brakes over the last one. A
## guest's keys arrive late, so it lets go of them before the broom is there.
func _fly(places: Array[Vector3], pilot: int, climber: int, wait_sec: float = 30.0) -> void:
	var keys: Dictionary[Key, int] = {KEY_A: pilot, KEY_D: pilot, KEY_SHIFT: pilot,
			KEY_W: climber, KEY_S: climber, KEY_CTRL: climber}
	var held: Dictionary[Key, bool] = {}
	var limit: int = Time.get_ticks_msec() + int(wait_sec * 1000.0)
	while Time.get_ticks_msec() < limit:
		await physics_frame
		var broom: Broom = _probe.broom()
		var way: Vector3 = places[0] - broom.global_position
		var flat_m: float = Vector2(way.x, way.z).length()
		var is_last: bool = places.size() == 1
		if not is_last and flat_m < 2.0:
			places.pop_front()
			continue
		way.y -= broom.linear_velocity.y * 0.6
		if flat_m < 0.8 and absf(way.y) < 0.4 and broom.linear_velocity.length() < 0.4:
			break
		var off: float = angle_difference(broom.global_rotation.y, atan2(-way.x, -way.z))
		var stop_m: float = broom.linear_velocity.length() * 0.9
		var breath: float = 0.05 if held.get(KEY_SHIFT, false) else 0.8
		var wanted: Dictionary[Key, bool] = {
			KEY_A: flat_m > 1.0 and off > 0.08, KEY_D: flat_m > 1.0 and off < -0.08,
			KEY_SHIFT: (flat_m > 6.0 or not is_last) and absf(off) < 0.3 and broom.get_turbo_charge() > breath,
			KEY_W: way.y > 0.3, KEY_S: way.y < -0.3,
			KEY_CTRL: (is_last and (flat_m < stop_m or flat_m < 0.6)) or absf(off) > 0.5}
		for key: Key in keys:
			if wanted[key] != held.get(key, false):
				held[key] = wanted[key]
				_press(keys[key], key, wanted[key])
	for key: Key in keys:
		_press(keys[key], key, key == KEY_CTRL)


func _flies_smoothly(how: String, seconds: float) -> void:
	_probe.forget_measures.rpc()
	await _wait(seconds)
	var correction_m: float = _probe.all_show("correction_m").max()
	var off_seat_m: float = _probe.all_show("off_seat_m").max()
	_equal([correction_m < SMOOTH_M, off_seat_m < 0.01], [true, true],
			"%s nothing jumps and nobody is off the seat (%.3f and %.4f m, now at %.1f m/s)" % [
			how, correction_m, off_seat_m, _probe.broom().linear_velocity.length()])


func _hover() -> void:
	await _until(func() -> bool: return absf(_probe.broom().linear_velocity.y) < 0.2)


## From a start beside the broom's pad.
func _walk_aboard(slot: int) -> void:
	await _walk_to(slot, _probe.broom().global_position, 1.0, 2.6)
	_tap(slot, KEY_E)


func _walk_to(slot: int, there: Vector3, row_m: float, near_m: float) -> void:
	_probe.walk_to.rpc_id(_net.peer_at(slot), there, row_m, near_m)
	await _probe.arrived


func _all_show(what: String, value: Variant, text: String) -> void:
	await _until(func() -> bool: return _probe.each_shows(what, value))
	_equal(_probe.all_show(what), _probe.players().map(func(_slot: int) -> Variant: return value), text)


## The game of that player says it on the screen.
func _shows(slot: int, where: String, text: String) -> void:
	await _until(func() -> bool: return text in str(_probe.shown_by(slot, where)))
	_equal(text in str(_probe.shown_by(slot, where)), true, "game %d says: %s" % [slot + 1, text])


func _tap(slot: int, key: Key) -> void:
	_press(slot, key, true)
	await _wait(0.1)
	_press(slot, key, false)


func _press(slot: int, key: Key, down: bool) -> void:
	_probe.press.rpc_id(_net.peer_at(slot), key, down)
