extends VoiceGamesCheck # order: 40 # green: ^LOBBY VOICE SUMMARY: [1-9][0-9]* passed, 0 failed
## Players talk in the lobby of real games on this computer, and go on talking into the
## match: this process hosts and two guests are in the room.
## Intent: docs/PROGRESS.md M2.21 "quem está na sala se ouve no mesmo volume, sem
## distância; a conversa segue para a partida sem reabrir o microfone; mudo, segurar para
## falar, volume por jogador e escolha de aparelho funcionam como na partida, com mouse e
## gamepad".
## Run: godot --headless --path . --script res://tests/lobby_voice_check.gd

## Two microphones differed by up to 0.6 dB on the same sentence, and twice the distance
## takes 6 dB.
const SAME_LOUDNESS_DB: float = 3.0


func _play() -> void:
	await _open_game(1)
	await _open_game(2)
	await _everyone_is_as_loud()
	await _a_friend_can_be_turned_down()
	await _mute_from_the_keyboard_the_mouse_and_the_gamepad()
	await _hold_to_talk()
	await _the_panel_closes_before_the_room()
	await _the_talk_goes_on_into_the_arena()
	await _end("LOBBY VOICE")


func _everyone_is_as_loud() -> void:
	var loud: Array[float] = []
	var metres: Array[float] = []
	for slot: int in [1, 2]:
		# One at a time: the echo cancelling of a game that just opened takes the same
		# recording from the other friend for an echo, and cuts its own player's words.
		await _friends_speak([slot])
		# It also takes up to 3 dB of a friend's first sentence after the other one's.
		await _what_plays(&"Voice", SENTENCE_SEC)
		loud.append(await _heard_db())
		metres.append(_probe.voice_of(slot).global_position.distance_to(
				root.get_camera_3d().global_position))
		await _friends_speak([])
	print("dB of the two friends: ", loud, " heard from (m): ", metres)
	_equal([loud[0] > SILENT_DB, absf(loud[0] - loud[1]) < SAME_LOUDNESS_DB,
			is_equal_approx(metres[0], metres[1])], [true, true, true],
			"two friends in the lobby are heard, one as loud and as near as the other")


## Until the host hears exactly these ones.
func _friends_speak(slots: Array[int]) -> void:
	for slot: int in [1, 2]:
		_probe.speak.rpc_id(_net.peer_at(slot), slots.has(slot))
	await _until(func() -> bool: return [1, 2].all(func(slot: int) -> bool:
		return _probe.listeners(slot).has(0) == slots.has(slot)))


func _a_friend_can_be_turned_down() -> void:
	_probe.speak.rpc_id(_net.peer_at(1), true)
	await _until(func() -> bool: return _probe.listeners(1) == [0, 2])
	var before: float = await _heard_db()
	_push_pad(JOY_BUTTON_START)
	_volume_slider().grab_focus()
	await _tap_pad(JOY_BUTTON_DPAD_LEFT, 5)
	_equal([_volume_slider().value, roundi((await _heard_db() - before) / 6.0)], [0.5, -1],
			"half the volume of a friend is half as loud, this close too")
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT, 5)
	_push_pad(JOY_BUTTON_B)
	_probe.speak.rpc_id(_net.peer_at(1), false)


func _mute_from_the_keyboard_the_mouse_and_the_gamepad() -> void:
	_probe.speak(true)
	await _hears(0, [1, 2], "with the microphone open it is enough to speak")
	_push_key(KEY_N)
	await _hears(0, [], "N mutes")
	_equal(_chip(), "Mudo", "and the player reads it")
	_push_key(KEY_N)
	await _hears(0, [1, 2], "N again opens it")
	_click(_voice_button())
	_click(_panel().get_node(^"%MuteButton") as Control)
	await _hears(0, [], "the mouse mutes in the panel")
	_click(_panel().get_node(^"%OpenButton") as Control)
	await _hears(0, [1, 2], "and opens it there")
	_click(_panel().get_node(^"%BackButton") as Control)
	for press: int in 3:
		_push_pad(JOY_BUTTON_DPAD_LEFT)
	_equal([str(root.gui_get_focus_owner().name), _probe.room().microphone.muted],
			["LeaveButton", false], "the d-pad walks between the buttons and never mutes")
	_push_pad(JOY_BUTTON_START)
	_push_pad(JOY_BUTTON_DPAD_RIGHT)
	_push_pad(JOY_BUTTON_DPAD_RIGHT)
	_push_pad(JOY_BUTTON_A)
	await _hears(0, [], "the gamepad mutes in the panel")


func _hold_to_talk() -> void:
	_push_pad(JOY_BUTTON_DPAD_LEFT)
	_push_pad(JOY_BUTTON_A)
	press_pad(JOY_BUTTON_DPAD_DOWN, true)
	await _wait(0.5)
	_equal([_panel().visible, _probe.listeners(0)], [true, []],
			"in the panel the d-pad only walks, even with hold to talk chosen")
	press_pad(JOY_BUTTON_DPAD_DOWN, false)
	_push_pad(JOY_BUTTON_B)
	await process_frame
	_equal([_chip(), _probe.listeners(0)], ["Segure [T] para falar", []],
			"out of it, speaking alone reaches nobody")
	for hold: Callable in [func(down: bool) -> void: press_key(KEY_T, down),
			func(down: bool) -> void: press_pad(JOY_BUTTON_DPAD_DOWN, down)]:
		hold.call(true)
		await _hears(0, [1, 2], "holding the button does")
		hold.call(false)
		await _hears(0, [], "until it is let go")


func _the_panel_closes_before_the_room() -> void:
	_push_pad(JOY_BUTTON_START)
	_push_key(KEY_ESCAPE)
	_equal([_panel().visible, _net.state, _voice_button().has_focus()],
			[false, &"hosting", true], "Esc closes the panel and stays in the room")


## The host holds T all the way, and one of the guests is muted all the way.
func _the_talk_goes_on_into_the_arena() -> void:
	for down: bool in [true, false]:
		_probe.press.rpc_id(_net.peer_at(2), KEY_N, down)
	for slot: int in [1, 2]:
		_probe.speak.rpc_id(_net.peer_at(slot), true)
	press_key(KEY_T, true)
	await _hears(0, [1, 2], "the host is talking when the match starts")
	var broken_off: Array[bool] = []
	var note: Callable = func() -> void:
		broken_off.append(not _probe.room().microphone.is_talking())
	process_frame.connect(note)
	current_scene.call(&"_depart")
	await _until(func() -> bool: return _probe.in_arena() == [0, 1, 2], ARENA_SEC)
	process_frame.disconnect(note)
	_equal([_probe.in_arena(), broken_off.count(true)], [[0, 1, 2], 0],
			"everyone is in the arena, and the same sentence never broke off")
	await _hears(0, [1, 2], "the friends go on hearing it there")
	await _hears(1, [0, 2], "and the host hears them")
	await _wait(1.0)
	_equal(_probe.listeners(2), [], "whoever muted in the lobby is still muted")
	press_key(KEY_T, false)


## A slider asks the gamepad itself, not only the event.
func _tap_pad(button: JoyButton, times: int) -> void:
	for step: int in times * 2:
		press_pad(button, step % 2 == 0)
		await process_frame
		await process_frame


func _voice_button() -> JuicyButton:
	return current_scene.get_node(^"Lobby/Screen/Hud/VoiceButton") as JuicyButton


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		root.push_input(event, true)
