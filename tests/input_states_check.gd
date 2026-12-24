extends RoomCheck
## Presses real keys and gamepad buttons and looks at what the wizard does with them
## before, during and after each change of state.
## Intent: docs/CONTRACTS.md 2.3, "nenhum input vaza entre estados", with a test for
## each transition of its table (docs/PROGRESS.md M1.3).
## Run: godot --headless --path . --script res://tests/input_states_check.gd

const WORLD_PATH: String = "res://scenes/main/online_world.tscn"
## Keys that mean one thing on foot and another in a seat, and the two that always count.
const SHARED_KEYS: Array[Key] = [KEY_W, KEY_SHIFT, KEY_CTRL, KEY_F, KEY_R, KEY_V, KEY_T]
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
	net.create_room()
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
	await _on_foot_to_seated()
	await _seat_to_seat()
	await _pad_button_leaves_only_on_the_ground()
	await _seated_to_on_foot()
	await _on_foot_to_tumbled_and_back()
	await _seated_to_tumbled_to_on_foot()
	net.leave_room()
	_finish("INPUT STATES")


func _each_state_hears_its_own_keys() -> void:
	_equal(await _heard(), [&"cast_edge", &"crouch", &"move", &"ping_edge", &"spell_next_edge",
			&"sprint", &"throw_edge", &"throw_held", &"voice_ptt"], "on foot: walking, hands and magic")
	await _board()
	_equal(await _heard(), [&"ping_edge", &"seat_alt", &"seat_brake", &"seat_swap_edge", &"seat_turbo",
			&"seat_verb_edge", &"seat_verb_held", &"voice_ptt"], "seated: only what flies the broom")
	await _tap(KEY_E)
	_wizard.trigger_tumble(Vector3.ZERO, WizardPlayer.MAX_TUMBLE_SEC)
	_equal(await _heard(), [&"ping_edge", &"voice_ptt"], "fallen over: only talking and pinging")
	await _until(func() -> bool: return not _wizard.is_tumbled())


## "Forward" is also "up", and Shift runs on foot and is the turbo in seat 1.
func _on_foot_to_seated() -> void:
	press_key(KEY_W, true)
	press_key(KEY_SHIFT, true)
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
	await _tap(KEY_R)
	await _until(func() -> bool: return _seat.get_seat_index() == 1 and not _seat.is_sliding())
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
	await _tap_pad(JOY_BUTTON_X)
	_equal([_denials, _seat.is_seated()], [[&"seat_without_verb"], true],
			"in the air the gamepad's X is the verb of the seat")
	await _tap(KEY_E)
	_equal([_denials, _seat.is_seated()], [[&"seat_without_verb", &"broom_not_anchored"], true],
			"and E says why nobody gets off")
	press_key(KEY_CTRL, true)
	await _until(_broom.is_braking)
	_equal([_broom.is_braking(), _wizard.is_crouching()], [true, false], "Ctrl brakes and does not crouch")
	press_key(KEY_CTRL, false)
	_put_broom_back()
	await _until(_broom.is_anchored)
	await _tap_pad(JOY_BUTTON_X)
	_equal(_seat.is_seated(), false, "on the ground the gamepad's X gets off")


func _seated_to_on_foot() -> void:
	await _board()
	press_key(KEY_D, true)
	press_key(KEY_SHIFT, true)
	await _until(func() -> bool: return _input.seat_yaw_axis > 0.0)
	await _tap(KEY_E)
	await _ticks(20)
	_equal([_seat.is_seated(), _speed() < WALKING], [false, true],
			"getting off with the controls held: the wizard stays put")
	await _press_again(KEY_D)
	await _until(func() -> bool: return _speed() > WALKING)
	_equal(_speed() > WALKING, true, "pressed again, it walks")
	press_key(KEY_D, false)
	press_key(KEY_SHIFT, false)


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
	press_key(KEY_W, false)
	press_key(KEY_F, false)


func _seated_to_tumbled_to_on_foot() -> void:
	await _board()
	press_key(KEY_D, true)
	press_key(KEY_SHIFT, true)
	await _until(func() -> bool: return _input.seat_turbo_held)
	_seat.force_eject_tumble(Vector3.ZERO, WizardPlayer.MIN_TUMBLE_SEC)
	await _until(func() -> bool: return not _wizard.is_tumbled())
	await _ticks(20)
	_equal([_seat.is_seated(), _speed() < WALKING, _input.sprint_held], [false, true, false],
			"thrown off the broom: the controls held aboard do not run away with the wizard")
	press_key(KEY_D, false)
	press_key(KEY_SHIFT, false)


## Every field that anything reads while the shared keys and the gamepad's trigger go down.
func _heard() -> Array[StringName]:
	var fields: Dictionary[StringName, bool] = {}
	for key: Key in SHARED_KEYS:
		press_key(key, true)
	_trigger(1.0)
	for tick: int in 6:
		await physics_frame
		var now: Dictionary = _input.make_snapshot()
		for field: StringName in now:
			if now[field]:
				fields[field] = true
	for key: Key in SHARED_KEYS:
		press_key(key, false)
	_trigger(0.0)
	await _until(func() -> bool: return not _seat.is_sliding())
	await _ticks(4)
	var names: Array[StringName] = fields.keys()
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return names


## E takes the nearest thing, which must be the broom and not a hat lost in a fall.
func _board() -> void:
	for group: StringName in [&"detached_cosmetic", &"grabbable"]:
		get_nodes_in_group(group).map(func(thing: Node) -> void: thing.free())
	_wizard.global_position = _broom.global_position + Vector3(-1.6, -0.6, 1.0)
	await _ticks(2)
	await _tap(KEY_E)
	await _until(_seat.is_seated)


func _put_broom_back() -> void:
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_broom)


func _speed() -> float:
	return Vector2(_wizard.velocity.x, _wizard.velocity.z).length()


func _press_again(key: Key) -> void:
	press_key(key, false)
	await _ticks(4)
	press_key(key, true)
	await _ticks(4)


func _tap(key: Key) -> void:
	press_key(key, true)
	await _ticks(4)
	press_key(key, false)
	await _ticks(4)


func _tap_pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _ticks(4)


func _trigger(value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = value
	Input.parse_input_event(event)


func _ticks(count: int) -> void:
	for tick: int in count:
		await physics_frame
