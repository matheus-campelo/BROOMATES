extends SceneTree
## Diretor do video FINAL do M0 Nota 10 (Onda 4, movie maker 1080p30):
## spawn olhando a vassoura -> P1+P2 a pe -> carry -> cesto -> embarque
## (E do P1, Enter do P2) -> decolagem + campainha ([,] do P2) -> 3 aneis
## do objetivo (turbo/yaw P1, altitude P2) com falha comica (chapeu voa
## na curva turbo dura apos o anel 1) -> freio -> pouso duro: tombo
## coletivo, barbas voam, carga derrama -> idle vivo. Inputs reais.
## Uso: godot --path . -s res://tools/demo/m0_nota10_demo_director.gd
##   --write-movie <saida>.avi --fixed-fps 30 (sob Xvfb, sem --headless)
const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
const RINGS: Array[Vector3] = [Vector3(0.0, 3.5, -12.0),
		Vector3(-6.0, 5.5, -15.5), Vector3(6.0, 7.0, -16.0)]
var _p1: WizardPlayer
var _p2: WizardPlayer
var _broom: Broom
var _arena: GreyboxArena
var _objective: ObjectiveDirector
var _cam: ThirdPersonCamera
var _frame: int = 0

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(30)
	_p1 = world.get_node(^"WizardPlayer") as WizardPlayer
	_p2 = world.get_node(^"WizardPlayerP2") as WizardPlayer
	_broom = world.get_node(^"Broom") as Broom
	_arena = world.get_node(^"GreyboxArena") as GreyboxArena
	_objective = _arena.get_node(^"ObjectiveDirector") as ObjectiveDirector
	_cam = _p1.get_node(^"CameraRig") as ThirdPersonCamera
	_log("spawn: P1+P2 olhando a vassoura ancorada no pad")
	print("DEMO state facing_dot p1=%.2f p2=%.2f broom=%s" % [ _arena.get_spawn_facing_dot(0), _arena.get_spawn_facing_dot(1), _broom.global_position])
	await _frames(90)
	await _orbit(120, 0.30)
	await _orbit(60, -0.30)
	_log("P1+P2 a pe: corrida lado a lado ate as caixas")
	await _walk_both_to(Vector3(-2.0, 0.0, 4.1), true, 500)
	_log("P2 pula com a propria tecla (Enter), P1 agacha")
	await _tap(&"p2_interact")
	await _frames(45)
	Input.action_press(&"crouch")
	await _frames(50)
	Input.action_release(&"crouch")
	await _frames(30)
	_log("carry: P1 agarra a caixa leve (E)")
	await _grab_light(world.get_node(^"TestLightBox") as RigidBody3D)
	await _orbit(90, 1.1)
	await _orbit(60, -1.1)
	_log("volta correndo com a caixa e guarda no cesto (E perto da vassoura)")
	await _walk_both_to(Vector3(0.2, 0.0, 11.9), true, 600)
	await _face(_broom.global_position)
	await _frames(15)
	await _tap(&"grab_interact")
	await _frames(35)
	print("DEMO state cargo_count=%d cargo_score=%d holding=%s" % [ _broom.get_cargo_count(), _broom.get_cargo_score(), (_p1.get_node(^"HandsController") as PlayerHands).is_holding()])
	await _orbit(70, 0.7)
	await _orbit(50, -0.7)
	_log("embarque com teclas proprias: P1 [E], P2 [Enter]")
	await _tap(&"grab_interact")
	await _frames(25)
	await _tap(&"p2_interact")
	await _frames(55)
	print("DEMO state crew=%d p1_seated=%s p2_seated=%s anchored=%s" % [ _broom.get_crew_count(), _p1.is_seated(), _p2.is_seated(), _broom.is_anchored()])
	_log("decolagem: P2 sobe (seta cima) e toca a campainha ([,] x3)")
	Input.action_press(&"p2_alt_up")
	for i: int in 3:
		await _tap(&"p2_bell")
		await _frames(22)
	for i: int in 300:
		await _tick()
		if _broom.global_position.y >= 3.3:
			break
	Input.action_release(&"p2_alt_up")
	var arbiter: InteractionArbiter = _p2.get_node(
			^"InteractionArbiter") as InteractionArbiter
	print("DEMO state bell_count=%d broom_y=%.2f anchored=%s" % [ arbiter.get_bell_count(), _broom.global_position.y, _broom.is_anchored()])
	_log("voo do objetivo: portao, sobe sobre o pilar do slalom, anel 1")
	await _fly_to(Vector3(0.0, 3.6, -6.8), 900, true, 1.4)
	await _fly_to(Vector3(0.0, 4.7, -10.6), 900, true, 1.3)
	await _fly_ring(0)
	_log("falha comica: curva turbo dura sustentada, chapeu voa pelo vento")
	Input.action_press(&"p1_turbo")
	Input.action_press(&"p1_yaw_left")
	await _frames(60)
	Input.action_release(&"p1_yaw_left")
	Input.action_release(&"p1_turbo")
	print("DEMO state hat_detached p1=%s p2=%s speed=%.1f" % [ _p1.is_cosmetic_detached(&"hat"), _p2.is_cosmetic_detached(&"hat"), _broom.linear_velocity.length()])
	_log("anel 2 (subindo) e anel 3 (virada grande p/ leste)")
	await _fly_ring(1)
	await _fly_ring(2)
	print("DEMO state rings=%d score=%d cargo=%d" % [ _arena.get_passed_ring_count(), _objective.get_score(), _broom.get_cargo_count()])
	_log("aproximacao do pouso + freio do P2 (Enter segurado)")
	await _fly_to(Vector3(11.0, 5.0, -5.0), 900, true, 1.6)
	Input.action_press(&"p2_winch")
	await _frames(75)
	Input.action_release(&"p2_winch")
	_log("pouso duro de proposito: descida total do P2, tombo coletivo")
	Input.action_press(&"p2_alt_down")
	for i: int in 500:
		await _tick()
		if _broom.is_anchored() and _broom.get_crew_count() == 0:
			break
	_release_all()
	await _frames(45)
	print("DEMO state anchored=%s crew=%d cargo=%d score=%d beard p1=%s p2=%s" % [ _broom.is_anchored(), _broom.get_crew_count(), _broom.get_cargo_count(), _objective.get_score(), _p1.is_cosmetic_detached(&"beard"), _p2.is_cosmetic_detached(&"beard")])
	await _frames(150)  # tombo coletivo (1,8 s) + levantar
	_log("idle vivo final: respiracao/sway dos dois, placar no HUD")
	_cam.set_inspect_zoom(true)
	await _orbit(330, 0.85)
	_cam.set_inspect_zoom(false)
	await _frames(40)
	_release_all()
	print("DEMO DONE frames=%d segundos=%.1f rings=%d score=%d" % [ _frame, float(_frame) / 60.0, _arena.get_passed_ring_count(), _objective.get_score()])
	quit(0)


## Voa ate o anel i (piloto fechado) e so retorna com ele registrado
## (ou timeout generoso, declarado no log p/ nao mascarar falha).
func _fly_ring(index: int) -> void:
	var before: int = _arena.get_passed_ring_count()
	await _fly_to(RINGS[index], 1500, true, 0.0, before)
	print("DEMO state ring %d passed=%s count=%d broom=%s score=%d" % [ index + 1, _arena.get_passed_ring_count() > before, _arena.get_passed_ring_count(), _broom.global_position, _objective.get_score()])


## Piloto: yaw do P1 rumo ao alvo, altitude do P2 p/ o y do alvo,
## turbo do P1 so alinhado. Para por anel registrado (rings_before>=0),
## por proximidade (stop_dist>0) ou timeout.
func _fly_to(target: Vector3, max_frames: int, use_turbo: bool,
		stop_dist: float, rings_before: int = -1) -> void:
	for i: int in max_frames:
		if rings_before >= 0 and _arena.get_passed_ring_count() > rings_before:
			break
		var flat: Vector3 = target - _broom.global_position
		flat.y = 0.0
		if stop_dist > 0.0 and flat.length() < stop_dist \
				and absf(_broom.global_position.y - target.y) < 1.2:
			break
		var desired: float = atan2(-flat.x, -flat.z)
		var fwd: Vector3 = -_broom.global_transform.basis.z
		var heading: float = atan2(-fwd.x, -fwd.z)
		var err: float = angle_difference(heading, desired)
		# err>0 = alvo a esquerda (heading cresce p/ esquerda); D gira p/ direita.
		if err > 0.07:
			Input.action_press(&"p1_yaw_left"); Input.action_release(&"p1_yaw_right")
		elif err < -0.07:
			Input.action_press(&"p1_yaw_right"); Input.action_release(&"p1_yaw_left")
		else:
			Input.action_release(&"p1_yaw_left"); Input.action_release(&"p1_yaw_right")
		if use_turbo and absf(err) < 0.42:
			Input.action_press(&"p1_turbo")
		else:
			Input.action_release(&"p1_turbo")
		if _broom.global_position.y < target.y - 0.25:
			Input.action_press(&"p2_alt_up"); Input.action_release(&"p2_alt_down")
		elif _broom.global_position.y > target.y + 0.25:
			Input.action_press(&"p2_alt_down"); Input.action_release(&"p2_alt_up")
		else:
			Input.action_release(&"p2_alt_up"); Input.action_release(&"p2_alt_down")
		await _tick()
	_release_all()

func _grab_light(crate: RigidBody3D) -> void:
	var hands: PlayerHands = _p1.get_node(^"HandsController") as PlayerHands
	for attempt: int in 6:
		await _face(crate.global_position)
		await _frames(12)
		await _tap(&"grab_interact")
		await _frames(25)
		if hands.is_holding():
			print("DEMO state grab OK peso=%d" % int(hands.get_hold_weight()))
			return
		await _walk_both_to(crate.global_position + Vector3(0.0, 0.0, 1.2),
				false, 150)
	print("DEMO state grab FALHOU crate=", crate.global_position)


## P1+P2 andam juntos (mesma base de camera): WASD do P1 + setas do P2.
func _walk_both_to(target: Vector3, sprint: bool, max_frames: int) -> void:
	Input.action_press(&"move_forward")
	Input.action_press(&"p2_move_forward")
	if sprint:
		Input.action_press(&"sprint")
		Input.action_press(&"p2_sprint")
	for i: int in max_frames:
		var flat: Vector3 = target - _p1.global_position
		flat.y = 0.0
		if flat.length() < 0.65:
			break
		await _face(target)
		await _tick()
	Input.action_release(&"move_forward")
	Input.action_release(&"p2_move_forward")
	Input.action_release(&"sprint")
	Input.action_release(&"p2_sprint")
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
	for action: StringName in [&"move_forward", &"sprint", &"crouch", &"jump",
			&"grab_interact", &"p1_yaw_left", &"p1_yaw_right", &"p1_turbo",
			&"p2_move_forward", &"p2_sprint", &"p2_alt_up", &"p2_alt_down",
			&"p2_winch", &"p2_interact", &"p2_bell", &"p2_grab"]:
		Input.action_release(action)

func _log(text: String) -> void:
	print("DEMO t=%.1fs %s" % [float(_frame) / 60.0, text])
