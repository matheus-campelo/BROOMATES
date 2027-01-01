extends SceneTree # seconds: 27 # green: ^CARRY_ANCHOR: PASS
## Prova do carry/maos (Operacao Nota 10, Onda 1): item nas maos a <=0,15 m
## do alvo em leve/pesado orbitando a camera 360 e andando; sem teleporte
## atraves de parede (grab sem LOS, clamp + sweep girando encostado); peso
## sentido (velocidade/aceleracao/sprint medidos); soltar/arremessar com
## destino previsivel; E nunca agarra+embarca no mesmo frame (contexto:
## item mais perto agarra, segurando solta, sem alvo/vassoura perto embarca).

const GAME_WORLD_SCENE: PackedScene = preload("res://scenes/main/game_world.tscn")
const SPAWN: Vector3 = Vector3(-2.2, 0.05, 10.5)
const HAND_MAX_DIST: float = 0.15

var _failures: int = 0
var _world: Node3D = null; var _wizard: WizardPlayer = null
var _visual: Node3D = null; var _hands: PlayerHands = null
var _camera: ThirdPersonCamera = null; var _seat: SeatController = null
var _light: RigidBody3D = null; var _heavy: RigidBody3D = null; var _broom: Broom = null

func _initialize() -> void:
	call_deferred(&"_run")

func _check(cond: bool, name: String, detail: String = "") -> void:
	print("CARRY %s: %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond: _failures += 1

func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame

func _teleport_wizard(pos: Vector3, yaw: float) -> void:
	_wizard.global_position = pos; _wizard.velocity = Vector3.ZERO
	_visual.rotation.y = yaw
	_camera.apply_look_delta(-_camera.get_yaw(), 0.0)

func _place_box(box: RigidBody3D, pos: Vector3) -> void:
	if _hands.is_holding(): _hands.force_drop()
	box.global_position = pos
	box.linear_velocity = Vector3.ZERO; box.angular_velocity = Vector3.ZERO
	box.sleeping = false

func _tap_e() -> void:
	Input.action_press(&"grab_interact")
	await _frames(3)
	Input.action_release(&"grab_interact")
	await _frames(2)

func _run() -> void:
	_world = GAME_WORLD_SCENE.instantiate() as Node3D
	root.add_child(_world)
	await process_frame; await physics_frame
	_wizard = _world.get_node("WizardPlayer") as WizardPlayer
	_visual = _wizard.get_node("VisualRoot") as Node3D
	_hands = _wizard.get_node("HandsController") as PlayerHands
	_camera = _wizard.get_node("CameraRig") as ThirdPersonCamera
	_seat = _wizard.get_node("SeatController") as SeatController
	_light = _world.get_node("TestLightBox") as RigidBody3D
	_heavy = _world.get_node("TestHeavyCrate") as RigidBody3D
	_broom = _world.get_node("Broom") as Broom
	for i: int in 300:
		if _broom.is_anchored(): break
		await physics_frame
	_check(_broom.is_anchored(), "vassoura ancorada p/ teste de contexto E")
	await _test_orbit(_light, "leve")
	await _test_orbit(_heavy, "pesado")
	await _test_wall()
	await _test_beside_broom()
	await _test_weight_and_destination()
	await _test_interact_arbitration()
	print("CARRY_ANCHOR: %s (%d falhas)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

## Orbita a camera 360: item continua a frente do facing e nas maos.
func _test_orbit(box: RigidBody3D, label: String) -> void:
	_teleport_wizard(SPAWN, 0.0)
	_place_box(box, SPAWN + Vector3(0.0, 0.5, -1.2))
	_hands.grab_body(box)
	await _frames(40)
	var max_angle: float = 0.0; var max_hand: float = 0.0
	for step: int in 72:
		_camera.apply_look_delta(TAU / 72.0, 0.0)
		await _frames(2)
		var forward: Vector3 = -_visual.global_basis.z; forward.y = 0.0
		var to_box: Vector3 = box.global_position - _wizard.global_position; to_box.y = 0.0
		max_angle = maxf(max_angle, rad_to_deg(forward.normalized().angle_to(to_box.normalized())))
		max_hand = maxf(max_hand, box.global_position.distance_to(_hands.get_hold_target_position()))
	_check(max_angle <= 20.0, "orbita360 %s a frente do torso" % label, "max_angle=%.2fdeg" % max_angle)
	_check(max_hand <= HAND_MAX_DIST, "orbita360 %s item nas maos" % label, "max_dist=%.3fm" % max_hand)
	_hands.force_drop(); await _frames(5)

## Parede a 0,8 m a frente: sem grab atraves, hold clampado, giro sem cruzar.
func _test_wall() -> void:
	_teleport_wizard(SPAWN, 0.0)
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = 1; wall.collision_mask = 0
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new(); box_shape.size = Vector3(6.0, 3.0, 0.3)
	shape_node.shape = box_shape; wall.add_child(shape_node)
	_world.add_child(wall)
	wall.global_position = SPAWN + Vector3(0.0, 1.5, -0.95)  # face em z = SPAWN.z-0.8
	var face_z: float = SPAWN.z - 0.8
	_place_box(_light, SPAWN + Vector3(0.0, 0.45, -1.6))  # atras da parede, no GrabArea
	await _frames(10)
	_check(not _hands.try_grab_or_release() and not _hands.is_holding(),
		"grab atraves de parede bloqueado (LOS)")
	_place_box(_light, SPAWN + Vector3(1.6, 0.5, 0.0))
	_hands.grab_body(_light)
	await _frames(60)
	_check(_light.global_position.z >= face_z + 0.28, "hold clampado antes da parede",
		"item_z=%.2f face_z=%.2f" % [_light.global_position.z, face_z])
	_check(_light.global_position.distance_to(_hands.get_hold_target_position()) <= HAND_MAX_DIST,
		"item nas maos contra a parede (alvo clampado)",
		"dist=%.3fm" % _light.global_position.distance_to(_hands.get_hold_target_position()))
	var min_clearance: float = INF; var max_hand: float = 0.0
	for step: int in 72:  # gira o corpo 360 encostado na parede
		_visual.rotation.y += TAU / 72.0
		await _frames(2)
		min_clearance = minf(min_clearance, _light.global_position.z - face_z)
		max_hand = maxf(max_hand, _light.global_position.distance_to(_hands.get_hold_target_position()))
	_check(min_clearance >= 0.25, "giro 360 sem atravessar a parede",
		"min_clearance=%.3fm" % min_clearance)
	_check(max_hand <= HAND_MAX_DIST, "giro 360 item nas maos", "max_dist=%.3fm" % max_hand)
	_hands.force_drop(); wall.queue_free(); await _frames(5)
	_visual.rotation.y = 0.0

## Intent (bug seen in M4.1c): a heavy item taken before the broom stays out of the body, for a
## player who looks ahead and for one who looks down at it.
func _test_beside_broom() -> void:
	const BODY_RADIUS: float = 0.35
	const CRATE_HALF: float = 0.525
	var level_pitch: float = _camera.get_pitch()
	for spot: Vector2 in [Vector2(2.1, level_pitch), Vector2(1.5, -0.6)]:  # metres away, pitch
		var feet: Vector3 = Vector3(-spot.x, 0.05, 13.5)
		_teleport_wizard(feet, -PI / 2.0)
		_camera.apply_look_delta(0.0, spot.y - _camera.get_pitch())
		_place_box(_light, Vector3(6.0, 0.5, -6.0))
		_place_box(_heavy, feet + Vector3(0.1, CRATE_HALF + 0.05, 1.2))
		await _frames(10)
		await _tap_e()
		await _frames(50)
		var away: Vector3 = _heavy.global_position - _wizard.global_position; away.y = 0.0
		_check(_hands.get_held_body() == _heavy and away.length() >= BODY_RADIUS + CRATE_HALF,
			"heavy one stays out of the body %.1f m from the broom" % spot.x,
			"centre=%.2fm pitch=%.2f" % [away.length(), _camera.get_pitch()])
		_place_box(_heavy, Vector3(8.0, 0.6, -6.0)); await _frames(3)
	_camera.apply_look_delta(0.0, level_pitch - _camera.get_pitch())

## Mede [vel@0,25s, vel terminal, max dist mao-item] andando p/ frente (-Z).
func _measure_run(box: RigidBody3D, sprint: bool) -> Array[float]:
	_teleport_wizard(SPAWN, 0.0)
	if box != _light: _place_box(_light, Vector3(6.0, 0.5, -6.0))
	if box != _heavy: _place_box(_heavy, Vector3(8.0, 0.6, -6.0))
	if box != null:
		_place_box(box, SPAWN + Vector3(0.0, 0.5, -1.2))
		_hands.grab_body(box); await _frames(30)
	Input.action_press(&"move_forward")
	if sprint: Input.action_press(&"sprint")
	var v_early: float = 0.0; var max_hand: float = 0.0
	for i: int in 60:
		await physics_frame
		if i == 14: v_early = Vector2(_wizard.velocity.x, _wizard.velocity.z).length()
		if box != null and i >= 10:
			max_hand = maxf(max_hand, box.global_position.distance_to(_hands.get_hold_target_position()))
	var v_term: float = Vector2(_wizard.velocity.x, _wizard.velocity.z).length()
	Input.action_release(&"move_forward"); Input.action_release(&"sprint")
	if box != null: _hands.force_drop()
	await _frames(5)
	return [v_early, v_term, max_hand]

func _test_weight_and_destination() -> void:
	_place_box(_light, Vector3(6.0, 0.5, -6.0)); _place_box(_heavy, Vector3(8.0, 0.6, -6.0))
	await _frames(5)
	var free_walk: Array[float] = await _measure_run(null, false)
	var light_walk: Array[float] = await _measure_run(_light, false)
	var heavy_walk: Array[float] = await _measure_run(_heavy, false)
	var free_sprint: Array[float] = await _measure_run(null, true)
	var light_sprint: Array[float] = await _measure_run(_light, true)
	var heavy_sprint: Array[float] = await _measure_run(_heavy, true)
	print("CARRY velocidades walk livre=%.2f leve=%.2f pesado=%.2f | sprint livre=%.2f leve=%.2f pesado=%.2f"
		% [free_walk[1], light_walk[1], heavy_walk[1], free_sprint[1], light_sprint[1], heavy_sprint[1]])
	_check(heavy_walk[1] <= 0.82 * free_walk[1], "peso: pesado anda mais devagar",
		"%.2f vs %.2f m/s" % [heavy_walk[1], free_walk[1]])
	_check(heavy_walk[0] <= 0.85 * free_walk[0], "peso: pesado acelera mais devagar",
		"v@0,25s %.2f vs %.2f m/s" % [heavy_walk[0], free_walk[0]])
	_check(light_sprint[1] <= 0.95 * free_sprint[1], "peso: leve sprint reduzido",
		"%.2f vs %.2f m/s" % [light_sprint[1], free_sprint[1]])
	_check(heavy_sprint[1] <= 0.82 * free_sprint[1], "peso: pesado sem sprint",
		"%.2f vs %.2f m/s" % [heavy_sprint[1], free_sprint[1]])
	_check(light_walk[2] <= HAND_MAX_DIST and heavy_walk[2] <= HAND_MAX_DIST,
		"andando item nas maos leve/pesado",
		"max leve=%.3fm pesado=%.3fm" % [light_walk[2], heavy_walk[2]])
	# Soltar herda velocidade do mago: destino previsivel, sem cair morto.
	_teleport_wizard(SPAWN, 0.0)
	_place_box(_light, SPAWN + Vector3(0.0, 0.5, -1.2)); _hands.grab_body(_light)
	await _frames(30)
	_wizard.velocity = Vector3(2.0, 0.0, 0.0)
	_hands.try_grab_or_release()
	_check(_light.linear_velocity.distance_to(Vector3(1.7, 0.0, 0.0)) <= 0.06,
		"soltar herda 85%% da velocidade", "vel=%s" % str(_light.linear_velocity))
	# Arremesso: velocidade deterministica na mira, pesado mais fraco.
	_place_box(_light, SPAWN + Vector3(0.0, 0.5, -1.2)); _hands.grab_body(_light)
	await _frames(30)
	var throw_light: Vector3 = _hands.get_throw_velocity(1.0)
	var cam_fwd: Vector3 = -_camera.global_basis.z; cam_fwd.y = 0.0
	var throw_flat: Vector3 = Vector3(throw_light.x, 0.0, throw_light.z).normalized()
	_check(absf(throw_light.length() - _hands.max_throw_speed_light) <= 0.05
		and throw_light.y > 0.0 and throw_flat.dot(cam_fwd.normalized()) > 0.95,
		"arremesso leve na mira com arco", "vel=%s" % str(throw_light))
	_hands.force_drop(); await _frames(3)
	_place_box(_heavy, SPAWN + Vector3(0.0, 0.5, -1.2)); _hands.grab_body(_heavy)
	await _frames(30)
	var throw_heavy: Vector3 = _hands.get_throw_velocity(1.0)
	_check(absf(throw_heavy.length() - _hands.max_throw_speed_heavy) <= 0.05
		and throw_heavy.length() < throw_light.length(),
		"arremesso pesado mais fraco", "%.2f vs %.2f m/s" % [throw_heavy.length(), throw_light.length()])
	_hands.force_drop(); await _frames(5)

## E: um verbo por frame, contexto pelo mais perto / estado das maos.
func _test_interact_arbitration() -> void:
	_place_box(_heavy, Vector3(8.0, 0.6, -6.0))
	# Abordagem lateral (casco da vassoura tem 3,4m em Z): mago a oeste,
	# de frente p/ +X; item a 0,85m, vassoura a ~1,79m.
	_teleport_wizard(Vector3(-1.7, 0.05, 13.5), -PI / 2.0)
	_place_box(_light, Vector3(-0.85, 0.5, 13.5))
	await _frames(10)
	await _tap_e()
	_check(_hands.is_holding() and not _seat.is_seated(),
		"E item mais perto: agarra, nao embarca")
	await _tap_e()
	_check(not _hands.is_holding() and not _seat.is_seated(),
		"E segurando: solta, nao embarca")
	_place_box(_light, Vector3(6.0, 0.5, -6.0)); await _frames(5)
	await _tap_e()
	_check(_seat.is_seated() and not _hands.is_holding(),
		"E sem alvo de maos: embarca")
	await _tap_e()
	_check(not _seat.is_seated(), "E sentado ancorado: desembarca")
	_teleport_wizard(Vector3(-1.05, 0.05, 13.5), -PI / 2.0)  # vassoura a ~1,19m
	_place_box(_light, Vector3(-0.55, 0.5, 14.9))  # item a ~1,55m, no alcance
	await _frames(10)
	await _tap_e()
	_check(_seat.is_seated() and not _hands.is_holding(),
		"E vassoura mais perto: embarca, nao agarra")
	await _tap_e()
	_check(not _seat.is_seated(), "desembarque final limpo")
