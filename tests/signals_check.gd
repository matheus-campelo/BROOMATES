extends BroomGamesCheck # seconds: 37 # green: ^SIGNALS SUMMARY: [1-9][0-9]* passed, 0 failed
## Three players tell each other things without a voice: with the signal wheel, by
## keyboard and mouse and by gamepad, with the greeting, and in captions.
## Intent: docs/PROGRESS.md M2.13 "roda de pings/emotes com saudacao arcana dentro dela
## (sem acao nova), legenda de quem fala e de sons criticos (tombo, buzina, Fiscal,
## quebra) legiveis com mouse e gamepad", and docs/CONTRACTS.md 2.3 "nenhum input vaza
## entre estados" and 7.8.
## Run: godot --headless --path . --script res://tests/signals_check.gd

const FRIEND: int = 2
## Where the host starts, the free spawn point of a fourth player, and the floor ahead.
const SPOTS: Array[Vector3] = [Vector3(-1.1, 0.1, 16.2), Vector3(3.3, 0.1, 16.2), Vector3(0.0, 0.1, 8.6)]
const QUARTER: float = PI / 2.0

var _signs: SignalProbe = _probe as SignalProbe
var _keys: PlayerInput = null


func _new_probe() -> WinchProbe:
	return SignalProbe.new()


func _play() -> void:
	await _enter_with(3)
	_keys = _probe.wizard().get_node(^"PlayerInput") as PlayerInput
	for slot: int in [1, FRIEND]:
		await _stand(slot, SPOTS[slot])
	_equal(range(3).map(func(slot: int) -> bool: return _probe.place(slot).distance_to(SPOTS[slot]) < 0.5),
			[true, true, true], "everybody stands apart from the others")
	await _a_changed_game_says_only_what_it_may()
	await _one_gesture_marks_a_place()
	await _the_match_goes_on_behind_the_wheel()
	await _what_answers_the_wheel_does_nothing_else()
	await _a_greeting_lifts_the_hat()
	await _a_tumble_is_written_with_the_way_to_it()
	await _close_room()
	_finish("SIGNALS")


func _a_changed_game_says_only_what_it_may() -> void:
	_signs.cheat_at_signals.rpc_id(_net.peer_at(1), _net.peer_at(FRIEND))
	await _until(_signs.all_read.bind(1, "Sobe!"))
	await _wait(0.5)
	_equal(_probe.all_show("signals"), [["Aprendiz 2: Sobe!"], ["Sobe!"], ["Aprendiz 2: Sobe!"]],
			"of all that a changed game sends, only one signal of its own is shown")


## A guest, with the gamepad: held, pointed and let go.
func _one_gesture_marks_a_place() -> void:
	_aim(1, SPOTS[1] + Vector3(-2.0, 0.0, -5.0))
	await _wait(0.5)
	var eye: Transform3D = _probe.shown_by(1, "camera")
	var there: Vector3 = eye.origin - eye.basis.z * (eye.origin.y / eye.basis.z.y)
	_press_pad(1, JOY_BUTTON_RIGHT_STICK, true)
	await _until(func() -> bool: return _probe.shown_by(1, "wheel"))
	_equal(_probe.all_show("wheel"), [false, true, false], "the wheel opens only for who holds the button")
	_signs.tilt.rpc_id(_net.peer_at(1), Vector2(0.7, -0.7))
	await _wait(0.4)
	_press_pad(1, JOY_BUTTON_RIGHT_STICK, false)
	await _until(_signs.all_read.bind(1, "Cuidado!"))
	_signs.tilt.rpc_id(_net.peer_at(1), Vector2.ZERO)
	_equal(_signs.all_read(1, "Cuidado!"), true, "pointed up and to the right and let go, every game reads the warning")
	var off_m: Array = _probe.all_show("signal_places").map(func(places: Array) -> float:
		return snappedf(there.distance_to(places[0]), 0.01))
	_equal(off_m.max() < 0.3, true, "on the floor where that player was looking (%s m off)" % str(off_m))


func _the_match_goes_on_behind_the_wheel() -> void:
	press_key(KEY_V, true)
	await _until(_signs.wheel().is_open)
	var before: Vector3 = _looking()
	_signs.tilt(Vector2.RIGHT)
	await _wait(0.4)
	_equal(_looking().angle_to(before) < 0.01, true, "the right stick points in the wheel and does not turn the camera")
	press_key(KEY_SPACE, true)
	await _until(func() -> bool: return not _probe.wizard().is_on_floor(), 1.0)
	press_key(KEY_SPACE, false)
	_equal([_probe.wizard().is_on_floor(), _signs.wheel().is_open()], [false, true], "the wizard still jumps, with the wheel open")
	press_key(KEY_V, false)
	await _until(_signs.all_read.bind(0, "Ali!"))
	_equal([_signs.all_read(0, "Ali!"), _signs.wheel().is_open()], [true, false], "letting go of the key sends what it points at")
	await _until(func() -> bool: return _looking().angle_to(before) > 0.2)
	_equal(_looking().angle_to(before) > 0.2, true, "and the stick turns the camera again")
	_signs.tilt(Vector2.ZERO)
	await _until(_probe.wizard().is_on_floor)


## Tapped, the wheel stays open for buttons that mean something else outside it.
func _what_answers_the_wheel_does_nothing_else() -> void:
	await _until(func() -> bool: return _probe.all_show("signals") == _in_each_game([]))
	var panel: VoicePanel = current_scene.find_children("*", "VoicePanel", true, false)[0]
	for press: Callable in [func(down: bool) -> void: press_key(KEY_ESCAPE, down),
			func(down: bool) -> void: press_pad(JOY_BUTTON_B, down)]:
		_equal([await _wizard_hears(press), _signs.wheel().is_open(), panel.visible], [[], false, false],
				"Esc or B shuts the wheel, opens no panel and does not crouch")
	await _wait(0.5)
	_equal(_probe.all_show("signals"), _in_each_game([]), "and nobody says anything")
	var click: Callable = func(down: bool) -> void: press_mouse(MOUSE_BUTTON_LEFT, down)
	_equal([await _wizard_hears(click, Vector2.DOWN), _signs.wheel().is_open()], [[], false],
			"a click on what the mouse points at throws nothing")
	await _until(_signs.all_read.bind(0, "Desce!"))
	_equal(_signs.all_read(0, "Desce!"), true, "and sends it")
	await _wait(ArenaSignals.WAIT_SEC)


func _a_greeting_lifts_the_hat() -> void:
	_signs.tilt(Vector2(-0.7, -0.7))
	var button: Callable = func(down: bool) -> void: press_pad(JOY_BUTTON_A, down)
	_equal([await _wizard_hears(button), _signs.wheel().is_open()], [[], false],
			"the gamepad's A sends too, and does not jump")
	_signs.tilt(Vector2.ZERO)
	await _all_show("hats_up", [0], "every game sees the greeting lift the hat")
	_equal(_signs.all_read(0, "Saudação"), true, "with its name over the head")
	await _all_show("hats_up", [], "and put it back")


func _a_tumble_is_written_with_the_way_to_it() -> void:
	_aim(0, SPOTS[0] + (SPOTS[0] - SPOTS[FRIEND]))
	_aim(1, SPOTS[FRIEND])
	await _wait(0.5)
	_probe.tumble.rpc_id(_net.peer_at(FRIEND))
	await _until(func() -> bool: return _probe.all_show("captions").all(func(read: Dictionary) -> bool: return "Tombo" in read))
	_equal(_probe.all_show("captions").map(func(read: Dictionary) -> Array: return read.keys()), _in_each_game(["Tombo"]),
			"every game writes that somebody fell over")
	_equal(range(2).map(func(slot: int) -> int:
		return absi(roundi(_probe.shown_by(slot, "captions").get("Tombo", INF) / QUARTER))), [2, 0],
			"with an arrow back for who looks away, and ahead for who looks at it")


## Taps the wheel open, points that way with the mouse and answers with that press: what
## the wizard hears of it all, besides the wheel's own key.
func _wizard_hears(answer: Callable, mouse: Vector2 = Vector2.ZERO) -> Array:
	var fields: Dictionary[StringName, bool] = {}
	var note: Callable = func() -> void:
		var now: Dictionary = _keys.make_snapshot()
		for field: StringName in now:
			if now[field] and not field in [&"ping_edge", &"ping_held", &"look"]:
				fields[field] = true
	physics_frame.connect(note)
	for down: bool in [true, false]:
		press_key(KEY_V, down)
		await _wait(0.1)
	await _wait(SignalWheel.TAP_SEC)
	_equal(_signs.wheel().is_open(), true, "tapped, the wheel stays open")
	_keys._mouse_look_accum = mouse * SignalWheel.REACH_PX  # without a window no mouse is captured
	await _wait(0.1)
	for down: bool in [true, false]:
		answer.call(down)
		await _wait(0.1)
	physics_frame.disconnect(note)
	return fields.keys()


func _looking() -> Vector3:
	return -root.get_camera_3d().global_basis.z
