@abstract
class_name RoomCheck
extends SceneTree
## Shared base of the checks that open rooms over real ENet sockets: more games
## in this process, waiting on an event, and the PASS/FAIL lines the CI reads.

const WAIT_SEC: float = 8.0
const LOCALHOST: String = "127.0.0.1"

## Free on this computer: with a fixed port, two checks running at the same time
## would walk into each other's rooms.
var _port: int = _free_port()
var _passed: int = 0
var _failed: int = 0
var _games: int = 0


func _initialize() -> void:
	_run.call_deferred()


@abstract func _run() -> void


## Another game: its NetworkManager under a multiplayer branch of its own.
func _new_game(port: int) -> NetworkManagerNode:
	_games += 1
	var branch: Node = Node.new()
	branch.name = "Game%d" % _games
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var manager: NetworkManagerNode = NetworkManagerNode.new()
	manager.name = &"NetworkManager"
	manager.transport = EnetTransport.new(port)
	branch.add_child(manager)
	return manager


## Everyone into one room, one at a time, so that slots follow the order given.
## The first one hosts.
func _gather(games: Array[NetworkManagerNode]) -> void:
	games[0].create_room()
	for guest: NetworkManagerNode in games.slice(1):
		guest.join_room(LOCALHOST)
		await _until(func() -> bool: return guest.state == &"connected")
	await _until(func() -> bool: return games[1].peer_at(games.size() - 1) != 0)


func _close_games(games: Array[NetworkManagerNode]) -> void:
	for game: NetworkManagerNode in games:
		game.leave_room()
		game.get_parent().free()


static func _free_port() -> int:
	var probe: PacketPeerUDP = PacketPeerUDP.new()
	probe.bind(0)
	var port: int = probe.get_local_port()
	probe.close()
	return port


static func press_key(key: Key, down: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)


static func press_mouse(button: MouseButton, down: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)


static func press_pad(button: JoyButton, down: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)


## Down and up at once, for menus: the window has handled it when this returns.
func _push_key(key: Key, unicode: int = 0) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key  # the game's actions are bound to the place of the key
		event.unicode = unicode
		event.pressed = pressed
		root.push_input(event)


func _push_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		root.push_input(event)


## Waits on the event, never on a fixed time: the limit only ends a broken run.
func _until(done: Callable, wait_sec: float = WAIT_SEC) -> void:
	var limit: int = Time.get_ticks_msec() + int(wait_sec * 1000.0)
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame


## Asleep and not only slow: a crate that rocks on an edge has no speed for a moment too.
func _comes_to_rest(body: RigidBody3D) -> void:
	await _until(func() -> bool: return body.sleeping)


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	if actual == expected:
		_passed += 1
		print("PASS: ", what)
	else:
		_failed += 1
		printerr("FAIL: %s: expected %s, got %s" % [what, expected, actual])


func _finish(suite: String) -> void:
	print("%s SUMMARY: %d passed, %d failed" % [suite, _passed, _failed])
	quit(0 if _failed == 0 else 1)
