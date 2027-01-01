extends VoiceGamesCheck # seconds: 16 # green: ^CLOSE SUMMARY: [1-9][0-9]* passed, 0 failed
## A game that closes leaves no sound behind, in real games on this computer: this process
## hosts and talks, two guests close their games, and all that those printed is read.
## Intent: docs/CONTRACTS.md 5.2 "Fechar o jogo".
## Run: godot --headless --path . --script res://tests/close_check.gd

const BY_THE_WINDOW: int = 1
const BY_THE_BUTTON: int = 2

var _complaint: RegEx = RegEx.create_from_string("(?m)^(ERROR|SCRIPT ERROR|WARNING|Leaked).*")


func _play() -> void:
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _net.playing, ARENA_SEC)
	_probe.speak(true)
	var printed: Dictionary[int, Array] = {BY_THE_WINDOW: [], BY_THE_BUTTON: []}
	var games: Dictionary[int, Thread] = {}
	for slot: int in printed:
		games[slot] = Thread.new()
		# Only --verbose names what was left behind.
		games[slot].start(OS.execute.bind(OS.get_executable_path(),
				PackedStringArray(["--verbose"]) + _arguments_of(slot), printed[slot], true))
	await _until(func() -> bool: return not games.values().any(
			func(game: Thread) -> bool: return game.is_alive()), ARENA_SEC * 2.0)
	_equal(_ending_of(games[BY_THE_WINDOW], printed[BY_THE_WINDOW]), [0, []],
			"a guest closes the window in the middle of what a friend is saying")
	_equal(_ending_of(games[BY_THE_BUTTON], printed[BY_THE_BUTTON]), [0, []],
			"a guest leaves the match, and then the game by the button of the menu")
	_finish("CLOSE")


## The exit code, which is 0 even with sounds left behind, and every line of complaint.
func _ending_of(game: Thread, printed: Array) -> Array:
	var exit_code: int = game.wait_to_finish()
	return [exit_code, _complaint.search_all("".join(printed)).map(
			func(line: RegExMatch) -> String: return line.get_string())]


func _play_as_guest() -> void:
	create_timer(ARENA_SEC * 2.0).timeout.connect(quit.bind(1))
	_net.join_room(LOCALHOST)
	while not _probe.room().voices.values().any(func(voice: WizardVoice) -> bool:
			return voice.level() > VoiceProbe.AUDIBLE):
		await process_frame
	if OS.get_cmdline_user_args()[2] == "player %d" % BY_THE_WINDOW:
		_probe.close_game()
		return
	_net.leave_room()
	var button: NodePath = ^"Screen/Menu/Column/QuitButton"
	while current_scene == null or not current_scene.has_node(button):
		await process_frame
	(current_scene.get_node(button) as JuicyButton).grab_focus()
	_push_key(KEY_ENTER)
