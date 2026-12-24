extends SceneTree
## Onda 3: falha comica do voo + objetivo com stakes.
## Uso: godot --headless --path . -s res://tests/comic_failure_objective_check.gd
## Grupos em game_world fresco: limiares puros, objetivo completo,
## pouso duro coletivo, colisao/vento sentado, pad TOMBO, timeout.

const GAME_WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")

var _passed: int = 0
var _failed: int = 0

func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	_test_thresholds_and_yaw()
	await _group(_test_objective_complete)
	await _group(_test_hard_landing_collective)
	await _group(_test_seated_detach_collision_and_wind)
	await _group(_test_tumble_pad_true)
	await _group(_test_timeout_no_bonus)
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _group(test: Callable) -> void:
	var world: Node3D = GAME_WORLD.instantiate() as Node3D
	root.add_child(world)
	await process_frame
	await physics_frame
	await test.call(world)
	world.queue_free()
	await process_frame
	await physics_frame

func _test_thresholds_and_yaw() -> void:
	var data: BroomData = load(
		"res://data/brooms/apprentice_broom.tres") as BroomData
	var impact: BroomImpact = BroomImpact.new()
	_check(impact.classify_collision(Vector3(5.4, 0, 0), 5.0, data) \
		== BroomImpact.Kind.NONE, "colisao 5,4 m/s: nada voa")
	_check(impact.classify_collision(Vector3(5.5, 0, 0), 5.0, data) \
		== BroomImpact.Kind.HAT, "colisao 5,5 m/s: chapeu voa")
	_check(impact.classify_collision(Vector3(7.0, 0, 0), 5.0, data) \
		== BroomImpact.Kind.BEARD, "colisao 7,0 m/s: barba tambem voa")
	_check(impact.classify_collision(Vector3(0, -2.4, 0), 0.5, data) \
		!= BroomImpact.Kind.HARD_LANDING, "descida 2,4 m/s: pouso seguro")
	_check(impact.classify_collision(Vector3(0, -3.2, 0), 0.5, data) \
		== BroomImpact.Kind.HARD_LANDING, "descida total 3,2: pouso duro")
	_check(impact.classify_collision(Vector3(0, -3.2, 0), 5.0, data) \
		!= BroomImpact.Kind.HARD_LANDING, "descida longe do chao nao e pouso")
	var fired: bool = false
	for i: int in 40:
		fired = impact.update_wind(1.0 / 60.0, true, 9.0, 1.0, data) or fired
	_check(fired, "vento: turbo+guinada cheia sustentados arrancam chapeu")
	var gentle: BroomImpact = BroomImpact.new()
	var fired_gentle: bool = false
	for i: int in 120:
		fired_gentle = gentle.update_wind(
			1.0 / 60.0, true, 9.0, 0.4, data) or fired_gentle
	_check(not fired_gentle, "vento: curva suave no turbo nao arranca")
	var yaw_turbo_rad: float = deg_to_rad(data.yaw_rate_deg) \
		* data.turbo_yaw_factor
	var radius: float = data.max_speed / yaw_turbo_rad
	_check(radius < 10.0,
		"yaw turbo: raio de curva %.1f m cabe na arena 40 m" % radius)

func _test_objective_complete(world: Node3D) -> void:
	var ctx: Dictionary = await _board_crew(world)
	var broom: Broom = ctx["broom"]
	var director: ObjectiveDirector = ctx["director"]
	var arena: GreyboxArena = ctx["arena"]
	var crate: RigidBody3D = world.get_node(^"TestHeavyCrate") as RigidBody3D
	var cargo: BroomCargo = broom.get_node(^"BroomCargo") as BroomCargo
	var pillar: Node3D = world.get_node(
			^"GreyboxArena/Obstacles/SlalomPillarCenter") as Node3D
	_check(is_equal_approx(pillar.global_position.x, 1.4),
			"fun: pilar central fora da linha spawn-anel1 (x=%.1f)"
			% pillar.global_position.x)
	_check(director.data.time_limit_s == 40.0
			and GuildTrialData.new().time_limit_s == 40.0,
			"fun: relogio do objetivo em 40s (.tres e default)")
	for sig: Signal in [director.objective_started,
			director.objective_finished, director.objective_time_up,
			director.score_changed]:
		_check(sig.get_connections().size() >= 1,
				"fun: sinal do objetivo com ouvinte (%s)" % sig.get_name())
	var heard: Array[StringName] = []
	var audio: Node = world.get_node(^"AudioDirector")
	audio.connect(&"sfx_played",
			func(sfx_id: StringName) -> void: heard.append(sfx_id))
	_check(cargo.deposit(crate, (ctx["p1"] as Node3D).global_position),
		"objetivo: caixa pesada guardada no cesto")
	_check(broom.get_cargo_score() == 150, "objetivo: carga pesada vale 150")
	await _takeoff(broom)
	_check(director.get_state() == ObjectiveDirector.State.RUNNING,
		"objetivo: decolagem larga o relogio")
	_check(heard.has(&"ui_confirm"),
		"fun: largada do objetivo toca SFX existente (ui_confirm)")
	arena.ring_passed.emit(1, broom)  # fora de ordem primeiro
	_check(director.get_score() == 150 + 40,
		"objetivo: anel fora de ordem +40 (score %d)" % director.get_score())
	arena.ring_passed.emit(0, broom)
	arena.ring_passed.emit(2, broom)
	_check(director.get_rings_passed() == 3, "objetivo: 3 aneis registrados")
	_check(director.get_score() == 150 + 40 + 100 + 100,
		"objetivo: aneis+carga somam (score %d)" % director.get_score())
	await _land_and_anchor(broom)
	_check(director.get_state() == ObjectiveDirector.State.FINISHED,
		"objetivo: ancorar com 3 aneis fecha a entrega")
	_check(director.get_final_score() > director.get_score() - 1 \
		and director.get_final_score() >= 390,
		"objetivo: contador final com bonus de tempo (%d)"
		% director.get_final_score())
	var counter: Label3D = world.get_node(
		^"GreyboxArena/RingCounter") as Label3D
	_check(counter.text.begins_with("ENTREGA COMPLETA!"),
		"objetivo: contador diegetico final legivel")
	var hud: Node = (ctx["p1"] as Node).get_node(^"PlayerHud")
	_check(String(hud.call(&"get_objective_text")).contains("COMPLETA"),
		"objetivo: HUD mostra o fechamento")

func _test_hard_landing_collective(world: Node3D) -> void:
	var ctx: Dictionary = await _board_crew(world)
	var broom: Broom = ctx["broom"]
	var p1: WizardPlayer = ctx["p1"]
	var p2: WizardPlayer = ctx["p2"]
	var crate: RigidBody3D = world.get_node(^"TestLightBox") as RigidBody3D
	var cargo: BroomCargo = broom.get_node(^"BroomCargo") as BroomCargo
	cargo.deposit(crate, p1.global_position)
	await _takeoff(broom)
	broom.set_input_override(0.0, false, 1.0)
	await _wait_until(func() -> bool: return broom.global_position.y > 4.5, 300)
	broom.set_input_override(0.0, false, -1.0)  # descida no talo
	await _wait_until(func() -> bool:
		return p1.is_tumbled() and p2.is_tumbled(), 300)
	_check(p1.is_tumbled() and p2.is_tumbled(),
		"pouso duro: tombo coletivo dos dois magos")
	_check(not p1.is_seated() and not p2.is_seated(),
		"pouso duro: tripulacao ejetada dos assentos")
	_check(broom.is_anchored(), "pouso duro: vassoura ancora na pancada")
	_check(p1.is_cosmetic_detached(&"hat") and p2.is_cosmetic_detached(&"hat"),
		"pouso duro: chapeus voam garantidos")
	_check(broom.get_cargo_count() == 0 and not crate.freeze,
		"pouso duro: carga derramada do cesto")
	_check((ctx["director"] as ObjectiveDirector).get_score() == 0,
		"pouso duro: objetivo desconta e carga sai da conta")
	broom.clear_input_override()
	await _wait_until(func() -> bool:
		return not p1.is_tumbled() and not p2.is_tumbled(), 600)
	_check(not p1.is_tumbled() and not p2.is_tumbled(),
		"pouso duro: os dois levantam (sem softlock)")

func _test_seated_detach_collision_and_wind(world: Node3D) -> void:
	var ctx: Dictionary = await _board_crew(world)
	var broom: Broom = ctx["broom"]
	var p1: WizardPlayer = ctx["p1"]
	await _takeoff(broom)
	broom.set_input_override(0.0, false, 0.4)
	await _wait_until(func() -> bool: return broom.global_position.y > 2.5, 300)
	broom.set_input_override(1.0, true, 0.3)  # voo duro: turbo+guinada cheia
	await _wait_until(func() -> bool:
		return p1.is_cosmetic_detached(&"hat"), 420)
	_check(p1.is_cosmetic_detached(&"hat") and p1.is_seated(),
		"voo duro sentado: vento arranca o chapeu sem tombar")
	p1.reattach_cosmetic(&"hat")
	broom.set_input_override(0.0, false, 0.6)
	await _frames(110)  # cooldown de wobble de eventual batida na parede
	_check(broom.apply_impact_wobble(6.0), "colisao sentado: bonk registrado")
	_check(p1.is_cosmetic_detached(&"hat") and p1.is_seated(),
		"colisao 6 m/s sentado: chapeu voa, mago segue sentado")
	_check(not p1.is_cosmetic_detached(&"beard"),
		"colisao 6 m/s: barba fica (limiar maior)")
	await _frames(100)  # cooldown do wobble
	broom.apply_impact_wobble(7.5)
	_check(p1.is_cosmetic_detached(&"beard"),
		"colisao 7,5 m/s sentado: barba voa tambem")
	broom.clear_input_override()

func _test_tumble_pad_true(world: Node3D) -> void:
	var p1: WizardPlayer = world.get_node(^"WizardPlayer") as WizardPlayer
	var pad: Area3D = world.get_node(^"GreyboxArena/TumblePad") as Area3D
	var sign_label: Label3D = world.get_node(
		^"GreyboxArena/SignTumble/Label3D") as Label3D
	_check(pad != null and sign_label.text.contains("pad vermelho"),
		"placa TOMBO anuncia o pad verdadeiro ao lado")
	for attempt: int in 3:
		if p1.is_tumbled():
			break
		p1.global_position = pad.global_position + Vector3(0.0, 0.4, 0.0)
		p1.velocity = Vector3.ZERO
		await _wait_until(func() -> bool: return p1.is_tumbled(), 120)
	_check(p1.is_tumbled(), "pad TOMBO: pisar tomba de verdade")
	_check(p1.is_cosmetic_detached(&"hat") \
		and p1.is_cosmetic_detached(&"beard"),
		"pad TOMBO: chapeu e barba voam garantidos")

func _test_timeout_no_bonus(world: Node3D) -> void:
	var ctx: Dictionary = await _board_crew(world)
	var broom: Broom = ctx["broom"]
	var director: ObjectiveDirector = ctx["director"]
	var arena: GreyboxArena = ctx["arena"]
	var fast: GuildTrialData = director.data.duplicate() as GuildTrialData
	fast.time_limit_s = 0.4
	director.data = fast
	await _takeoff(broom)
	await _wait_until(func() -> bool:
		return director.get_state() == ObjectiveDirector.State.TIME_UP, 180)
	_check(director.get_state() == ObjectiveDirector.State.TIME_UP,
		"timeout: relogio zera sem game over")
	for index: int in 3:
		arena.ring_passed.emit(index, broom)
	await _land_and_anchor(broom)
	_check(director.get_state() == ObjectiveDirector.State.FINISHED \
		and director.get_final_score() == 300,
		"timeout: fecha sem bonus de tempo (%d)" % director.get_final_score())

func _board_crew(world: Node3D) -> Dictionary:
	var broom: Broom = world.get_node(^"Broom") as Broom
	var p1: WizardPlayer = world.get_node(^"WizardPlayer") as WizardPlayer
	var p2: WizardPlayer = world.get_node(^"WizardPlayerP2") as WizardPlayer
	await _wait_until(func() -> bool: return broom.is_anchored(), 300)
	p1.global_position = broom.global_position + Vector3(-1.4, 0.2, 0.0)
	p2.global_position = broom.global_position + Vector3(1.4, 0.2, 0.0)
	await _frames(5)
	var seat1: SeatController = p1.get_node(^"SeatController") as SeatController
	var seat2: SeatController = p2.get_node(^"SeatController") as SeatController
	seat1.try_board()
	seat2.try_board()
	await _frames(5)
	_check(p1.is_seated() and p2.is_seated(), "setup: tripulacao embarcada")
	return {
		"broom": broom, "p1": p1, "p2": p2,
		"arena": world.get_node(^"GreyboxArena") as GreyboxArena,
		"director": world.get_node(
			^"GreyboxArena/ObjectiveDirector") as ObjectiveDirector,
	}

func _takeoff(broom: Broom) -> void:
	broom.set_input_override(0.0, false, 1.0)
	await _wait_until(func() -> bool: return not broom.is_anchored(), 180)
	broom.set_input_override(0.0, false, 0.3)
	await _frames(10)

func _land_and_anchor(broom: Broom) -> void:
	broom.global_position = Vector3(0.0, 0.8, 13.5)
	broom.linear_velocity = Vector3.ZERO
	broom.set_input_override(0.0, false, 0.0, true)
	await _wait_until(func() -> bool: return broom.is_anchored(), 180)
	broom.clear_input_override()
	await _frames(5)

func _wait_until(condition: Callable, max_frames: int) -> void:
	for i: int in max_frames:
		if bool(condition.call()):
			return
		await physics_frame

func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame

func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		push_error("FAIL: " + label)
