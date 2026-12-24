extends SceneTree
## Prova de integracao do juice (Onda 2): instancia o game_world REAL e
## dirige o loop curto embarcar -> decolar -> turbo -> pousar -> desembarcar
## -> tombo, conferindo que som (AudioDirector.sfx_played), VFX
## (TurboTrail/TumbleStars/CameraJuice shake+FOV) e HUD de voo (barra de
## turbo, indicador de pouso, toast de negacao) disparam dos sinais reais
## (turbo_state_changed/landing_state_changed/board_denied/...), sem mock.
## Cada sinal ouvido sai no log como JUICE-LOG. Rodar:
##   godot --headless --path . --script res://tests/juice_integration_check.gd

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")
var _passed: int = 0; var _failed: int = 0
var _sfx: Array[StringName] = []; var _events: Array[String] = []
var _p1: WizardPlayer; var _p2: WizardPlayer; var _broom: Broom
var _audio: AudioDirector; var _vfx: VfxDirector; var _hud: PlayerHud
var _camera: Camera3D; var _juice: CameraJuice
var _max_trauma: float = 0.0; var _max_fov: float = 0.0

func _initialize() -> void: call_deferred(&"_run")

func _run() -> void:
	var world: Node3D = WORLD.instantiate() as Node3D
	_p1 = world.get_node(^"WizardPlayer") as WizardPlayer
	_p2 = world.get_node(^"WizardPlayerP2") as WizardPlayer
	_broom = world.get_node(^"Broom") as Broom
	_audio = world.get_node_or_null(^"AudioDirector") as AudioDirector
	_vfx = world.get_node_or_null(^"VfxDirector") as VfxDirector
	_hud = _p1.get_node(^"PlayerHud") as PlayerHud
	_camera = _p1.get_node(^"CameraRig/SpringArm3D/Camera3D") as Camera3D
	_assert(_audio != null and _vfx != null, "AudioDirector+VfxDirector no game_world")
	if _audio == null or _vfx == null: quit(1); return
	_connect_log(world)  # antes da arvore: captura ate a ancora inicial
	root.add_child(world)
	await _frames(90)
	_juice = _vfx.camera_juice()
	_assert(_juice != null and _juice.is_bound() and _juice.is_rig_owned(),
			"CameraJuice contribuinte do rig (dono unico) na camera do P1")
	_assert(_p2.get_node_or_null(^"TumbleStars") != null and _p2.get_node_or_null(^"DustPuff") != null,
			"TumbleStars+DustPuff filhos do P2 (paridade VFX)")
	_assert(_audio.bound_wizard_count() == 2 and _vfx.bound_wizard_count() == 2,
			"audio+VFX ligados nos 2 magos")
	_assert(_audio.beds_playing() and AudioServer.get_bus_index(&"SFX") > 0,
			"ambience/music tocando + bus SFX existe")
	_assert(_broom.get_node_or_null(^"TurboTrail") != null, "TurboTrail filho da vassoura")
	_assert(_p1.get_node_or_null(^"TumbleStars") != null and _p1.get_node_or_null(^"DustPuff") != null,
			"TumbleStars+DustPuff filhos do P1")
	_assert(_audio.get_child_count() >= 13, "pool de audio montado (%d nos)" % _audio.get_child_count())
	_assert(_broom.is_anchored() and _sfx.has(&"anchor"), "ancora inicial tocou sfx anchor")
	_assert(_hud.get_landing_state() == PlayerHud.LANDING_ANCHORED, "HUD semeado: pouso=ANCORADO")
	await _locomotion_sfx()
	await _board_denied()
	await _board_and_fly()
	await _land_and_disembark(world)
	await _tumble(world)
	await _abyss_and_ring()
	_release_all()
	print("JUICE SUMMARY: %d passed, %d failed | sfx=%s" % [_passed, _failed, str(_sfx)])
	quit(0 if _failed == 0 else 1)

func _connect_log(world: Node3D) -> void:
	_audio.sfx_played.connect(func(id: StringName) -> void:
		_sfx.append(id); _log("sfx_played(%s)" % id))
	_audio.turbo_changed.connect(func(active: bool) -> void: _log("audio.turbo_changed(%s)" % active))
	_broom.turbo_state_changed.connect(func(charge: float, active: bool, hot: bool) -> void:
		_log("turbo_state_changed(charge=%.2f active=%s hot=%s)" % [charge, active, hot]))
	_broom.landing_state_changed.connect(func(state: int) -> void:
		_log("landing_state_changed(%d)" % state))
	_broom.anchor_engaged.connect(func() -> void: _log("anchor_engaged"))
	_broom.anchor_released.connect(func() -> void: _log("anchor_released"))
	_broom.impact_wobble.connect(func(speed: float) -> void: _log("impact_wobble(%.1f)" % speed))
	var seat: SeatController = _p1.get_node(^"SeatController") as SeatController
	seat.boarded.connect(func(i: int) -> void: _log("boarded(%d)" % i))
	seat.disembarked.connect(func() -> void: _log("disembarked"))
	seat.board_denied.connect(func(r: StringName) -> void: _log("board_denied(%s)" % r))
	seat.disembark_denied.connect(func(r: StringName) -> void: _log("disembark_denied(%s)" % r))
	var arena: GreyboxArena = world.get_node(^"GreyboxArena") as GreyboxArena
	arena.ring_passed.connect(func(i: int, _b: Node3D) -> void: _log("ring_passed(%d)" % i))
	arena.body_returned.connect(func(_b: Node3D, _p: Vector3) -> void: _log("body_returned"))
	_p1.tumble_started.connect(func(d: float, _dir: Vector3) -> void: _log("tumble_started(%.1fs)" % d))

func _locomotion_sfx() -> void:
	_teleport(_p1, Vector3(-8.0, 0.05, 16.0)); await _frames(10)
	var dust: DustPuff = _p1.get_node(^"DustPuff") as DustPuff
	var dust_seen: bool = false
	Input.action_press(&"move_right"); Input.action_press(&"sprint")
	for i: int in 100:
		await _frames(1)
		if dust != null and dust.is_playing(): dust_seen = true
	Input.action_release(&"move_right"); Input.action_release(&"sprint")
	_assert(_sfx.has(&"footstep"), "corrida tocou sfx footstep (polling)")
	_assert(dust_seen, "poeira de corrida emitindo (polling)")
	await _frames(30); await _tap(&"jump"); await _frames(80)
	_assert(_sfx.has(&"jump") and _sfx.has(&"land"), "pulo+pouso tocaram sfx jump/land")

func _abyss_and_ring() -> void:
	for i: int in 300:
		await _frames(1)
		if not _p1.is_tumbled(): break
	_teleport(_p1, Vector3(15.0, 0.5, 14.0)); _p1.velocity = Vector3(0.0, -2.0, 0.0)
	for i: int in 240:
		await _frames(1)
		if _sfx.has(&"abyss_return"): break
	_assert(_events.has("body_returned") and _sfx.has(&"abyss_return"),
			"abismo: body_returned + sfx abyss_return (+splash)")
	_broom.break_anchor(); _broom.freeze = false
	_broom.global_position = Vector3(0.0, 3.6, -10.2)
	_broom.linear_velocity = Vector3(0.0, 0.0, -6.0)
	for i: int in 120:
		await _frames(1)
		if _sfx.has(&"ring_success"): break
	_assert(_sfx.has(&"ring_success"), "anel: ring_passed + sfx ring_success (+glow/FOV)")

func _board_denied() -> void:
	_teleport(_p1, Vector3(-14.0, 0.05, 16.0)); _teleport(_p2, Vector3(14.0, 0.05, 16.0))
	await _frames(10); await _tap(&"grab_interact")
	_assert(_events.has("board_denied(no_anchored_broom_in_range)"), "E longe -> board_denied")
	var toast: Label = _hud.get_node(^"RootControl/DeniedToast") as Label
	_assert(toast != null and toast.visible and _hud.get_denied_text().contains("vassoura"),
			"toast de negacao visivel: '%s'" % _hud.get_denied_text())
	_assert(not _hud.is_flight_context(), "sem contexto de voo a pe")
	_assert(_sfx.has(&"ui_denied"), "negacao tocou ui_denied no bus UI")

func _board_and_fly() -> void:
	_teleport(_p1, _broom.global_position + Vector3(1.6, -0.6, 0.0))
	_teleport(_p2, _broom.global_position + Vector3(-1.6, -0.6, 0.0))
	await _frames(15); await _tap(&"grab_interact"); await _tap(&"p2_interact")
	_assert(_broom.get_crew_count() == 2, "tripulacao embarcou, cada um sua tecla (crew=2)")
	_assert(_sfx.has(&"board"), "embarque tocou sfx board")
	_assert(_hud.is_flight_context(), "HUD em contexto de voo")
	_assert(_hud.get_landing_text().contains("ANCORADO"), "indicador: '%s'" % _hud.get_landing_text())
	Input.action_press(&"p2_alt_up")
	for i: int in 300:
		await _frames(1)
		if _broom.global_position.y >= 3.8: break
	Input.action_release(&"p2_alt_up")
	_assert(not _broom.is_anchored() and _sfx.has(&"anchor_release"),
			"decolagem soltou ancora + sfx anchor_release (y=%.2f)" % _broom.global_position.y)
	_assert(_hud.get_landing_state() != PlayerHud.LANDING_ANCHORED, "HUD saiu de ANCORADO no ar")
	await _tap(&"grab_interact")  # desembarque em voo: negado e legivel
	_assert(_events.has("disembark_denied(broom_not_anchored)"), "E em voo -> disembark_denied")
	_assert(_hud.get_denied_text().contains("ancore"), "toast: '%s'" % _hud.get_denied_text())
	_assert(_broom.get_crew_count() == 2, "ninguem caiu da vassoura")
	_max_fov = _camera.fov
	Input.action_press(&"p1_turbo")
	for i: int in 90:  # 1,5s de turbo segurando altitude ~3,6m (antes do pilar do slalom)
		if _broom.global_position.y > 3.9:
			Input.action_press(&"p2_alt_down"); Input.action_release(&"p2_alt_up")
		elif _broom.global_position.y < 3.3:
			Input.action_press(&"p2_alt_up"); Input.action_release(&"p2_alt_down")
		else:
			Input.action_release(&"p2_alt_up"); Input.action_release(&"p2_alt_down")
		await _frames(1)
	var trail: TurboTrail = _broom.get_node(^"TurboTrail") as TurboTrail
	_assert(_broom.is_turbo_active() and _audio.is_turbo_active(), "turbo ativo: vassoura + loop de audio")
	_assert(trail != null and trail.is_playing(), "TurboTrail emitindo")
	_assert(_max_fov > 75.0, "FOV alvo voo + boost por velocidade (max=%.1f)" % _max_fov)
	_assert(_audio.get_turbo_amount() > 0.3,
			"amount do turbo por velocidade (%.2f, carga %.2f)" % [_audio.get_turbo_amount(), _broom.get_turbo_charge()])
	_assert(trail.speedline_ratio() > 0.3,
			"speedlines proporcionais a velocidade (%.2f)" % trail.speedline_ratio())
	var bar: ProgressBar = _hud.get_node(^"RootControl/TurboBar") as ProgressBar
	_assert(bar != null and bar.visible and bar.value < 85.0,
			"barra de turbo visivel drenando (%.0f%%)" % (bar.value if bar != null else -1.0))
	_assert(_hud.is_turbo_active() and _hud.get_turbo_charge() < 0.85, "HUD consumiu turbo_state_changed")
	Input.action_release(&"p1_turbo"); _release_all(); await _frames(30)
	_assert(trail.turbo_ratio() == 0.0 and not _audio.is_turbo_active(),
			"soltar turbo para rastro + loop (speedlines seguem a velocidade)")
	_assert(_camera.fov < _max_fov - 2.0,
			"boost de FOV saiu apos turbo (%.1f < max %.1f)" % [_camera.fov, _max_fov])

func _land_and_disembark(world: Node3D) -> void:
	_max_trauma = 0.0
	for attempt: int in 3:  # desce+freia; se cunhar num obstaculo, sobe/gira e tenta de novo
		Input.action_press(&"p2_winch"); Input.action_press(&"p2_alt_down")
		for i: int in 420:
			await _frames(1)
			if _broom.is_anchored(): break
		_release_all()
		if _broom.is_anchored(): break
		Input.action_press(&"p2_alt_up"); Input.action_press(&"p1_yaw_right")
		await _frames(60); _release_all()
	await _frames(10)
	_assert(_broom.is_anchored(), "pouso ancorou (pos=%s)" % _broom.global_position)
	_assert(_events.count("anchor_engaged") >= 2, "anchor_engaged de novo no pouso")
	_assert(_hud.get_landing_state() == PlayerHud.LANDING_ANCHORED
			and _hud.get_landing_text().contains("ANCORADO"), "indicador de pouso: ANCORADO")
	_assert(_max_trauma > 0.05, "shake da ancora amostrado (trauma=%.2f)" % _max_trauma)
	await _tap(&"grab_interact"); await _tap(&"p2_interact")
	_assert(_broom.get_crew_count() == 0 and _sfx.has(&"disembark"), "desembarque + sfx disembark")
	_assert(not _hud.is_flight_context(), "HUD saiu do contexto de voo")

func _tumble(world: Node3D) -> void:
	var pad: TumbleTestPad = TumbleTestPad.new()
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new(); sphere.radius = 1.2
	shape_node.shape = sphere; pad.add_child(shape_node)
	pad.position = Vector3(0.0, 0.5, 2.0); world.add_child(pad)
	await _frames(5); _max_trauma = 0.0
	_teleport(_p1, Vector3(0.0, 0.1, 2.0)); await _frames(25)
	_assert(_p1.is_tumbled(), "tombo disparou")
	_assert(_sfx.has(&"tumble"), "tombo tocou sfx tumble")
	var stars: TumbleStars = _p1.get_node(^"TumbleStars") as TumbleStars
	_assert(stars != null and stars.is_playing(), "estrelas do tombo girando")
	_assert(_max_trauma > 0.2, "shake do tombo amostrado (trauma=%.2f)" % _max_trauma)
	_assert(_sfx.has(&"hat_detach") or _sfx.has(&"beard_detach"), "chapeu/barba com sfx de soltar")

func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame
		if _juice != null: _max_trauma = maxf(_max_trauma, _juice.get_trauma())
		if _camera != null: _max_fov = maxf(_max_fov, _camera.fov)

func _teleport(wizard: WizardPlayer, pos: Vector3) -> void:
	wizard.global_position = pos; wizard.velocity = Vector3.ZERO

func _tap(action: StringName) -> void:
	Input.action_press(action); await _frames(3)
	Input.action_release(action); await _frames(3)

func _release_all() -> void:
	for action: StringName in [&"grab_interact", &"move_right", &"sprint", &"jump", &"p1_turbo", &"p1_yaw_right", &"p2_alt_up", &"p2_alt_down", &"p2_winch"]:
		Input.action_release(action)

func _log(event: String) -> void:
	_events.append(event); print("JUICE-LOG ", event)

func _assert(condition: bool, label: String) -> void:
	if condition: _passed += 1; print("PASS: ", label)
	else: _failed += 1; push_error("FAIL: " + label)
