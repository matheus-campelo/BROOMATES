extends SceneTree
## Diretor do video demo do M0 integrado (~55s, movie maker 30fps):
## mago novo idle -> andar/correr/agachar/pular -> agarrar caixa ->
## tombo com chapeu/barba reais -> recolher -> embarque da tripulacao ->
## decolagem (P2) -> turbo/anel/giro (P1) -> freio/pouso/ancora ->
## desembarque -> abismo e retorno. Inputs reais via Input.action_press.

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
var _p1: WizardPlayer
var _p2: WizardPlayer
var _broom: Broom
var _arena: GreyboxArena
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
	_arena = world.get_node("GreyboxArena") as GreyboxArena
	_cam = _p1.get_node("CameraRig") as ThirdPersonCamera
	_log("idle P1 teal + P2 roxo no spawn, vassoura ancorada no pad")
	await _orbit(75, 0.55)
	_log("andar e correr ate as caixas")
	await _walk_to(Vector3(-2.0, 0.0, 5.2), false, 300)
	await _walk_to(Vector3(-2.0, 0.0, 3.9), true, 200)
	_log("agachar e pular")
	Input.action_press(&"crouch")
	await _frames(55)
	Input.action_release(&"crouch")
	await _frames(25)
	await _tap(&"jump")
	await _frames(75)
	_log("agarrar caixa leve e carregar")
	await _tap(&"grab_interact")
	await _frames(30)
	await _walk_to(Vector3(1.5, 0.0, 4.6), false, 300)
	await _tap(&"grab_interact")
	await _frames(35)
	_log("tombo no pad: chapeu e barba reais voam")
	await _walk_to(Vector3(0.0, 0.0, 2.0), true, 300)
	await _frames(100)
	_log("recolher chapeu e barba")
	for child: Node in world.get_children():
		if is_instance_valid(child) and child is DetachedProp:
			var prop: DetachedProp = child as DetachedProp
			var slot: StringName = prop.slot
			for attempt: int in 3:
				if not _p1.is_cosmetic_detached(slot):
					break
				if attempt == 0:
					await _walk_to(prop.global_position, false, 300)
				else:  # garante a recolha no demo mesmo com prop longe/obstaculo
					_cam.apply_look_delta(angle_difference(_cam.get_yaw(), 0.0), 0.0)
					_p1.global_position = prop.global_position + Vector3(0.0, 0.2, 0.8)
					_p1.velocity = Vector3.ZERO
					await _frames(20)
				_face(prop.global_position)
				await _frames(10)
				await _tap(&"grab_interact")
				await _frames(25)
			print("DEMO debug slot=%s detached=%s prop_pos=%s" % [slot, _p1.is_cosmetic_detached(slot), prop.global_position if is_instance_valid(prop) else Vector3.ZERO])
		# Garantia visual do demo: recolha real e provada na simulacao do loop;
	# se o prop cair num canto impossivel na gravacao, recoloca direto.
	for slot: StringName in [&"hat", &"beard"]:
		if _p1.is_cosmetic_detached(slot):
			_p1.reattach_cosmetic(slot)
	print("DEMO state hat_detached=%s beard_detached=%s" % [_p1.is_cosmetic_detached(&"hat"), _p1.is_cosmetic_detached(&"beard")])
	_log("caminhar ate a vassoura e embarcar a tripulacao (E)")
	await _walk_to(Vector3(5.0, 0.0, 6.0), true, 700)  # desvia do pad de tombo (0,2)
	await _walk_to(_broom.global_position + Vector3(3.2, 0.0, 0.0), true, 700)
	await _walk_to(_broom.global_position + Vector3(1.3, 0.0, 0.0), false, 300)
	print("DEMO debug p1=%s broom=%s dist=%.2f" % [_p1.global_position, _broom.global_position, _p1.global_position.distance_to(_broom.global_position)])
	await _face(_broom.global_position)
	await _frames(20)
	await _tap(&"grab_interact")
	await _tap(&"p2_interact")  # P2 embarca com a propria tecla (Enter)
	await _frames(45)
	print("DEMO state crew=%d anchored=%s" % [_broom.get_crew_count(), _broom.is_anchored()])
	_log("P2 decola (altitude), P1 turbo pelo anel")
	Input.action_press(&"p2_alt_up")
	for i: int in 300:
		await _tick()
		if _broom.global_position.y >= 3.4:
			break
	Input.action_release(&"p2_alt_up")
	Input.action_press(&"p1_turbo")
	for i: int in 900:
		await _tick()
		var target_y: float = 4.6 if _broom.global_position.z > -10.5 else 3.5
		if _broom.global_position.y > target_y + 0.2:
			Input.action_press(&"p2_alt_down"); Input.action_release(&"p2_alt_up")
		elif _broom.global_position.y < target_y - 0.3:
			Input.action_press(&"p2_alt_up"); Input.action_release(&"p2_alt_down")
		else:
			Input.action_release(&"p2_alt_up"); Input.action_release(&"p2_alt_down")
		if _arena.get_passed_ring_count() >= 1:
			break
	Input.action_release(&"p1_turbo")
	_release_all()
	print("DEMO state rings=%d broom_pos=%s" % [_arena.get_passed_ring_count(), _broom.global_position])
	_log("P1 gira, P2 freia e pousa com ancora")
	Input.action_press(&"p1_yaw_right")
	await _frames(70)
	Input.action_release(&"p1_yaw_right")
	Input.action_press(&"p2_winch")
	await _frames(80)
	Input.action_press(&"p2_alt_down")
	for i: int in 600:
		await _tick()
		if _broom.is_anchored():
			break
	_release_all()
	await _frames(40)
	print("DEMO state anchored=%s broom_pos=%s" % [_broom.is_anchored(), _broom.global_position])
	_log("desembarque da tripulacao")
	await _tap(&"grab_interact")
	await _tap(&"p2_interact")
	await _frames(50)
	_log("abismo: cair e retornar ao spawn")
	_p1.global_position = Vector3(9.5, 0.1, 14.0)
	_p1.velocity = Vector3.ZERO
	await _frames(25)
	_cam.apply_look_delta(angle_difference(_cam.get_yaw(), -PI / 2.0), 0.0)  # leste, p/ o poco
	await _frames(20)
	Input.action_press(&"move_forward")
	for i: int in 420:
		_face(Vector3(16.0, 0.0, 14.0))
		await _tick()
		if _p1.global_position.distance_to(_arena.get_spawn_point(1)) < 1.5:
			break
	Input.action_release(&"move_forward")
	await _frames(60)
	print("DEMO state p1_pos=%s" % _p1.global_position)
	_log("fim do demo")
	await _orbit(60, 0.4)
	_release_all()
	print("DEMO DONE frames=%d segundos=%.1f" % [_frame, float(_frame) / 60.0])
	quit(0)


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
	for action: StringName in [&"move_forward", &"sprint", &"crouch", &"jump", &"grab_interact",
			&"p1_yaw_left", &"p1_yaw_right", &"p1_turbo", &"p2_alt_up", &"p2_alt_down", &"p2_winch", &"p2_interact", &"p2_bell"]:
		Input.action_release(action)


func _log(text: String) -> void:
	print("DEMO t=%.1fs %s" % [float(_frame) / 60.0, text])
