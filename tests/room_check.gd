@abstract
class_name RoomCheck
extends SceneTree
## Shared base of the checks that open rooms over real ENet sockets: more games
## in this process, waiting on an event, and the PASS/FAIL lines the CI reads.

const WAIT_SEC: float = 8.0
## CONTRACTS 7.1: a game that crashed is missed within this.
const NOTICED_SEC: float = 12.0
const LOCALHOST: String = "127.0.0.1"
## The enemies that every night puts on the island.
const NIGHTLY: Array[EnemyData] = [preload("res://data/enemies/pigeon.tres"),
		preload("res://data/enemies/inspector.tres"), preload("res://data/enemies/mannequin.tres")]

## Free on this computer: with a fixed port, two checks running at the same time
## would walk into each other's rooms.
var _port: int = _free_port()
var _passed: int = 0
var _failed: int = 0
var _games: int = 0
## What the signals of each _logged_game said, in order.
var _logs: Dictionary[NetworkManagerNode, Array] = {}
var _routes: NightRoutes = NightRoutes.new()


func _initialize() -> void:
	if not _has_night_enemies():
		for data: EnemyData in NIGHTLY:
			data.per_night = 0
	if not _has_route_effects():
		_routes.calm()
	_run.call_deferred()


@abstract func _run() -> void


## They would steal the hats, and stamp and throw the wizards, that other checks are about.
func _has_night_enemies() -> bool:
	return false


## Every night is on some route, drawn at random, which would change its loot, its enemies and
## its light under the checks that are about something else.
func _has_route_effects() -> bool:
	return false


## Another game: its NetworkManager under a multiplayer branch of its own. Two with
## the same credential are the same player, and one without is a player of its own:
## the numbers of LocalIdentity are for the whole computer, and once other checks hold
## them all, every game of this process would be the same player.
func _new_game(port: int, credential: String = "") -> NetworkManagerNode:
	_games += 1
	var branch: Node = Node.new()
	branch.name = "Game%d" % _games
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var manager: NetworkManagerNode = NetworkManagerNode.new()
	manager.name = &"NetworkManager"
	manager.transport = EnetTransport.new(port, str(branch.name) if credential.is_empty() else credential)
	branch.add_child(manager)
	return manager


func _logged_game(credential: String = "") -> NetworkManagerNode:
	var manager: NetworkManagerNode = _new_game(_port, credential)
	var lines: Array[String] = []
	_logs[manager] = lines
	manager.connection_state_changed.connect(func(state: StringName) -> void:
		lines.append("state %s" % state))
	manager.seed_synced.connect(func(world_seed: int) -> void: lines.append("seed %d" % world_seed))
	manager.peer_connected_game.connect(func(id: int) -> void: lines.append("in %d" % id))
	manager.peer_disconnected_game.connect(func(id: int) -> void: lines.append("out %d" % id))
	return manager


## The managers of the night beside a NetworkManager, as the autoloads of a game are.
static func _add_night(net: NetworkManagerNode) -> GameManagerNode:
	var economy: EconomyManagerNode = EconomyManagerNode.new()
	economy.name = &"EconomyManager"
	net.get_parent().add_child(economy)
	var game: GameManagerNode = GameManagerNode.new()
	game.name = &"GameManager"
	net.get_parent().add_child(game)
	return game


static func _net_of(game: GameManagerNode) -> NetworkManagerNode:
	return game.get_node(^"../NetworkManager")


static func _economy_of(game: GameManagerNode) -> EconomyManagerNode:
	return game.get_node(^"../EconomyManager")


static func _end_night(game: GameManagerNode) -> void:
	game.depart()
	game.come_home()
	game.end_night()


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
		_logs.erase(game)
		game.get_parent().free()


## As a crash looks from the other end: this game never reads nor answers again.
func _crash(game: NetworkManagerNode) -> void:
	set_multiplayer(null, game.get_parent().get_path())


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


static func tilt_pad(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


## The right one, which casts on foot and is the turbo in seat 1.
static func press_trigger(value: float) -> void:
	tilt_pad(JOY_AXIS_TRIGGER_RIGHT, value)


## Turns the camera of the wizard of this game to a place, as its mouse would.
static func look_from(wizard: WizardPlayer, there: Vector3) -> void:
	var rig: ThirdPersonCamera = wizard.get_node(^"CameraRig") as ThirdPersonCamera
	var now: Vector3 = -wizard.get_viewport().get_camera_3d().global_basis.z
	var wanted: Vector3 = (there - Winch.eye_of(wizard)).normalized()
	rig.apply_look_delta(angle_difference(atan2(-now.x, -now.z), atan2(-wanted.x, -wanted.z)),
			asin(wanted.y) - asin(now.y))


## Down and up at once, for menus: the window has handled it when this returns.
func _push_key(key: Key, unicode: int = 0) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key  # the game's actions are bound to the place of the key
		event.unicode = unicode
		event.pressed = pressed
		root.push_input(event)


## Sliders poll the held direction. A press and release in one viewport dispatch
## moves focus but cannot represent a held d-pad direction.
func _tap_menu_pad(button: JoyButton, times: int = 1) -> void:
	for step: int in times * 2:
		press_pad(button, step % 2 == 0)
		await process_frame
		await process_frame


func _push_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		root.push_input(event)


## In the online world: past the edge of home, so that the trip begins, and then at the
## island, where what is loose stays from now on.
func _moor_at_the_island() -> void:
	var arena: GreyboxArena = current_scene.get_node(^"GreyboxArena") as GreyboxArena
	var broom: Broom = current_scene.get_node(^"Broom") as Broom
	var game: GameManagerNode = root.get_node(^"GameManager") as GameManagerNode
	arena.place(broom, (current_scene.get_node(^"HubIsland") as Node3D).global_position + Vector3(0.0, 9.0, -49.0),
			BodySnapshot.Move.LAID_OUT)
	broom.break_anchor()
	await _until(func() -> bool: return game.phase == GameManagerNode.EXPEDITION)
	arena.place(broom, (current_scene.get_node(^"Route") as Route).island.global_position + Vector3(0.0, 0.7, 0.0),
			BodySnapshot.Move.LAID_OUT)
	broom.engage_anchor()


func _ticks(count: int) -> void:
	for tick: int in count:
		await physics_frame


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
