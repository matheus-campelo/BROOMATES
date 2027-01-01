extends RoomCheck # seconds: 10 # green: ^PROMPT KEY SUMMARY: [1-9][0-9]* passed, 0 failed
## Reads the prompt on the screen, presses the key it names and looks at what happened,
## where two things are within reach at once.
## Intent: "The prompt must always say what the key does", the fix of a prompt that offered
## the broom while E used the phone; CONTRACTS 2.4 for the gamepad.
## Run: godot --headless --path . --script res://tests/prompt_key_check.gd

var _wizard: WizardPlayer
var _broom: Broom
var _hud: PlayerHud


func _run() -> void:
	Engine.max_fps = 60
	await _beside_a_fallen_partner_and_the_broom()
	await _beside_the_phone_and_the_broom()
	_finish("PROMPT KEY")


func _beside_the_phone_and_the_broom() -> void:
	var net: NetworkManagerNode = root.get_node(^"NetworkManager") as NetworkManagerNode
	net.transport = EnetTransport.new(_port)
	await _gather([net, _new_game(_port, "friend")] as Array[NetworkManagerNode])
	await _enter("res://scenes/main/online_world.tscn")
	var phone: Phone = current_scene.find_children("*", "Node3D", true, false).filter(
			func(node: Node) -> bool: return node is Phone)[0]
	var panel: CanvasItem = phone.get_node(^"Screen/Panel") as CanvasItem
	var stand: Vector3 = phone.global_transform * Vector3(0.2, 0.0, -1.6)
	await _park(phone.global_transform * Vector3(-2.2, 0.6, -1.4))
	await _stand_at(stand)
	_equal([_wizard.global_position.distance_to(_broom.global_position) < Reaches.BROOM_M,
			Interactable.near(_wizard) != null], [true, true], "broom and phone are both within reach")
	for press: Callable in [_press_e, func(down: bool) -> void: press_pad(JOY_BUTTON_X, down)]:
		await _shows_line("[E] Chamar um amigo")
		await _tap(press)
		_equal([panel.visible, SeatController.of(_wizard).is_seated()], [true, false],
				"the key uses the phone, as the prompt said")
		await _tap(func(down: bool) -> void: press_key(KEY_ESCAPE, down))
		await _until(func() -> bool: return not panel.visible)
	await _stand_at(_broom.global_position + phone.global_basis.x * -1.8)
	await _shows_line("[E] Embarcar na vassoura")
	await _tap(_press_e)
	_equal(SeatController.of(_wizard).is_seated(), true, "away from the phone the key boards")
	net.leave_room()


## Two on one screen: E helps before it boards, so the first line says help.
func _beside_a_fallen_partner_and_the_broom() -> void:
	await _enter("res://scenes/main/game_world.tscn")
	var partner: WizardPlayer = current_scene.get_node(^"WizardPlayerP2") as WizardPlayer
	await _stand_at(_broom.global_position + Vector3(-2.0, 0.0, 0.0))
	partner.global_position = _wizard.global_position + Vector3(-1.2, 0.0, 0.0)
	partner.trigger_tumble(Vector3.ZERO, WizardPlayer.MAX_TUMBLE_SEC)
	var helped: Array[CharacterBody3D] = []
	(_wizard.get_node(^"InteractionArbiter") as InteractionArbiter).assist_given.connect(
			helped.append)
	await _shows_line("[E] Ajudar P2 a levantar")
	await _tap(_press_e)
	_equal([helped, SeatController.of(_wizard).is_seated()], [[partner], false],
			"the key helps, as the prompt said")


func _press_e(down: bool) -> void:
	press_key(KEY_E, down)


func _enter(world: String) -> void:
	change_scene_to_file(world)
	await scene_changed
	_wizard = current_scene.get_node(^"WizardPlayer") as WizardPlayer
	_broom = current_scene.get_node(^"Broom") as Broom
	_hud = _wizard.get_node(^"PlayerHud") as PlayerHud
	await _until(func() -> bool: return _broom.is_anchored() and _wizard.is_on_floor())


func _park(there: Vector3) -> void:
	(current_scene.get_node(^"GreyboxArena/SpawnPoints/BroomSpawnPoint") as Node3D) \
			.global_position = there
	(current_scene.get_node(^"GreyboxArena") as GreyboxArena).queue_return(_broom)
	await _until(func() -> bool:
		return _broom.is_anchored() and _broom.global_position.distance_to(there) < 1.0)


func _stand_at(there: Vector3) -> void:
	_wizard.global_position = there
	_wizard.velocity = Vector3.ZERO
	for i: int in 20:
		await physics_frame


func _shows_line(expected: String) -> void:
	await _until(func() -> bool: return _hud.get_prompt_text().get_slice("\n", 0) == expected)
	_equal(_hud.get_prompt_text().get_slice("\n", 0), expected, "the prompt")


func _tap(press: Callable) -> void:
	for down: bool in [true, false]:
		press.call(down)
		for i: int in 6:
			await physics_frame
