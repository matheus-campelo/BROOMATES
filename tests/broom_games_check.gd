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


## Down until the ground is near, then in short taps: faster is a hard landing.
func _land(pilot: int) -> void:
	_press(pilot, KEY_S, true)
	await _until(func() -> bool: return _probe.broom().get_ground_clearance_m() >= 0.0)
	_press(pilot, KEY_S, false)
	await _hover()
	while not _probe.broom().is_anchored():
		await _tap(pilot, KEY_S)
		await _hover()
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_probe.broom())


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
