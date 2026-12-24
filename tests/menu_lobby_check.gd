extends SceneTree
## The real main menu, driven by key and gamepad events, with a second game in
## this process that hosts or joins over ENet.
## Intent: docs/PROGRESS.md M1.1 "menu principal leva ao lobby; host cria sala,
## cliente entra por IP" and AGENTS.md 2 "Gamepad com paridade".
## Run: godot --headless --path . --script res://tests/menu_lobby_check.gd

const TEST_PORT: int = 47780
const LOCALHOST: String = "127.0.0.1"
const WAIT_SEC: float = 8.0

var _passed: int = 0
var _failed: int = 0
var _mine: NetworkManagerNode
var _friend: NetworkManagerNode


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_mine = root.get_node(^"NetworkManager") as NetworkManagerNode
	_mine.transport = EnetTransport.new(TEST_PORT)
	_friend = _new_friend()
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await _until(func() -> bool: return _focused() == "CreateButton")
	await _host_with_a_gamepad()
	await _wrong_address_and_cancel()
	await _join_by_typing_the_address()
	await _training_opens_the_arena()
	print("MENU SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _host_with_a_gamepad() -> void:
	_press_pad(JOY_BUTTON_A)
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


func _type(text: String) -> void:
	for letter: String in text:
		_press_key(OS.find_keycode_from_string(letter), letter.unicode_at(0))


func _new_friend() -> NetworkManagerNode:
	var branch: Node = Node.new()
	branch.name = &"Friend"
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var friend: NetworkManagerNode = NetworkManagerNode.new()
	friend.name = &"NetworkManager"
	friend.transport = EnetTransport.new(TEST_PORT)
	branch.add_child(friend)
	return friend


## Waits on the event, never on a fixed time: the limit only ends a broken run.
func _until(done: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + int(WAIT_SEC * 1000.0)
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame


func _equal(actual: Variant, expected: Variant, what: String) -> void:
	if actual == expected:
		_passed += 1
		print("PASS: ", what)
	else:
		_failed += 1
		printerr("FAIL: %s: expected %s, got %s" % [what, expected, actual])
