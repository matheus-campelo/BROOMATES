@abstract
class_name BroomGamesCheck
extends GamesCheck
## Base of the checks that fly the shared broom in several real games: who comes,
## what they press and what every game shows.

var _probe: BroomProbe = BroomProbe.new()


func _add_probe() -> void:
	_probe.name = &"Probe"
	root.add_child(_probe)


func _enter_with(players: int) -> void:
	for slot: int in range(_probe.players().size(), players):
		_open_game()
	await _until(func() -> bool: return _probe.players().size() == players)
	if current_scene.scene_file_path != SyncProbe.ONLINE_PATH:
		current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.games_showing(players) == players)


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


func _hover() -> void:
	await _until(func() -> bool: return absf(_probe.broom().linear_velocity.y) < 0.2)


## From a start beside the broom's pad, forward and then sideways.
func _walk_aboard(slot: int) -> void:
	var there: Vector3 = _probe.broom().global_position
	var aside: Key = KEY_D if _probe.place(slot).x < there.x else KEY_A
	_press(slot, KEY_W, true)
	await _until(func() -> bool: return _probe.place(slot).z < there.z + 1.0)
	_press(slot, KEY_W, false)
	_press(slot, aside, true)
	await _until(func() -> bool: return _probe.place(slot).distance_to(there) < 2.6)
	_press(slot, aside, false)
	_tap(slot, KEY_E)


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
