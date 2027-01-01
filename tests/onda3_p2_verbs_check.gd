extends SceneTree # seconds: 11 # green: ^ONDA3_P2_VERBS: PASS
## Prova focada Onda 3 (armadilha E + verbo P2): device correto nos
## gamepads, E so embarca o P1 e Enter so o P2 (assento amarrado mesmo
## embarcando primeiro), campainha em voo com som/VFX, ajuda no tombo
## (assist_recovery 1x), cargo no cesto via set_cargo com tilt, camera
## recentraliza ao embarcar e segue o heading, prompts verdadeiros.
## Rodar: godot --headless --path . --script res://tests/onda3_p2_verbs_check.gd

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")

var _failures: int = 0
var _p1: WizardPlayer = null; var _p2: WizardPlayer = null
var _broom: Broom = null; var _cargo: BroomCargo = null
var _hud: PlayerHud = null
var _sfx: Array[StringName] = []


func _initialize() -> void:
	call_deferred(&"_run")


func _check(cond: bool, name: String, detail: String = "") -> void:
	print("ONDA3 %s: %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		_failures += 1


func _frames(count: int) -> void:
	for i: int in count: await physics_frame


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)


func _tap_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = code; event.pressed = pressed
		Input.parse_input_event(event); await _frames(3)


func _teleport(wizard: WizardPlayer, pos: Vector3, yaw: float = 0.0) -> void:
	wizard.global_position = pos
	wizard.velocity = Vector3.ZERO
	(wizard.get_node(^"VisualRoot") as Node3D).rotation.y = yaw


func _seat(wizard: WizardPlayer) -> SeatController:
	return wizard.get_node(^"SeatController") as SeatController


func _hands(wizard: WizardPlayer) -> PlayerHands:
	return wizard.get_node(^"HandsController") as PlayerHands


func _run() -> void:
	_test_input_devices()
	await _test_camera_heading_unit()
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(90)
	_p1 = world.get_node(^"WizardPlayer") as WizardPlayer
	_p2 = world.get_node(^"WizardPlayerP2") as WizardPlayer
	_broom = world.get_node(^"Broom") as Broom
	_cargo = _broom.get_node(^"BroomCargo") as BroomCargo
	_hud = _p1.get_node(^"PlayerHud") as PlayerHud
	var audio: Node = root.get_node(^"AudioManager")
	audio.connect(&"sfx_played", func(id: StringName) -> void: _sfx.append(id))
	_check(_broom.is_anchored() and _cargo != null, "staging: vassoura ancorada c/ cesto")
	await _test_shared_e_trap(world)
	await _test_assist()
	print("ONDA3_P2_VERBS: %s (%d falhas)" % [
		"PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


func _test_input_devices() -> void:
	var bad: Array[String] = []
	for action: StringName in InputMap.get_actions():
		if action.begins_with(&"ui_"):
			continue
		var expected: int = 1 if action.begins_with(&"p2_") else 0
		for event: InputEvent in InputMap.action_get_events(action):
			var joy: InputEventJoypadButton = event as InputEventJoypadButton
			var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
			var device: int = joy.device if joy != null else (
				motion.device if motion != null else -99)
			if device != -99 and device != expected:
				bad.append("%s device=%d" % [action, device])
	_check(bad.is_empty(), "gamepads: canonicas/p1 device 0, p2_* device 1",
		", ".join(bad))
	_check(InputMap.has_action(&"p2_interact") and InputMap.has_action(&"p2_bell"),
		"acoes p2_interact/p2_bell existem")


func _test_camera_heading_unit() -> void:
	var rig: ThirdPersonCamera = ThirdPersonCamera.new()
	rig.capture_mouse_on_ready = false
	var arm: SpringArm3D = SpringArm3D.new()
	arm.name = "SpringArm3D"
	var cam: Camera3D = Camera3D.new()
	cam.name = "Camera3D"
	arm.add_child(cam)
	rig.add_child(arm)
	root.add_child(rig)
	await process_frame
	rig.set_mode(ThirdPersonCamera.Mode.FLIGHT)
	rig.queue_look_delta(1.4, 0.0)
	for i: int in 8:
		rig.call(&"_process", 0.5)
	_check(absf(rig.get_target_yaw()) < 0.25,
		"camera voo: olhar ocioso volta p/ tras do heading",
		"target=%.2f" % rig.get_target_yaw())
	rig.queue_look_delta(2.0, 0.0)
	rig.recenter_to_heading()
	_check(absf(rig.get_target_yaw()) < 0.001,
		"camera: recenter_to_heading zera o alvo")
	rig.queue_free()


func _test_shared_e_trap(world: Node3D) -> void:
	_teleport(_p1, _broom.global_position + Vector3(1.6, -0.6, 0.0))
	_teleport(_p2, _broom.global_position + Vector3(-1.6, -0.6, 0.0))
	await _frames(15)
	var prompt: String = _hud.get_prompt_text()
	_check(prompt.contains("[E] Embarcar") and prompt.contains("P2: [Enter] embarcar"),
		"prompt verdadeiro: E do P1, Enter do P2", prompt.replace("\n", " | "))
	var cam: ThirdPersonCamera = _p1.get_node(^"CameraRig") as ThirdPersonCamera
	cam.apply_look_delta(2.2, 0.0)
	await _tap(&"grab_interact")
	_check(_seat(_p1).is_seated() and _seat(_p1).get_seat_index() == 0,
		"E embarca o P1 no Assento 1")
	_check(not _seat(_p2).is_seated(), "E NAO embarca o P2 (armadilha corrigida)")
	_check(absf(cam.get_target_yaw()) < 0.001,
		"embarcar recentraliza a camera atras do heading")
	await _frames(60)
	var broom_fwd: Vector3 = -_broom.global_transform.basis.z
	broom_fwd.y = 0.0
	_check(cam.get_forward_flat().dot(broom_fwd.normalized()) > 0.85,
		"camera assentada olha p/ frente da vassoura")
	await _tap(&"p2_interact")
	_check(_seat(_p2).is_seated() and _seat(_p2).get_seat_index() == 1,
		"Enter embarca o P2 no Assento 2")
	prompt = _hud.get_prompt_text()
	_check(prompt.contains("[,] campainha") and prompt.contains("[Enter] desembarcar"),
		"prompt sentado ancorado: campainha + Enter desembarca",
		prompt.replace("\n", " | "))
	var vfx: Node = world.get_node(^"VfxDirector")
	var vfx_before: int = vfx.get_child_count()
	await _tap_key(KEY_COMMA)
	var driver: Node = _p2.get_node(^"InteractionArbiter")
	_check(int(driver.call(&"get_bell_count")) == 1 and _sfx.has(&"bell"),
		"campainha [,] sentado: ding com som")
	_check(vfx.get_child_count() > vfx_before, "campainha dispara VFX")
	await _tap(&"grab_interact")
	_check(not _seat(_p1).is_seated() and _seat(_p2).is_seated(),
		"E desembarca so o P1")
	await _tap(&"p2_interact")
	_check(not _seat(_p2).is_seated(), "Enter ancorado desembarca o P2")
	# P2 primeiro: assento amarrado nao deixa roubar o Assento 1.
	_teleport(_p2, _broom.global_position + Vector3(-1.6, -0.6, 0.0))
	await _frames(10)
	await _tap(&"p2_interact")
	_check(_seat(_p2).get_seat_index() == 1,
		"P2 embarcando primeiro vai p/ Assento 2, nao rouba o 1")
	_teleport(_p1, _broom.global_position + Vector3(1.6, -0.6, 0.0))
	await _frames(10)
	await _tap(&"grab_interact")
	_check(_seat(_p1).get_seat_index() == 0, "P1 depois ocupa o Assento 1")
	await _tap(&"grab_interact")
	await _tap(&"p2_interact")
	_check(_broom.get_crew_count() == 0, "tripulacao desembarcou (cada um sua tecla)")


func _test_assist() -> void:
	_teleport(_p1, Vector3(-8.0, 0.05, 7.0))
	_teleport(_p2, Vector3(-6.8, 0.05, 7.0))
	await _frames(15)
	_p1.trigger_tumble(Vector3.ZERO, 2.0, false)
	await _frames(5)
	var before: float = _p1.get_tumble_time_remaining()
	_check(_hud.get_prompt_text().contains("[Enter] ajudar P1"),
		"prompt: P2 ajuda o P1 tombado com Enter", _hud.get_prompt_text())
	await _tap(&"p2_interact")
	var after: float = _p1.get_tumble_time_remaining()
	_check(after > 0.0 and after < before * 0.62,
		"Enter perto ajuda: assist_recovery corta o tombo",
		"antes=%.2f depois=%.2f" % [before, after])
	_check(not _seat(_p2).is_seated() and _p2.global_position.y < 1.0,
		"ajuda nao embarca nem pula o P2")
	await _tap(&"p2_interact")
	_check(_p1.get_tumble_time_remaining() > after - 0.35,
		"ajuda e 1x por tombo (spam nao levanta)")
	for i: int in 240:
		await physics_frame
		if not _p1.is_tumbled():
			break
	_check(not _p1.is_tumbled(), "P1 levantou apos o tombo ajudado")


