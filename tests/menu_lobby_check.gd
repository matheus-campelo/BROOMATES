extends MenuCheck # seconds: 20 # green: ^MENU SUMMARY: [1-9][0-9]* passed, 0 failed
## The real main menu, driven by key and gamepad events, with a second game in
## this process that hosts or joins over ENet.
## Intent: docs/PROGRESS.md M1.1 "menu principal leva ao lobby; host cria sala,
## cliente entra por IP", M1.7 "UI minima de erro/reconexao", M1.8 "versao visivel na
## tela" and AGENTS.md 2 "Gamepad com paridade".
## Run: godot --headless --path . --script res://tests/menu_lobby_check.gd

var _mine: NetworkManagerNode
var _friend: NetworkManagerNode
var _project_version: String = "Versão %s" % ProjectSettings.get_setting("application/config/version")


func _run() -> void:
	_mine = root.get_node(^"NetworkManager") as NetworkManagerNode
	_mine.transport = EnetTransport.new(_port)
	_friend = _new_game(_port)
	# A real game runs the night's managers beside its NetworkManager; the host sends them RPCs.
	_add_night(_friend)
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until_menu()
	_equal(_status(), "Para chamar amigos, abra a Steam e reinicie o jogo.",
			"without Steam the menu says what is missing (CONTRACTS 7)")
	_equal(_version(), _project_version, "the menu says which version the game is")
	await _host_with_a_gamepad()
	await _wrong_address_and_cancel()
	await _join_by_typing_the_address()
	await _go_back_to_a_room_that_was_lost()
	await _another_version_says_which_one()
	await _training_opens_the_arena()
	await _the_host_starts_the_match()
	_finish("MENU")


func _host_with_a_gamepad() -> void:
	_push_pad(JOY_BUTTON_A)
	_equal(_status(), "", "opening a room is not a search")
	await _until(func() -> bool: return _names() == ["Você", "", "", ""])
	_equal(_names(), ["Você", "", "", ""], "the host stands alone in the lobby")
	_equal(_version(), _project_version, "the lobby says which version the game is")
	_friend.join_room(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Você", "Aprendiz 2", "", ""])
	_equal(_names(), ["Você", "Aprendiz 2", "", ""], "the friend who joined stands beside")
	_friend.leave_room()
	await _until(func() -> bool: return _names() == ["Você", "", "", ""])
	_equal(_names(), ["Você", "", "", ""], "the friend left and the lobby is still open")
	_friend.join_room(LOCALHOST)
	await _until(func() -> bool: return _mine.peer_at(1) != 0)
	_friend.leave_room()
	var pad: Node = current_scene.get_node(^"Lobby/Pads/Pad2")
	await _until(func() -> bool:
		return _mine.peer_at(1) == 0 and pad.find_children("*", "WizardVisual", true, false).is_empty())
	_equal(_names(), ["Você", "", "", ""], "a friend who leaves while falling leaves no name behind")
	_push_pad(JOY_BUTTON_B)
	await _until_menu()
	_equal([_mine.state, _names()], [&"offline", []], "B closes the room and returns to the menu")


func _wrong_address_and_cancel() -> void:
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "JoinButton", "down moves to the next option")
	_push_key(KEY_ENTER)
	_type("192.168")
	_push_key(KEY_ENTER)
	await _until(func() -> bool: return _status() != "")
	_equal(_status(), "Endereço inválido. Exemplo: 192.168.0.10", "a wrong address says so")
	_type(".0.10")
	_equal(_field().text, "192.168.0.10", "typing goes on right after the error")
	_field().clear()
	_type(LOCALHOST)
	_push_key(KEY_ENTER)
	_equal(_status(), "Procurando a sala...", "the menu says it is looking for the room")
	_point_at("CreateButton")
	_push_key(KEY_DOWN)
	_equal(_focused(), "EnterButton", "only Cancelar can be reached meanwhile")
	_push_key(KEY_ENTER)
	_type("0")
	_equal([_status(), _field().text], ["", LOCALHOST + "0"], "after cancelling, typing goes on too")
	_point_at("TrainingButton")
	_equal(_focused(), "TrainingButton", "pointing at an option selects it again")
	_field().grab_focus()
	_push_key(KEY_ESCAPE)
	_equal([_focused(), _status()], ["JoinButton", ""], "one Esc closes the address field")


func _join_by_typing_the_address() -> void:
	_friend.create_room()
	_push_key(KEY_ENTER)
	_field().clear()
	_type(LOCALHOST)
	_push_key(KEY_ENTER)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "typing the address enters the lobby")
	_friend.leave_room()
	await _until_menu()
	_equal(_status(), "O anfitrião fechou a sala.", "the menu says why the room ended")


func _go_back_to_a_room_that_was_lost() -> void:
	_friend.create_room()
	_mine.join_room(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_friend.transport.drop_connection(_friend.multiplayer.multiplayer_peer, _friend.peer_at(1))
	await _until_menu("ReturnButton")
	_equal([_status(), _focused()], ["A conexão com o anfitrião caiu.", "ReturnButton"],
			"the menu says that the connection was lost, and going back comes first")
	_mine.transport.join_timeout_sec = 0.3
	_friend.leave_room()
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return _mine.last_error == &"unreachable")
	_equal([_status(), _focused()], ["Essa sala não respondeu.", "ReturnButton"],
			"a try that nobody answers leaves the gamepad on the button")
	_mine.transport.join_timeout_sec = WAIT_SEC
	_friend.create_room()
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "one press on the gamepad and the player is back")
	_friend.leave_room()
	await _until_menu()
	_equal(_return_button().visible, false, "a room that the host closed has no way back")


func _another_version_says_which_one() -> void:
	var ours: String = _friend.door.version
	_friend.door.version = "9.9.9"
	_friend.create_room()
	_mine.join_room(LOCALHOST)
	await _until(func() -> bool: return _mine.state == &"offline")
	_equal(_status(), "A sala usa a versão 9.9.9 do jogo, e a sua é a %s." % ours,
			"a room of another version says both, so that the two know who updates")
	_friend.leave_room()
	_friend.door.version = ours


func _training_opens_the_arena() -> void:
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_push_pad(JOY_BUTTON_DPAD_DOWN)
	_push_pad(JOY_BUTTON_A)
	var online: String = "res://scenes/main/online_world.tscn"
	# Looked at once per frame, as the connection to friends is.
	var frames: Array[bool] = []
	var made: Dictionary[int, bool] = {}
	await _until(func() -> bool:
		made[IslandBuilder.ready_made.size()] = true
		frames.append(ResourceLoader.has_cached("res://scenes/main/arena_base.tscn"))
		return current_scene != null and current_scene.scene_file_path == online)
	_equal([current_scene.scene_file_path, _mine.local_training], [online, true],
			"training opens online_world in local training mode")
	_equal(frames.count(true) > 1, true,
			"the game goes on while it loads the arena (%d frames)" % frames.count(true))
	_equal([made.size() > IslandLayout.MODULE_SCENES.size(), IslandBuilder.ready_made.size()], [true, 0],
			"and while it makes the island, a module a frame, which the arena then takes")
	_mine.leave_room()
	await _until_menu()
	_equal(_mine.local_training, false, "leaving training clears local_training")


## CONTRACTS 7: the host decides, with 2 to 4 players for an expedition or alone for the
## free training (docs/PROGRESS.md M2.3 "Ilha-Base tambem e o Treino Livre solo").
func _the_host_starts_the_match() -> void:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until_menu()
	_friend.create_room()
	_mine.join_room(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_start_button().is_visible_in_tree(), false, "a guest has no start button")
	_mine.leave_room()
	_friend.leave_room()
	await _until(func() -> bool: return not current_scene.has_node(^"Lobby"))
	_push_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return _names() == ["Você", "", "", ""])
	_equal([_start_button().is_visible_in_tree(), _start_button().text], [true, "Treino livre"],
			"a host alone can start the free training")
	_friend.join_room(LOCALHOST)
	await _until(func() -> bool: return _start_button().text == "Começar")
	_equal(_start_button().text, "Começar", "and with a friend in, an expedition")
	_push_pad(JOY_BUTTON_DPAD_RIGHT)
	_equal(_focused(), "StartButton", "the gamepad reaches it")
	_push_pad(JOY_BUTTON_A)
	# Looked at once per frame, before anything else in it: what the last picture showed.
	var bare: Array[bool] = []
	await _until(func() -> bool:
		bare.append(current_scene == null)
		return _friend.playing)
	_equal([_friend.playing, current_scene.scene_file_path],
			[true, "res://scenes/main/online_world.tscn"], "the host is in the arena and calls the friend")
	_equal(bare.count(true), 0, "no picture between the lobby and the arena is without a scene")


## Only what the player can see, "" otherwise.
func _version() -> String:
	var label: Label = current_scene.get_node(^"Screen/Version") as Label
	return label.text if label.is_visible_in_tree() else ""


func _start_button() -> JuicyButton:
	return current_scene.get_node(^"Lobby/Screen/Hud/StartButton") as JuicyButton


func _return_button() -> JuicyButton:
	return current_scene.get_node(^"Screen/Menu/Column/ReturnButton") as JuicyButton
