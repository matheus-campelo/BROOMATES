extends SceneTree
## Diretor do video do passe de vida na animacao (M0.5): idle longo P1+P2
## -> andar/correr/parar (follow-through) -> viradas rapidas (estrela/barba)
## -> pular/pousar -> agachar -> caixa leve/pesada -> tombo -> vassoura
## sentado vivo. Inputs reais via Input.action_press; movie maker 30 fps.

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
var _p1: WizardPlayer
var _p2: WizardPlayer
var _broom: Broom
var _cam: ThirdPersonCamera
var _frame: int = 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(30)
	_p1 = world.get_node("WizardPlayer") as WizardPlayer
	_p2 = world.get_node("WizardPlayerP2") as WizardPlayer
	_broom = world.get_node("Broom") as Broom
	_cam = _p1.get_node("CameraRig") as ThirdPersonCamera
	# Staging em area aberta (longe do pad/obstaculos): caixas reposicionadas.
	var light: RigidBody3D = world.get_node("TestLightBox") as RigidBody3D
	var heavy: RigidBody3D = world.get_node("TestHeavyCrate") as RigidBody3D
	light.global_position = Vector3(-3.4, 0.5, 9.0)
	light.linear_velocity = Vector3.ZERO
	heavy.global_position = Vector3(3.4, 0.6, 9.0)
	heavy.linear_velocity = Vector3.ZERO
	_p1.global_position = Vector3(0.0, 0.1, 9.0)
	_p1.velocity = Vector3.ZERO
	_p2.global_position = Vector3(1.9, 0.1, 9.4)
	_p2.velocity = Vector3.ZERO
	_face_visual(_p2, _p2.global_position + Vector3(0.0, 0.0, 6.0))
	await _frames(20)
	_cam.set_inspect_zoom(true)
	_log("idle vivo P1+P2 (respiracao, sway, estrela)")
	await _orbit(420, 0.9)
	_cam.set_inspect_zoom(false)
	await _frames(40)
	_log("andar, correr e parar (follow-through dos bracos)")
	await _walk_to(Vector3(-4.5, 0.0, 9.0), false, 300)
	await _walk_to(Vector3(4.5, 0.0, 9.0), true, 400)
	await _frames(95)
	_log("viradas rapidas 180 (chapeu/estrela/barba com lag)")
	for turn: int in 3:
		_cam.apply_look_delta(PI, 0.0)
		Input.action_press(&"move_forward")
		await _frames(42)
		Input.action_release(&"move_forward")
		await _frames(55)
	_log("pular e pousar (absorcao), agachar")
	await _tap(&"jump")
	await _frames(85)
	Input.action_press(&"crouch")
	await _frames(70)
	Input.action_release(&"crouch")
	await _frames(45)
	_log("caixa leve: agarrar e carregar")
	await _walk_to(Vector3(-3.4, 0.0, 10.1), false, 500)
	await _grab_at(Vector3(-3.4, 0.5, 9.0))
	await _orbit(80, 2.6)
	await _frames(70)
	await _orbit(80, -2.6)
	await _walk_to(Vector3(1.5, 0.0, 9.6), false, 400)
	await _orbit(80, 2.6)
	await _frames(60)
	await _orbit(80, -2.6)
	await _tap(&"grab_interact")
	await _frames(35)
	light.global_position = Vector3(-8.0, 0.5, 12.0)
	light.linear_velocity = Vector3.ZERO
	_log("caixa pesada: esforco e tremor")
	await _walk_to(Vector3(3.4, 0.0, 10.2), false, 500)
	await _grab_at(Vector3(3.4, 0.6, 9.0))
	await _orbit(80, 2.6)
	await _frames(80)
	await _orbit(80, -2.6)
	await _walk_to(Vector3(-1.5, 0.0, 9.6), false, 500)
	await _orbit(80, 2.6)
	await _frames(70)
	await _orbit(80, -2.6)
	await _tap(&"grab_interact")
	await _frames(35)
	_log("tombo no pad e recolha")
	await _walk_to(Vector3(0.0, 0.0, 2.0), true, 600)
	await _frames(130)
	for slot: StringName in [&"hat", &"beard"]:
		if _p1.is_cosmetic_detached(slot):
			_p1.reattach_cosmetic(slot)
	await _frames(40)
	_log("vassoura: embarcar, sentado vivo, decolar curto e pousar")
	await _walk_to(_broom.global_position + Vector3(3.4, 0.0, 0.0), true, 800)
	await _walk_to(_broom.global_position + Vector3(1.3, 0.0, 0.0), false, 300)
	_face(_broom.global_position)
	await _frames(20)
	await _tap(&"grab_interact")
	await _tap(&"p2_interact")  # P2 no Assento 2 p/ altitude
	await _frames(60)
	print("ANIM DEMO sentado=", _p1.is_seated())
	await _orbit(170, 1.25)
	await _frames(50)
	Input.action_press(&"p2_alt_up")
	await _frames(150)
	Input.action_release(&"p2_alt_up")
	Input.action_press(&"p1_yaw_right")
	await _frames(80)
	Input.action_release(&"p1_yaw_right")
	Input.action_press(&"p2_alt_down")
	for i: int in 600:
		await _tick()
		if _broom.is_anchored():
			break
	_release_all()
	await _frames(70)
	_log("fim: idle final")
	await _orbit(150, 0.5)
	_release_all()
	print("ANIM DEMO DONE frames=%d segundos=%.1f" % [_frame, float(_frame) / 60.0])
	quit(0)


func _grab_at(target: Vector3) -> void:
	var hands: PlayerHands = _p1.get_node("HandsController") as PlayerHands
	for attempt: int in 6:
		_face(target)
		await _frames(12)
		await _tap(&"grab_interact")
		await _frames(25)
		if hands.is_holding():
			print("ANIM DEMO grab OK peso=%d" % int(hands.get_hold_weight()))
			return
		await _walk_to(target + Vector3(0.0, 0.0, 1.0), false, 120)
	print("ANIM DEMO grab FALHOU alvo=", target)


func _walk_to(target: Vector3, sprint: bool, max_frames: int) -> void:
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	for i: int in max_frames:
		var flat: Vector3 = target - _p1.global_position
		flat.y = 0.0
		if flat.length() < 0.65:
			break
		_face(target)
		await _tick()
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _frames(12)


func _face(target: Vector3) -> void:
	var dir: Vector3 = target - _p1.global_position
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		return
	var desired: float = atan2(-dir.x, -dir.z)
	var delta: float = angle_difference(_cam.get_yaw(), desired)
	_cam.apply_look_delta(clampf(delta, -0.06, 0.06), 0.0)


func _face_visual(player: WizardPlayer, target: Vector3) -> void:
	var dir: Vector3 = target - player.global_position
	var visual: Node3D = player.get_node("VisualRoot") as Node3D
	visual.rotation.y = atan2(-dir.x, -dir.z)


func _orbit(frames: int, total_yaw: float) -> void:
	for i: int in frames:
		_cam.apply_look_delta(total_yaw / float(frames), 0.0)
		await _tick()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)


func _tick() -> void:
	_frame += 1
	await physics_frame


func _frames(count: int) -> void:
	for i: int in count:
		await _tick()


func _release_all() -> void:
	for action: StringName in [&"move_forward", &"sprint", &"crouch", &"jump",
			&"grab_interact", &"p1_yaw_left", &"p1_yaw_right", &"p1_turbo",
			&"p2_alt_up", &"p2_alt_down", &"p2_winch", &"p2_interact", &"p2_bell"]:
		Input.action_release(action)


func _log(text: String) -> void:
	print("ANIM DEMO t=%.1fs %s" % [float(_frame) / 60.0, text])
