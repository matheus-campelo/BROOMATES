@abstract
class_name GamesCheck
extends RoomCheck
## Base of the checks that play with several real games on this computer: this
## process hosts from the menu and starts the others, which join and do what the
## probe in each of them is told. A guest ends well only back in the menu, reading
## that the host closed the room.

## Four games loading the arena at once took up to 8.6 s on the CI runner, and one game
## opening on a computer busy with other work took up to 27 s.
const ARENA_SEC: float = 60.0
const HOST_LEFT: String = "O anfitrião fechou a sala."

var _net: NetworkManagerNode
var _pids: Array[int] = []


## Adds the probe, the same in every game.
@abstract func _add_probe() -> void
## On the host, with the room open and nobody in it yet.
@abstract func _play() -> void


func _run() -> void:
	Engine.max_fps = 60
	_net = root.get_node(^"NetworkManager") as NetworkManagerNode
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var is_guest: bool = arguments.size() == 3 and arguments[0] == "guest"
	_net.transport = (EnetTransport.new(arguments[1].to_int(), arguments[2]) if is_guest
			else EnetTransport.new(_port))
	_add_probe()
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until(func() -> bool: return root.gui_get_focus_owner() != null)
	if is_guest:
		await _play_as_guest()
		return
	_net.create_room()
	await _play()


func _play_as_guest() -> void:
	create_timer(300.0).timeout.connect(quit.bind(1))  # the suite may die before it ends this game
	_net.join_room(LOCALHOST)
	await _net.match_started
	while _net.state == NetworkManagerNode.CONNECTED:
		await process_frame
	var status: NodePath = ^"Screen/Menu/Column/Status"
	await _until(func() -> bool: return current_scene != null and current_scene.has_node(status))
	quit(0 if (current_scene.get_node(status) as Label).text == HOST_LEFT else 1)


## One at a time, so that each gets the slot it asks for. Opened again, the game of a
## slot is the same player's. Booting a whole game is the same slow load as the arena,
## so it gets the same wait instead of the default.
func _open_game(slot: int) -> void:
	_pids.append(OS.create_process(OS.get_executable_path(), _arguments_of(slot)))
	await _until(func() -> bool: return _net.peer_at(slot) != 0, ARENA_SEC)


func _arguments_of(slot: int) -> PackedStringArray:
	return ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
			(get_script() as Script).resource_path, "--", "guest", str(_port), "player %d" % slot]


func _close_room() -> void:
	var guests: Array[int] = _pids.filter(OS.is_process_running)
	_net.leave_room()
	await _until(func() -> bool: return not guests.any(OS.is_process_running), ARENA_SEC)
	_equal(guests.map(OS.get_process_exit_code), guests.map(func(_pid: int) -> int: return 0),
			"the guests are back in the menu reading why")


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
