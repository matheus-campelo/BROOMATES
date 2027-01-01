extends RoomCheck # seconds: 25 # green: ^INPUT STATES SUMMARY: [1-9][0-9]* passed, 0 failed
## Presses real keys and gamepad buttons and looks at what the wizard does with them
## before, during and after each change of state.
## Intent: docs/CONTRACTS.md 2.3, "nenhum input vaza entre estados", with a test for
## each transition of its table (docs/PROGRESS.md M1.3), and 2.4, every action on the
## keyboard or mouse and on the gamepad.
## Run: godot --headless --path . --script res://tests/input_states_check.gd

const WORLD_PATH: String = "res://scenes/main/online_world.tscn"
## Keys that mean one thing on foot and another in a seat, and the two that always count.
const SHARED_KEYS: Array[Key] = [KEY_W, KEY_SHIFT, KEY_CTRL, KEY_F, KEY_R, KEY_SPACE, KEY_V, KEY_T]
const WALKING: float = 1.0

var _wizard: WizardPlayer
var _input: PlayerInput
var _seat: SeatController
var _broom: Broom
var _denials: Array[StringName] = []


func _run() -> void:
	Engine.max_fps = 60
	var net: NetworkManagerNode = root.get_node(^"NetworkManager") as NetworkManagerNode
	net.transport = EnetTransport.new(_port)
	await _gather([net, _new_game(_port, "friend")] as Array[NetworkManagerNode])  # alone, one seat does it all
	change_scene_to_file(WORLD_PATH)
	await scene_changed
	_wizard = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_input = _wizard.get_node(^"PlayerInput") as PlayerInput
	_seat = SeatController.of(_wizard)
	_broom = current_scene.get_node(^"Broom") as Broom
	_seat.board_denied.connect(_denials.append)
	_seat.disembark_denied.connect(_denials.append)
	await _until(func() -> bool: return _broom.is_anchored() and _wizard.is_on_floor())
	await _each_state_hears_its_own_keys()
	await _on_foot_to_reading_and_back()
	await _on_foot_to_seated()
	await _seat_to_seat()
	await _both_devices_reach_the_winch_and_the_crane()
	await _pad_button_leaves_only_on_the_ground()
	await _seated_to_on_foot()
	await _on_foot_to_tumbled_and_back()
	await _seated_to_tumbled_to_on_foot()
	net.leave_room()
	_finish("INPUT STATES")


func _each_state_hears_its_own_keys() -> void:
	_equal(await _heard(), [&"cast_edge", &"crouch", &"jump_edge", &"jump_held", &"move", &"ping_edge", &"ping_held",
			&"spell_next_edge", &"sprint", &"throw_edge", &"throw_held", &"voice_ptt"], "on foot: walking, hands and magic")
	await _tap(KEY_G, [true])
	_equal(await _heard(), [&"crouch", &"inspect_contract", &"jump_edge", &"jump_held", &"move", &"ping_edge", &"ping_held",
			&"sprint", &"voice_ptt"], "reading the contract: walking, and neither hands nor magic")
	press_key(KEY_G, false)
	await _board()
	_equal(await _heard(), [&"ping_edge", &"ping_held", &"seat_alt", &"seat_brake", &"seat_crane_edge",
			&"seat_swap_edge", &"seat_turbo", &"seat_verb_edge", &"seat_verb_held", &"seat_winch_edge", &"voice_ptt"], "seated: only what flies the broom")
	await _tap(KEY_E)
	_wizard.trigger_tumble(Vector3.ZERO, WizardPlayer.MAX_TUMBLE_SEC)
	_equal(await _heard(), [&"ping_edge", &"ping_held", &"voice_ptt"], "fallen over: only talking and pinging")
	await _until(func() -> bool: return not _wizard.is_tumbled())


func _on_foot_to_reading_and_back() -> void:
	press_key(KEY_W, true)
	await _until(func() -> bool: return _speed() > WALKING)
	await _tap(KEY_G)
	await _ticks(20)
	_equal(_speed() > WALKING, true, "after a glance at the contract the wizard walks on")
	press_key(KEY_W, false)


## "Forward" is also "up", and Shift runs on foot and is the turbo in seat 1.
func _on_foot_to_seated() -> void:
	_hold([KEY_W, KEY_SHIFT], true)
	await _until(func() -> bool: return _speed() > WALKING)
	await _board()
	await _ticks(20)
	_equal([_speed(), _input.seat_alt_axis, _input.seat_turbo_held], [0.0, 0.0, false],
			"boarding on the run: the held keys neither walk nor fly")
	press_key(KEY_W, false)
	await _press_again(KEY_SHIFT)
	_equal(_input.seat_turbo_held, true, "pressed again, Shift is the turbo")
	press_key(KEY_SHIFT, false)


## Seat 1 steers and seat 2 climbs: "up" held in the first must not lift the broom
## when its owner lands in the second.
func _seat_to_seat() -> void:
	press_key(KEY_W, true)
	await _swap_to(1)
	await _ticks(40)
	_equal([_seat.get_seat_index(), _broom.is_anchored()], [1, true],
			"a new seat: the key held on the way there does nothing")
	await _press_again(KEY_W)
	await _until(func() -> bool: return _broom.get_landing_state() == Broom.LandingState.AIRBORNE)
	press_key(KEY_W, false)
	_equal(_broom.is_anchored(), false, "pressed again, it climbs")


## X on the gamepad is both E and the verb of the seat.
func _pad_button_leaves_only_on_the_ground() -> void:
	_denials.clear()
	_equal([await _shoots(_tap_pad.bind(JOY_BUTTON_X)), _denials, _seat.is_seated()], [true, [], true],
			"in the air the gamepad's X is the verb of the seat, for the pair's second one the winch")
	await _tap(KEY_E)
	_equal([_denials, _seat.is_seated()], [[&"broom_not_anchored"], true], "and E says why nobody gets off")
	press_key(KEY_CTRL, true)
	await _until(_broom.is_braking)
	_equal([_broom.is_braking(), _wizard.is_crouching()], [true, false], "Ctrl brakes and does not crouch")
	press_key(KEY_CTRL, false)
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_broom)
	await _until(_broom.is_anchored)
	await _tap_pad(JOY_BUTTON_X)
	_equal(_seat.is_seated(), false, "on the ground the gamepad's X gets off")


func _both_devices_reach_the_winch_and_the_crane() -> void:
	_equal([await _shoots(_click), await _shoots(_tap_pad.bind(JOY_BUTTON_RIGHT_SHOULDER))], [true, true],
			"the left mouse button and the right shoulder shoot the hook")
	await _tap(KEY_ESCAPE)
	_equal([await _shoots(_click), await _shoots(_click)], [false, true], "the click that closes Esc's panel does not, the next one does")
	await _swap_to(0)
	var hovers: Array[bool] = []
	for press: Callable in [_tap.bind(KEY_SPACE), _tap_pad.bind(JOY_BUTTON_A)]:
		await press.call()
		hovers.append(_broom.get_crane().is_on())
	_equal(hovers, [true, false], "Space hovers and the gamepad's A flies on")
	await _swap_to(1)


func _shoots(press: Callable) -> bool:
	await press.call()
	await _until(func() -> bool: return _broom.get_winch().get_state() != Winch.State.STOWED, 1.0)
	var is_out: bool = _broom.get_winch().get_state() != Winch.State.STOWED
	await _until(func() -> bool: return _broom.get_winch().get_state() == Winch.State.STOWED)
	return is_out


func _seated_to_on_foot() -> void:
	await _board()
	_hold([KEY_D, KEY_SHIFT], true)
	await _until(func() -> bool: return _input.seat_yaw_axis > 0.0)
	await _tap(KEY_E)
	await _ticks(20)
	_equal([_seat.is_seated(), _speed() < WALKING], [false, true],
			"getting off with the controls held: the wizard stays put")
	await _press_again(KEY_D)
	await _until(func() -> bool: return _speed() > WALKING)
	_equal(_speed() > WALKING, true, "pressed again, it walks")
	_hold([KEY_D, KEY_SHIFT], false)


func _on_foot_to_tumbled_and_back() -> void:
	var hands: PlayerHands = _wizard.get_node(^"HandsController") as PlayerHands
	var box: RigidBody3D = RigidBody3D.new()
	current_scene.add_child(box)
	hands.grab_body(box)
	press_key(KEY_F, true)
	await _until(func() -> bool: return _input.throw_held)
	press_key(KEY_W, true)
	_wizard.trigger_tumble(Vector3.ZERO, WizardPlayer.MIN_TUMBLE_SEC)
	await _tap(KEY_E)
	await _tap(KEY_SPACE)
	_equal([hands.is_holding(), _wizard.is_tumbled(), _seat.is_seated(), _wizard.velocity.y <= 0.0],
			[false, true, false, true], "fallen over: the throw is off, and no key grabs, boards or jumps")
	await _until(func() -> bool: return _speed() > WALKING)
	_equal([_wizard.is_tumbled(), _speed() > WALKING], [false, true], "back up, it walks on")
	_hold([KEY_W, KEY_F], false)


func _seated_to_tumbled_to_on_foot() -> void:
	await _board()
	_hold([KEY_D, KEY_SHIFT], true)
	await _until(func() -> bool: return _input.seat_turbo_held)
	_seat.force_eject_tumble(Vector3.ZERO, WizardPlayer.MIN_TUMBLE_SEC)
	await _until(func() -> bool: return not _wizard.is_tumbled())
	await _ticks(20)
	_equal([_seat.is_seated(), _speed() < WALKING, _input.sprint_held], [false, true, false],
			"thrown off the broom: the controls held aboard do not run away with the wizard")
	_hold([KEY_D, KEY_SHIFT], false)


## Every field that anything reads while the shared keys, the mouse button and the
## gamepad's trigger go down. Long enough for V to shut the signal wheel when it is let go.
func _heard() -> Array[StringName]:
	var fields: Dictionary[StringName, bool] = {}
	_hold(SHARED_KEYS, true)
	press_mouse(MOUSE_BUTTON_LEFT, true)
	press_trigger(1.0)
	for tick: int in 20:
		await physics_frame
		var now: Dictionary = _input.make_snapshot()
		for field: StringName in now:
			if now[field]:
				fields[field] = true
	_hold(SHARED_KEYS, false)
	press_mouse(MOUSE_BUTTON_LEFT, false)
	press_trigger(0.0)
	await _until(func() -> bool: return not _seat.is_sliding())
	await _ticks(4)
	var names: Array[StringName] = fields.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return names


## E takes the nearest thing, which must be the broom and not a hat lost in a fall.
func _board() -> void:
	for hat: Node in get_nodes_in_group(&"detached_cosmetic"):
		hat.free()
	_wizard.global_position = _broom.global_position + Vector3(-1.6, -0.6, 1.0)
	await _ticks(2)
	await _tap(KEY_E)
	await _until(_seat.is_seated)


func _swap_to(seat: int) -> void:
	await _tap(KEY_R)
	await _until(func() -> bool: return _seat.get_seat_index() == seat and not _seat.is_sliding())


func _speed() -> float:
	return Vector2(_wizard.velocity.x, _wizard.velocity.z).length()


func _hold(keys: Array[Key], down: bool) -> void:
	for key: Key in keys:
		press_key(key, down)


func _press_again(key: Key) -> void:
	await _tap(key, [false, true])


func _tap(key: Key, order: Array[bool] = [true, false]) -> void:
	for down: bool in order:
		press_key(key, down)
		await _ticks(4)


func _click() -> void:
	press_mouse(MOUSE_BUTTON_LEFT, true)
	await _ticks(4)
	press_mouse(MOUSE_BUTTON_LEFT, false)


func _tap_pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		press_pad(button, down)
		await _ticks(4)
