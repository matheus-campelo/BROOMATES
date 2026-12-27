@abstract
class_name BroomGamesCheck
extends GamesCheck
## Base of the checks that fly the shared broom in several real games: who comes,
## what they press and what every game shows.

## The gate of M1 allows 0.5 m. At full speed a broom that only jumps from one packet
## to the next moves 0.15 m too far in a tick, so a smooth one must stay below that.
const SMOOTH_M: float = 0.1
## m/s, for what is lost in rounding positions.
const SAME_SPEED: float = 0.01
## The slots, and so the seats, of whoever flies: the operator has altitude and winch.
const PILOT: int = 0
const OPERATOR: int = 1
## In the "holders" of a report, for a crate that is in no hands.
const NOBODY: int = -1
## A walk ends by itself within 30 s, even one that something blocks (WinchProbe.WALK_TICKS
## each way).
const WALK_SEC: float = 40.0

var _probe: WinchProbe = _new_probe()


func _new_probe() -> WinchProbe:
	return WinchProbe.new()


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


## A second without moving first: the host lets nobody go more than 12 m at once.
func _stand(slot: int, there: Vector3) -> void:
	await _wait(1.0)
	_probe.stand_at.rpc_id(_net.peer_at(slot), there)
	await _until(func() -> bool: return _probe.place(slot).distance_to(there) < 0.5)


## As the host puts back whoever fell.
func _put(slot: int, there: Vector3) -> void:
	var crew: WizardCrew = _probe.crew()
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).place(crew.wizard_at(slot), there,
			GreyboxArena.Move.LAID_OUT)


## In front of a counter or a stand, where its key works.
func _put_at(slot: int, point: Interactable) -> void:
	var there: Vector3 = point.global_position + Vector3(0.0, -0.8, -0.9)
	_put(slot, there)
	await _until(func() -> bool: return _probe.own_place(slot).distance_to(there) < 0.5)


func _aim(slot: int, there: Vector3) -> void:
	_probe.look_at.rpc_id(_net.peer_at(slot), there)


## Down until the ground is near, then in short taps: faster is a hard landing. To be
## called over free ground: a broom that leans on a crate does not moor.
func _land(pilot: int) -> void:
	_press(pilot, KEY_S, true)
	await _until(func() -> bool: return _probe.broom().get_ground_clearance_m() >= 0.0)
	_press(pilot, KEY_S, false)
	await _hover()
	var broom: Broom = _probe.broom()
	var limit: int = Time.get_ticks_msec() + int(WAIT_SEC * 1000.0)
	while not broom.is_anchored() and Time.get_ticks_msec() < limit:
		await _tap(pilot, KEY_S)
		await _hover()
	_equal("moored" if broom.is_anchored() else "%.1f m up, leaning %.0f degrees on %s" % [
			broom.get_ground_clearance_m(), rad_to_deg(broom.global_basis.y.angle_to(Vector3.UP)),
			broom.get_colliding_bodies().map(func(body: Node) -> String: return body.name)],
			"moored", "the broom lands")


func _back_to_the_pad() -> void:
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_probe.broom())
	await _all_show("anchored", true, "the broom is back on its pad")


## Where the broom waits for the group: at home, or on the island they moored at.
func _pad() -> Vector3:
	return (current_scene.get_node(^"GreyboxArena") as GreyboxArena).get_broom_spawn_point()


## Steers and climbs through those places with the keys of the two seats, one player
## or two, at full throttle and with the turbo whenever it has breath, and brakes over the
## last one. A guest's keys arrive late, so it lets go of them before the broom is there.
func _fly(places: Array[Vector3], pilot: int, climber: int, wait_sec: float = 30.0,
		with_turbo: bool = true) -> void:
	# A flight ends on the brake: held here as well, it is let go of like any other key.
	var held: Array[Array] = [[climber, KEY_CTRL]]
	_hold_only(held, [])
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
		var breath: float = 0.05 if [pilot, KEY_SHIFT] in held else 0.8
		var wanted: Array[Array] = []
		if flat_m > 1.0 and absf(off) > 0.08:
			wanted.append([pilot, KEY_A if off > 0.0 else KEY_D])
		if absf(way.y) > 0.3:
			wanted.append([climber, KEY_W if way.y > 0.0 else KEY_S])
		if absf(off) > 0.5 or (is_last and flat_m < maxf(stop_m, 0.6)):
			wanted.append([climber, KEY_CTRL])
		elif flat_m > 6.0 or not is_last:
			if pilot != climber:  # alone, that key climbs and the broom speeds up by itself
				wanted.append([pilot, KEY_W])
			if with_turbo and absf(off) < 0.3 and broom.get_turbo_charge() > breath:
				wanted.append([pilot, KEY_SHIFT])
		_hold_only(wanted, held)
		held = wanted
	_hold_only([[climber, KEY_CTRL]], held)


## Each hand is a slot and its key.
func _hold_only(wanted: Array[Array], held: Array[Array]) -> void:
	for hand: Array in held + wanted:
		if (hand in wanted) != (hand in held):
			_press(hand[0], hand[1], hand in wanted)


func _flies_smoothly(how: String, seconds: float) -> void:
	_probe.forget_measures.rpc()
	await _wait(seconds)
	var correction_m: float = _probe.all_show("correction_m").max()
	var off_seat_m: float = _probe.all_show("off_seat_m").max()
	_equal([correction_m < SMOOTH_M, off_seat_m < 0.01], [true, true],
			"%s nothing jumps and nobody is off the seat (%.3f and %.4f m, now at %.1f m/s)" % [
			how, correction_m, off_seat_m, _probe.broom().linear_velocity.length()])


## Over the whole check so far: the camera and the seats read it before BroomSync runs.
func _reads_the_hosts_speed() -> void:
	var misread: float = _probe.all_show("misread").max()
	_equal(misread < SAME_SPEED, true,
			"at any point of a tick a guest reads the host's speed (%.3f m/s off at worst)" % misread)


func _hover() -> void:
	await _until(func() -> bool: return absf(_probe.broom().linear_velocity.y) < 0.2)


## From a start beside the broom's pad, until every game has that wizard aboard: a key that
## reaches a slow game in the tick it sits down counts as held from the ground (InputGate).
func _walk_aboard(slot: int) -> void:
	await _walk_to(slot, _probe.broom().global_position, 1.0, 2.6)
	_tap(slot, KEY_E)
	await _until(func() -> bool: return _probe.all_show("seats").all(
			func(seats: Array) -> bool: return slot in seats))


func _walk_to(slot: int, there: Vector3, row_m: float, near_m: float) -> void:
	_start_walk(slot, there, row_m, near_m)
	await _end_of_walk(slot)


func _start_walk(slot: int, there: Vector3, row_m: float, near_m: float) -> void:
	_probe.walk_ended = false
	_probe.walk_to.rpc_id(_net.peer_at(slot), there, row_m, near_m)


## With a limit, because the game of a player who lost the room never says so.
func _end_of_walk(slot: int) -> void:
	await _until(func() -> bool: return _probe.walk_ended, WALK_SEC)
	_equal(_probe.walk_ended, true, "the walk of player %d ends" % [slot + 1])


func _all_show(what: String, value: Variant, text: String, wait_sec: float = WAIT_SEC) -> void:
	await _until(func() -> bool: return _probe.each_shows(what, value), wait_sec)
	_equal(_probe.all_show(what), _in_each_game(value), text)


func _in_each_game(value: Variant) -> Array:
	return _probe.players().map(func(_slot: int) -> Variant: return value)


## The game of that player says it on the screen.
func _shows(slot: int, where: String, text: String) -> void:
	await _until(func() -> bool: return text in str(_probe.shown_by(slot, where)))
	var said: String = str(_probe.shown_by(slot, where))
	_equal(text if text in said else said, text, "game %d says: %s" % [slot + 1, text])


func _tap(slot: int, key: Key) -> void:
	_press(slot, key, true)
	await _wait(0.1)
	_press(slot, key, false)


## What cannot be undone asks for the key again.
func _press_twice(slot: int) -> void:
	for time: int in 2:
		await _tap(slot, KEY_E)
		await _wait(0.2)


func _press(slot: int, key: Key, down: bool) -> void:
	_probe.press.rpc_id(_net.peer_at(slot), key, down)


func _press_pad(slot: int, button: JoyButton, down: bool) -> void:
	_probe.press_pad.rpc_id(_net.peer_at(slot), button, down)
