extends SceneTree # seconds: 26 # green: ^LOOP SUMMARY: [1-9][0-9]* passed, 0 failed
## Loop completo do M0 (gate do CI, sem retry de step): spawn ->
## locomocao -> caixa -> tombo/recolha -> voo/anel -> pouso -> abismo.
## Deterministico: seed fixa + staging limpo + esperas por condicao.
const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
var _passed: int = 0
var _failed: int = 0
var _p1: WizardPlayer
var _p2: WizardPlayer
var _broom: Broom
var _arena: GreyboxArena
func _initialize() -> void:
	call_deferred(&"_run")
func _run() -> void:
	seed(20261223)  # lancamento dos cosmeticos deterministico
	var world: Node3D = WORLD.instantiate() as Node3D
	root.add_child(world)
	await _frames(90)
	_p1 = world.get_node_or_null(^"WizardPlayer") as WizardPlayer
	_p2 = world.get_node_or_null(^"WizardPlayerP2") as WizardPlayer
	_broom = world.get_node_or_null(^"Broom") as Broom
	_arena = world.get_node_or_null(^"GreyboxArena") as GreyboxArena
	_assert(_p1 != null and _p2 != null and _broom != null and _arena != null, "P1+P2+broom+arena instanciados")
	if _p1 == null or _p2 == null or _broom == null or _arena == null:
		_release_all()
		print("LOOP SUMMARY: %d passed, %d failed" % [_passed, _failed])
		quit(1)
		return
	_assert(_p2.accepts_local_input and _p2.local_player_index == 1 and _p2.is_physics_processing() and _p2.color_variant == 1, "P2 mesmo WizardPlayer perfil 1 (fisica propria), cor 1")
	_assert(_broom.is_anchored(), "vassoura nasce ancorada no pad (pos=%s)" % _broom.global_position)
	_assert(_anim(_p1) == &"idle", "P1 idle com modelo novo (anim=%s)" % _anim(_p1))
	await _locomotion()
	await _grab_box(world)
	await _tumble_and_recover(world)
	await _flight()
	await _abyss()
	_release_all()
	print("LOOP SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
func _locomotion() -> void:
	_teleport(_p1, Vector3(-8.0, 0.05, 7.0))
	await _frames(10)
	var start: Vector3 = _p1.global_position
	Input.action_press(&"move_right")
	await _frames(40)
	_assert(_anim(_p1) == &"walk", "andar -> anim walk (anim=%s vel=%.2f)" % [_anim(_p1), _flat_speed(_p1)])
	Input.action_press(&"sprint")
	await _frames(50)
	_assert(_anim(_p1) == &"run" and _flat_speed(_p1) > 6.4, "correr -> anim run (anim=%s vel=%.2f)" % [_anim(_p1), _flat_speed(_p1)])
	_release_all()
	_assert(start.distance_to(_p1.global_position) > 4.0, "deslocamento a pe > 4m (%.2fm)" % start.distance_to(_p1.global_position))
	await _frames(30)
	Input.action_press(&"crouch")
	await _frames(30)
	var capsule: CapsuleShape3D = (_p1.get_node("CollisionShape3D") as CollisionShape3D).shape as CapsuleShape3D
	_assert(capsule.height < 1.3 and _anim(_p1) == &"crouch_idle", "agachar -> capsula %.2fm anim=%s" % [capsule.height, _anim(_p1)])
	Input.action_release(&"crouch")
	await _frames(30)
	await _tap(&"jump")
	var peak: float = _p1.global_position.y
	for i: int in 40:
		await physics_frame
		peak = maxf(peak, _p1.global_position.y)
	_assert(peak > 0.7, "pulo sobe > 0.7m (pico=%.2fm)" % peak)
	await _frames(40)
func _grab_box(world: Node3D) -> void:
	var box: RigidBody3D = world.get_node("TestLightBox") as RigidBody3D
	_teleport(_p1, box.global_position + Vector3(0.0, -0.4, 1.3))
	await _frames(15)
	await _tap(&"grab_interact")
	var hands: PlayerHands = _p1.get_node("HandsController") as PlayerHands
	_assert(hands.is_holding(), "agarrar caixa leve com E")
	await _frames(40)
	_assert(_anim(_p1) == &"carry_light_idle", "segurando -> anim carry_light_idle (anim=%s)" % _anim(_p1))
	await _tap(&"grab_interact")
	_assert(not hands.is_holding(), "soltar caixa com E")
	await _frames(20)
func _tumble_and_recover(world: Node3D) -> void:
	var pad: TumbleTestPad = TumbleTestPad.new()
	var pad_shape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 1.2
	pad_shape.shape = sphere
	pad.add_child(pad_shape)
	pad.position = Vector3(0.0, 0.5, 2.0)
	world.add_child(pad)
	await _frames(5)
	_teleport(_p1, Vector3(0.0, 0.1, 2.0))
	await _frames(20)
	_assert(_p1.is_tumbled(), "pad de tombo derruba o mago")
	_assert(_p1.is_cosmetic_detached(&"hat") and _p1.is_cosmetic_detached(&"beard"), "chapeu e barba reais soltos")
	var props: Array[DetachedProp] = []
	for child: Node in world.get_children():
		if child is DetachedProp:
			props.append(child as DetachedProp)
	_assert(props.size() == 2, "2 DetachedProps no mundo (n=%d)" % props.size())
	for i: int in 240:
		await physics_frame
		if not _p1.is_tumbled(): break
	_assert(not _p1.is_tumbled(), "mago levanta do tombo sozinho")
	pad.queue_free()  # recolha perto do pad re-disparava o tombo (flake)
	await _frames(2)
	for prop: DetachedProp in props:
		if not is_instance_valid(prop): continue
		prop.freeze = true
		prop.linear_velocity = Vector3.ZERO
		prop.angular_velocity = Vector3.ZERO
		for attempt: int in 6:
			if not is_instance_valid(prop) or not _p1.is_cosmetic_detached(prop.slot): break
			prop.global_position = Vector3(-8.0, 0.35, 7.0)
			_teleport(_p1, Vector3(-8.0, 0.05, 7.7))
			(_p1.get_node("VisualRoot") as Node3D).rotation.y = 0.0
			await _wait_collect_ready(prop)
			await _tap(&"grab_interact")
			await _frames(6)
			if is_instance_valid(prop) and _p1.is_cosmetic_detached(prop.slot):
				print("collect retry %d slot=%s pos=%s tumbled=%s" % [attempt, prop.slot, _p1.global_position, _p1.is_tumbled()])
	_assert(not _p1.is_cosmetic_detached(&"hat") and not _p1.is_cosmetic_detached(&"beard"), "chapeu/barba recolhidos com E (hat=%s beard=%s pos=%s)" % [ _p1.is_cosmetic_detached(&"hat"), _p1.is_cosmetic_detached(&"beard"), _p1.global_position])
func _flight() -> void:
	var seat1: SeatController = _p1.get_node("SeatController") as SeatController
	var seat2: SeatController = _p2.get_node("SeatController") as SeatController
	var hands: PlayerHands = _p1.get_node("HandsController") as PlayerHands
	if hands.is_holding():
		_teleport(_p1, Vector3(-8.0, 0.05, 7.7))
		await _frames(10)
		await _tap(&"grab_interact")
		await _frames(10)
	await _board(_p1, seat1, &"grab_interact", 1.6)
	await _board(_p2, seat2, &"p2_interact", -1.6)
	_assert(seat1.is_seated() and seat1.get_seat_index() == 0, "P1 embarca no assento 1")
	_assert(seat2.is_seated() and seat2.get_seat_index() == 1, "P2 embarca com Enter no assento 2 amarrado")
	_assert(_broom.get_crew_count() == 2, "tripulacao = 2 (massa=%.0fkg)" % _broom.get_total_mass_kg())
	Input.action_press(&"p2_alt_up")
	for i: int in 300:
		await physics_frame
		if _broom.global_position.y >= 3.4: break
	Input.action_release(&"p2_alt_up")
	_assert(not _broom.is_anchored() and _broom.global_position.y >= 3.4, "P2 altitude decola ate o anel (y=%.2f)" % _broom.global_position.y)
	var heading0: float = _heading()
	Input.action_press(&"p1_turbo")
	var max_speed: float = 0.0
	for i: int in 900:
		await physics_frame
		max_speed = maxf(max_speed, Vector2(_broom.linear_velocity.x, _broom.linear_velocity.z).length())
		var target_y: float = 3.6 if _broom.global_position.z > -10.5 else 3.5
		if _broom.global_position.y > target_y + 0.2:
			Input.action_press(&"p2_alt_down")
			Input.action_release(&"p2_alt_up")
		elif _broom.global_position.y < target_y - 0.3:
			Input.action_press(&"p2_alt_up")
			Input.action_release(&"p2_alt_down")
		else:
			Input.action_release(&"p2_alt_up")
			Input.action_release(&"p2_alt_down")
		if i % 180 == 0:  # diagnostico esparso se travar num obstaculo
			print("flight t=%d pos=%s" % [i, _broom.global_position])
		if _arena.get_passed_ring_count() >= 1 or _broom.global_position.z < -14.0: break
	Input.action_release(&"p1_turbo")
	_release_all()
	_assert(max_speed > 7.0, "P1 turbo acelera (vmax=%.2fm/s)" % max_speed)
	_assert(_arena.get_passed_ring_count() >= 1, "passou pelo anel de teste (aneis=%d pos=%s)" % [_arena.get_passed_ring_count(), _broom.global_position])
	Input.action_press(&"p1_yaw_right")
	await _frames(60)
	Input.action_release(&"p1_yaw_right")
	_assert(absf(angle_difference(heading0, _heading())) > 0.35, "P1 gira a vassoura (delta=%.0f graus)" % rad_to_deg(absf(angle_difference(heading0, _heading()))))
	Input.action_press(&"p2_winch")
	await _frames(90)
	var braked: float = Vector2(_broom.linear_velocity.x, _broom.linear_velocity.z).length()
	Input.action_release(&"p2_winch")
	_assert(braked < 1.5, "P2 freio/ancora manual para a vassoura (v=%.2fm/s)" % braked)
	Input.action_press(&"p2_alt_down")
	Input.action_press(&"p2_winch")  # freio segurado: pousa sem deriva de cruzeiro
	for i: int in 600:
		await physics_frame
		if _broom.is_anchored(): break
	Input.action_release(&"p2_alt_down")
	Input.action_release(&"p2_winch")
	_assert(_broom.is_anchored(), "pouso com ancora automatica (pos=%s)" % _broom.global_position)
	for attempt: int in 6:
		if not seat1.is_seated() and not seat2.is_seated(): break
		if seat1.is_seated():
			await _tap(&"grab_interact")
		if seat2.is_seated():
			await _tap(&"p2_interact")
		await _frames(10)
	_assert(not seat1.is_seated() and not seat2.is_seated(), "desembarque da tripulacao apos pousar")
	_assert(_broom.get_crew_count() == 0, "vassoura vazia apos desembarque")
	await _frames(20)
func _wait_collect_ready(prop: DetachedProp) -> void:
	var area: Area3D = _p1.get_node("HandsController/GrabArea") as Area3D
	for i: int in 600:
		await physics_frame
		if not _p1.is_tumbled() and is_instance_valid(prop) and area.get_overlapping_bodies().has(prop): return
func _board(wizard: WizardPlayer, seat: SeatController, action: StringName, side: float) -> void:
	for attempt: int in 6:
		if seat.is_seated(): return
		_teleport(wizard, _broom.global_position + Vector3(side, -0.6, 0.0))
		for i: int in 600:
			await physics_frame
			if not wizard.is_tumbled() and seat.get_board_block_reason() == &"": break
		await _tap(action)
		for i: int in 60:
			await physics_frame
			if seat.is_seated(): break
		if not seat.is_seated():
			print("board retry %d pos=%s tumbled=%s block=%s" % [attempt, wizard.global_position, wizard.is_tumbled(), seat.get_board_block_reason()])
func _abyss() -> void:
	_teleport(_p1, Vector3(15.0, 0.5, 14.0))
	_p1.velocity = Vector3(0.0, -2.0, 0.0)
	for i: int in 180:
		await physics_frame
		if _p1.global_position.y > -1.0 and _p1.global_position.distance_to(_arena.get_spawn_point(1)) < 2.0: break
	_assert(_p1.global_position.y > -1.0, "abismo devolve o mago ao spawn (pos=%s)" % _p1.global_position)
	_broom.break_anchor()
	_broom.freeze = false
	_broom.global_position = Vector3(15.0, -2.0, 14.0)
	_broom.linear_velocity = Vector3(0.0, -4.0, 0.0)
	for i: int in 240:
		await physics_frame
		if _broom.global_position.distance_to(_arena.get_broom_spawn_point()) < 1.5: break
	_assert(_broom.global_position.distance_to(_arena.get_broom_spawn_point()) < 1.5, "abismo devolve a vassoura ao pad (pos=%s)" % _broom.global_position)
func _anim(wizard: WizardPlayer) -> StringName:
	var visual: WizardVisual = wizard.get_node("VisualRoot") as WizardVisual
	return visual.get_animator().current_animation_name()
func _flat_speed(wizard: WizardPlayer) -> float:
	return Vector2(wizard.velocity.x, wizard.velocity.z).length()
func _heading() -> float:
	var fwd: Vector3 = -_broom.global_transform.basis.z
	return atan2(-fwd.x, -fwd.z)
func _teleport(wizard: WizardPlayer, pos: Vector3) -> void:
	wizard.global_position = pos
	wizard.velocity = Vector3.ZERO
func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)
func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame
func _release_all() -> void:
	for action: StringName in [&"move_right", &"sprint", &"crouch", &"jump", &"grab_interact", &"p1_yaw_left", &"p1_yaw_right", &"p1_turbo", &"p2_alt_up", &"p2_alt_down", &"p2_winch", &"p2_interact", &"p2_bell"]:
		Input.action_release(action)
func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % label)
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
