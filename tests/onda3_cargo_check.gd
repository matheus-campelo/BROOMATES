extends SceneTree # seconds: 21 # green: ^ONDA3_CARGO: PASS
## Prova focada Onda 3 (cargo): guardar/tirar caixa do cesto em jogo
## (E/F do P1, [,] do P2), set_cargo com kg/lateral, tilt em voo,
## campainha em voo e Enter=freio sem desembarcar. Complementa
## onda3_p2_verbs_check.gd (device/E/assento/ajuda/camera).
## Rodar: godot --headless --path . --script res://tests/onda3_cargo_check.gd

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")

var _failures: int = 0
var _p1: WizardPlayer = null; var _p2: WizardPlayer = null
var _broom: Broom = null; var _cargo: BroomCargo = null
var _hud: PlayerHud = null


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
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(90)
	_p1 = world.get_node(^"WizardPlayer") as WizardPlayer
	_p2 = world.get_node(^"WizardPlayerP2") as WizardPlayer
	_broom = world.get_node(^"Broom") as Broom
	_cargo = _broom.get_node(^"BroomCargo") as BroomCargo
	_hud = _p1.get_node(^"PlayerHud") as PlayerHud
	_check(_broom.is_anchored() and _cargo != null, "staging: vassoura ancorada c/ cesto")
	await _test_cargo(world)
	await _test_flight_bell_tilt()
	print("ONDA3_CARGO: %s (%d falhas)" % [
		"PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)


func _grab(wizard: WizardPlayer, box: RigidBody3D, tap: Callable) -> void:
	_teleport(wizard, Vector3(8.0, 0.05, 7.0), 0.0)
	box.global_position = Vector3(8.0, 0.55, 5.8)
	box.linear_velocity = Vector3.ZERO
	box.sleeping = false
	await _frames(15)
	await tap.call()


func _test_cargo(world: Node3D) -> void:
	var heavy: RigidBody3D = world.get_node(^"TestHeavyCrate") as RigidBody3D
	var light: RigidBody3D = world.get_node(^"TestLightBox") as RigidBody3D
	await _grab(_p1, heavy, func() -> void: await _tap(&"grab_interact"))
	_check(_hands(_p1).is_holding(), "staging: P1 segurando a pesada")
	_teleport(_p1, _broom.global_position + Vector3(1.7, -0.6, 0.0), -PI / 2.0)
	await _frames(15)
	_check(_hud.get_prompt_text().contains("[E] Guardar no cesto"),
		"prompt: guardar no cesto", _hud.get_prompt_text())
	await _tap(&"grab_interact")
	_check(not _hands(_p1).is_holding() and _cargo.get_count() == 1,
		"E perto da vassoura guarda no cesto (nao solta no chao)")
	_check(absf(_broom.get_cargo_kg() - 40.0) < 0.1
		and _broom.get_cargo_lateral_m() > 0.4,
		"set_cargo ligado: 40 kg a direita", "kg=%.1f lat=%.2f" % [
			_broom.get_cargo_kg(), _broom.get_cargo_lateral_m()])
	_check(_broom.get_cargo_tilt_rad() < -0.05, "tilt de carga entorta p/ o peso",
		"tilt=%.3f" % _broom.get_cargo_tilt_rad())
	var anchor: Marker3D = _broom.get_node(^"CargoAnchor") as Marker3D
	var place: Vector3 = anchor.to_local(heavy.global_position)
	var rim: Vector3 = _broom.get_look().get_rim()
	_check(place.x > 0.2 and place.x < rim.x and absf(place.z) < rim.z
		and place.y > 0.0 and place.y < 1.0,
		"caixa no cesto, do lado que pesa", "place=%s" % place)
	_check(heavy.is_visible_in_tree(), "quem olha o cesto ve a propria caixa")
	await _grab(_p2, light, func() -> void: await _tap_key(KEY_COMMA))
	_teleport(_p2, _broom.global_position + Vector3(-1.7, -0.6, 0.0), PI / 2.0)
	await _frames(15)
	await _tap_key(KEY_COMMA)
	_check(_cargo.get_count() == 2 and _cargo.is_full()
		and absf(_broom.get_cargo_kg() - 47.5) < 0.1,
		"P2 [,] guarda a leve do outro lado: cesto cheio 47,5 kg",
		"kg=%.1f lat=%.2f" % [_broom.get_cargo_kg(), _broom.get_cargo_lateral_m()])
	_teleport(_p1, _broom.global_position + Vector3(1.7, -0.6, 0.0))
	await _frames(10)
	_check(_hud.get_prompt_text().contains("[F] Tirar caixa do cesto"),
		"prompt: tirar do cesto com F")
	await _tap(&"throw_use")
	_check(_hands(_p1).get_held_body() == light and _cargo.get_count() == 1,
		"F tira a ultima caixa (LIFO) p/ as maos do P1")
	_teleport(_p1, Vector3(8.0, 0.05, 7.0))
	await _frames(10)
	await _tap(&"grab_interact")  # solta longe
	_teleport(_p2, _broom.global_position + Vector3(-1.7, -0.6, 0.0))
	await _frames(10)
	await _tap_key(KEY_COMMA)
	_check(_hands(_p2).get_held_body() == heavy and _cargo.get_count() == 0
		and _broom.get_cargo_kg() < 0.1,
		"[,] maos livres tira a pesada do cesto p/ o P2")
	_teleport(_p2, Vector3(-8.0, 0.05, 7.0))
	await _frames(10)
	await _tap_key(KEY_COMMA)  # solta longe
	# Deposita a pesada de novo p/ o voo com tilt (leve longe do staging).
	light.global_position = Vector3(-12.0, 0.5, -12.0)
	light.linear_velocity = Vector3.ZERO
	await _grab(_p1, heavy, func() -> void: await _tap(&"grab_interact"))
	_teleport(_p1, _broom.global_position + Vector3(1.7, -0.6, 0.0), -PI / 2.0)
	await _frames(15)
	await _tap(&"grab_interact")
	_check(_cargo.get_count() == 1 and absf(_broom.get_cargo_kg() - 40.0) < 0.1,
		"pesada de volta no cesto p/ voar (40 kg)")


func _test_flight_bell_tilt() -> void:
	_teleport(_p1, _broom.global_position + Vector3(1.6, -0.6, 0.0))
	_teleport(_p2, _broom.global_position + Vector3(-1.6, -0.6, 0.0))
	await _frames(10)
	await _tap(&"grab_interact")
	await _tap(&"p2_interact")
	if not _seat(_p2).is_seated():
		await _tap(&"p2_interact")  # staging fisico: segundo toque do jogador
	_check(_broom.get_crew_count() == 2, "embarque p/ voo com carga")
	Input.action_press(&"p2_alt_up")
	for i: int in 300:
		await physics_frame
		if _broom.global_position.y >= 3.2:
			break
	_check(not _broom.is_anchored() and _broom.global_position.y >= 3.2,
		"decolou com carga no cesto (y=%.2f)" % _broom.global_position.y)
	var min_roll: float = 0.0
	for i: int in 180:  # alt segurado: mede o roll assentado no voo
		await physics_frame
		var roll: float = atan2(_broom.global_transform.basis.x.y,
			_broom.global_transform.basis.y.y)
		min_roll = minf(min_roll, roll)
	Input.action_release(&"p2_alt_up")
	_check(min_roll < -0.04, "voo entortado p/ o lado da carga",
		"roll=%.3f" % min_roll)
	_check(_hud.get_prompt_text().contains("[,] campainha")
		and _hud.get_prompt_text().contains("[Enter] freio"),
		"prompt em voo: freio + campainha", _hud.get_prompt_text())
	var driver: Node = _p2.get_node(^"InteractionArbiter")
	var bells_before: int = int(driver.call(&"get_bell_count"))
	await _tap_key(KEY_COMMA)
	_check(int(driver.call(&"get_bell_count")) == bells_before + 1,
		"campainha funciona em voo")
	await _tap(&"p2_interact")  # Enter em voo = freio, nao desembarque
	_check(_seat(_p2).is_seated(), "Enter em voo freia, nao desembarca o P2")
	Input.action_press(&"p2_alt_down")
	Input.action_press(&"p2_winch")
	for i: int in 600:
		await physics_frame
		if _broom.is_anchored():
			break
	Input.action_release(&"p2_alt_down")
	Input.action_release(&"p2_winch")
	_check(_broom.is_anchored(), "pousou e ancorou com carga")
	await _tap(&"grab_interact")
	await _tap(&"p2_interact")
	_check(_broom.get_crew_count() == 0, "desembarque final, cada um sua tecla")
