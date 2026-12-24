extends RoomCheck
## The real main menu, driven by key and gamepad events, with a second game in
## this process that hosts or joins over ENet.
## Intent: docs/PROGRESS.md M1.1 "menu principal leva ao lobby; host cria sala,
## cliente entra por IP" and AGENTS.md 2 "Gamepad com paridade".
## Run: godot --headless --path . --script res://tests/menu_lobby_check.gd

const TEST_PORT: int = 47780

var _mine: NetworkManagerNode
var _friend: NetworkManagerNode


func _run() -> void:
	_mine = root.get_node(^"NetworkManager") as NetworkManagerNode
	_mine.transport = EnetTransport.new(TEST_PORT)
	_friend = _new_game(TEST_PORT)
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until(func() -> bool: return _focused() == "CreateButton")
	await _host_with_a_gamepad()
	await _wrong_address_and_cancel()
	await _join_by_typing_the_address()
	await _training_opens_the_arena()
	await _the_host_starts_the_match()
	_finish("MENU")


func _host_with_a_gamepad() -> void:
	_press_pad(JOY_BUTTON_A)
	_equal(_status(), "", "opening a room is not a search")
	await _until(func() -> bool: return _names() == ["Você", "", "", ""])
	_equal(_names(), ["Você", "", "", ""], "the host stands alone in the lobby")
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
	_press_pad(JOY_BUTTON_B)
	await _until(func() -> bool: return _focused() == "CreateButton")
	_equal([_mine.state, _names()], [&"offline", []], "B closes the room and returns to the menu")


func _wrong_address_and_cancel() -> void:
	_press_pad(JOY_BUTTON_DPAD_DOWN)
	_equal(_focused(), "JoinButton", "down moves to the next option")
	_press_key(KEY_ENTER)
	_type("192.168")
	_press_key(KEY_ENTER)
	await _until(func() -> bool: return _status() != "")
	_equal(_status(), "Endereço inválido. Exemplo: 192.168.0.10", "a wrong address says so")
	_type(".0.10")
	_equal(_field().text, "192.168.0.10", "typing goes on right after the error")
	_field().clear()
	_type(LOCALHOST)
	_press_key(KEY_ENTER)
	_equal(_status(), "Procurando a sala...", "the menu says it is looking for the room")
	_point_at("CreateButton")
	_press_key(KEY_DOWN)
	_equal(_focused(), "EnterButton", "only Cancelar can be reached meanwhile")
	_press_key(KEY_ENTER)
	_type("0")
	_equal([_status(), _field().text], ["", LOCALHOST + "0"], "after cancelling, typing goes on too")
	_point_at("TrainingButton")
	_equal(_focused(), "TrainingButton", "pointing at an option selects it again")
	_field().grab_focus()
	_press_key(KEY_ESCAPE)
	_equal([_focused(), _status()], ["JoinButton", ""], "one Esc closes the address field")


func _join_by_typing_the_address() -> void:
	_friend.create_room()
	_press_key(KEY_ENTER)
	_field().clear()
	_type(LOCALHOST)
	_press_key(KEY_ENTER)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_names(), ["Aprendiz 1", "Você", "", ""], "typing the address enters the lobby")
	_friend.leave_room()
	await _until(func() -> bool: return _focused() == "CreateButton")
	_equal(_status(), "O anfitrião fechou a sala.", "the menu says why the room ended")


func _training_opens_the_arena() -> void:
	_press_pad(JOY_BUTTON_DPAD_DOWN)
	_press_pad(JOY_BUTTON_DPAD_DOWN)
	_press_pad(JOY_BUTTON_A)
	var arena: String = "res://scenes/main/game_world.tscn"
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == arena)
	_equal(current_scene.scene_file_path, arena, "the M0 arena still opens from the menu")


## CONTRACTS 7: 2 to 4 players, and the host decides.
func _the_host_starts_the_match() -> void:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until(func() -> bool: return _focused() == "CreateButton")
	_friend.create_room()
	_mine.join_room(LOCALHOST)
	await _until(func() -> bool: return _names() == ["Aprendiz 1", "Você", "", ""])
	_equal(_start_button().is_visible_in_tree(), false, "a guest has no start button")
	_mine.leave_room()
	_friend.leave_room()
	await _until(func() -> bool: return not current_scene.has_node(^"Lobby"))
	_press_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return _names() == ["Você", "", "", ""])
	_equal([_start_button().is_visible_in_tree(), _start_button().disabled], [true, true],
			"a host alone sees it but cannot press it")
	_friend.join_room(LOCALHOST)
	await _until(func() -> bool: return not _start_button().disabled)
	_press_pad(JOY_BUTTON_DPAD_RIGHT)
	_equal(_focused(), "StartButton", "with a friend in, the gamepad reaches it")
	_press_pad(JOY_BUTTON_A)
	await _until(func() -> bool: return _friend.playing)
	_equal([_friend.playing, current_scene.scene_file_path],
			[true, "res://scenes/main/online_world.tscn"], "the host is in the arena and calls the friend")


func _start_button() -> JuicyButton:
	return current_scene.get_node(^"Lobby/Screen/Hud/StartButton") as JuicyButton


## Name over each place, "" when it is free; empty when there is no lobby.
func _names() -> Array[String]:
	var names: Array[String] = []
	var pads: Node = current_scene.get_node_or_null(^"Lobby/Pads")
	if pads != null and not pads.get_parent().is_queued_for_deletion():
		for pad: LobbyPad in pads.get_children():
			var tag: Label = pad.get_node(^"Tag/NameLabel") as Label
			names.append(tag.text if tag.is_visible_in_tree() else "")
	return names


func _status() -> String:
	return (current_scene.get_node(^"Screen/Menu/Column/Status") as Label).text


func _field() -> LineEdit:
	return current_scene.get_node(^"Screen/Menu/Column/JoinRow/AddressField") as LineEdit


func _focused() -> String:
	var control: Control = root.gui_get_focus_owner()
	return str(control.name) if control != null else ""


func _press_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		root.push_input(event)


func _press_key(key: Key, unicode: int = 0) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.unicode = unicode
		event.pressed = pressed
		root.push_input(event)


func _point_at(button: String) -> void:
	var target: Control = current_scene.get_node(^"Screen/Menu/Column").get_node(button) as Control
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = target.get_global_rect().get_center()
	event.global_position = event.position
	root.push_input(event, true)


func _type(text: String) -> void:
	for letter: String in text:
		_press_key(OS.find_keycode_from_string(letter), letter.unicode_at(0))
