class_name JuiceFlightPhase
extends RefCounted
## Fases de voo/tombo do juice_integration_check (extraidas pelo teto
## de linhas): negacao de embarque, embarcar+decolar+turbo, pousar+
## desembarcar e tombo, dirigindo input real no game_world e conferindo
## som/VFX/HUD dos sinais reais. Asserts saem pelo sinal `asserted`
## (quem conta e imprime e o check principal); sfx/events sao as
## listas compartilhadas do log de sinais.

const BANK: SfxBankData = preload("res://data/audio/sfx_bank.tres")

signal asserted(condition: bool, label: String)

var juice: CameraJuice = null  # ligado apos o mundo entrar na arvore

var _tree: SceneTree = null
var _p1: WizardPlayer = null
var _p2: WizardPlayer = null
var _broom: Broom = null
var _hud: PlayerHud = null
var _camera: Camera3D = null
var _sfx: Array[StringName] = []
var _events: Array[String] = []
var _max_trauma: float = 0.0
var _max_fov: float = 0.0


func setup(tree: SceneTree, p1: WizardPlayer, p2: WizardPlayer,
		broom: Broom, hud: PlayerHud,
		camera: Camera3D, sfx: Array[StringName],
		events: Array[String]) -> void:
	_tree = tree
	_p1 = p1
	_p2 = p2
	_broom = broom
	_hud = hud
	_camera = camera
	_sfx = sfx
	_events = events


func board_denied() -> void:
	teleport(_p1, Vector3(-14.0, 0.05, 16.0))
	teleport(_p2, Vector3(14.0, 0.05, 16.0))
	await frames(10)
	await tap(&"grab_interact")
	_assert(_events.has("board_denied(no_anchored_broom_in_range)"),
			"E longe -> board_denied")
	var toast: Label = _hud.get_node(^"RootControl/DeniedToast") as Label
	_assert(toast != null and toast.visible
			and _hud.get_denied_text().contains("vassoura"),
			"toast de negacao visivel: '%s'" % _hud.get_denied_text())
	_assert(not _hud.is_flight_context(), "sem contexto de voo a pe")
	_assert(_sfx.has(&"ui_denied"), "negacao tocou ui_denied no bus UI")


func board_and_fly() -> void:
	teleport(_p1, _broom.global_position + Vector3(1.6, -0.6, 0.0))
	teleport(_p2, _broom.global_position + Vector3(-1.6, -0.6, 0.0))
	await frames(15)
	await tap(&"grab_interact")
	await tap(&"p2_interact")
	_assert(_broom.get_crew_count() == 2,
			"tripulacao embarcou, cada um sua tecla (crew=2)")
	_assert(_sfx.has(&"board"), "embarque tocou sfx board")
	_assert(_hud.is_flight_context(), "HUD em contexto de voo")
	_assert(_hud.get_landing_text().contains("ANCORADO"),
			"indicador: '%s'" % _hud.get_landing_text())
	Input.action_press(&"p2_alt_up")
	for i: int in 300:
		await frames(1)
		if _broom.global_position.y >= 3.8:
			break
	Input.action_release(&"p2_alt_up")
	_assert(not _broom.is_anchored() and _sfx.has(&"anchor_release"),
			"decolagem soltou ancora + sfx anchor_release (y=%.2f)"
			% _broom.global_position.y)
	_assert(_hud.get_landing_state() != PlayerHud.LANDING_ANCHORED,
			"HUD saiu de ANCORADO no ar")
	await tap(&"grab_interact")  # desembarque em voo: negado e legivel
	_assert(_events.has("disembark_denied(broom_not_anchored)"),
			"E em voo -> disembark_denied")
	_assert(_hud.get_denied_text().contains("ancore"),
			"toast: '%s'" % _hud.get_denied_text())
	_assert(_broom.get_crew_count() == 2, "ninguem caiu da vassoura")
	_max_fov = _camera.fov
	Input.action_press(&"p1_turbo")
	for i: int in 90:  # 1,5s de turbo segurando altitude ~3,6m
		if _broom.global_position.y > 3.9:
			Input.action_press(&"p2_alt_down")
			Input.action_release(&"p2_alt_up")
		elif _broom.global_position.y < 3.3:
			Input.action_press(&"p2_alt_up")
			Input.action_release(&"p2_alt_down")
		else:
			Input.action_release(&"p2_alt_up")
			Input.action_release(&"p2_alt_down")
		await frames(1)
	var trail: BroomTurbo = _broom.get_node(^"BroomTurbo") as BroomTurbo
	var wind: AudioStreamPlayer3D = _broom.get_node(^"TurboLoop") as AudioStreamPlayer3D
	_assert(_broom.is_turbo_active() and wind.playing,
			"turbo ativo: vassoura + loop de audio")
	_assert(trail != null and trail.is_playing(), "BroomTurbo emitindo")
	_assert(_max_fov > 75.0,
			"FOV alvo voo + boost por velocidade (max=%.1f)" % _max_fov)
	var speed: float = _broom.linear_velocity.length()
	_assert(wind.volume_db > _wind_at_third_db(),
			"vento do turbo alto a %.1f m/s (%.1f dB, carga %.2f)"
			% [speed, wind.volume_db, _broom.get_turbo_charge()])
	_assert(trail.speedline_ratio() > 0.3,
			"speedlines proporcionais a velocidade (%.2f)"
			% trail.speedline_ratio())
	var bar: ProgressBar = _hud.get_node(^"RootControl/TurboBar") as ProgressBar
	_assert(bar != null and bar.visible and bar.value < 85.0,
			"barra de turbo visivel drenando (%.0f%%)"
			% (bar.value if bar != null else -1.0))
	_assert(_hud.is_turbo_active() and _hud.get_turbo_charge() < 0.85,
			"HUD consumiu turbo_state_changed")
	Input.action_release(&"p1_turbo")
	release_all()
	await frames(30)
	_assert(trail.turbo_ratio() == 0.0 and not wind.playing,
			"soltar turbo para rastro + loop (speedlines seguem a velocidade)")
	_assert(_camera.fov < _max_fov - 2.0,
			"boost de FOV saiu apos turbo (%.1f < max %.1f)"
			% [_camera.fov, _max_fov])


func land_and_disembark() -> void:
	_max_trauma = 0.0
	for attempt: int in 3:  # desce+freia; se cunhar, sobe/gira e tenta de novo
		Input.action_press(&"p2_winch")
		Input.action_press(&"p2_alt_down")
		for i: int in 420:
			await frames(1)
			if _broom.is_anchored():
				break
		release_all()
		if _broom.is_anchored():
			break
		Input.action_press(&"p2_alt_up")
		Input.action_press(&"p1_yaw_right")
		await frames(60)
		release_all()
	await frames(10)
	_assert(_broom.is_anchored(),
			"pouso ancorou (pos=%s)" % _broom.global_position)
	_assert(_events.count("anchor_engaged") >= 2,
			"anchor_engaged de novo no pouso")
	_assert(_hud.get_landing_state() == PlayerHud.LANDING_ANCHORED
			and _hud.get_landing_text().contains("ANCORADO"),
			"indicador de pouso: ANCORADO")
	_assert(_max_trauma > 0.05,
			"shake da ancora amostrado (trauma=%.2f)" % _max_trauma)
	await tap(&"grab_interact")
	await tap(&"p2_interact")
	_assert(_broom.get_crew_count() == 0 and _sfx.has(&"disembark"),
			"desembarque + sfx disembark")
	_assert(not _hud.is_flight_context(), "HUD saiu do contexto de voo")


func tumble(world: Node3D) -> void:
	var pad: TumbleTestPad = TumbleTestPad.new()
	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 1.2
	shape_node.shape = sphere
	pad.add_child(shape_node)
	pad.position = Vector3(0.0, 0.5, 2.0)
	world.add_child(pad)
	await frames(5)
	_max_trauma = 0.0
	teleport(_p1, Vector3(0.0, 0.1, 2.0))
	await frames(25)
	_assert(_p1.is_tumbled(), "tombo disparou")
	_assert(_sfx.has(&"tumble"), "tombo tocou sfx tumble")
	var stars: TumbleStars = _p1.get_node(^"TumbleStars") as TumbleStars
	_assert(stars != null and stars.is_playing(), "estrelas do tombo girando")
	_assert(_max_trauma > 0.2,
			"shake do tombo amostrado (trauma=%.2f)" % _max_trauma)
	_assert(_sfx.has(&"hat_detach") or _sfx.has(&"beard_detach"),
			"chapeu/barba com sfx de soltar")


## Espera frames de fisica amostrando trauma/FOV maximos da fase.
func frames(count: int) -> void:
	for i: int in count:
		await _tree.physics_frame
		if juice != null:
			_max_trauma = maxf(_max_trauma, juice.get_trauma())
		if _camera != null:
			_max_fov = maxf(_max_fov, _camera.fov)


func teleport(wizard: WizardPlayer, pos: Vector3) -> void:
	wizard.global_position = pos
	wizard.velocity = Vector3.ZERO


func tap(action: StringName) -> void:
	Input.action_press(action)
	await frames(3)
	Input.action_release(action)
	await frames(3)


func release_all() -> void:
	for action: StringName in [&"grab_interact", &"move_right", &"sprint",
			&"jump", &"p1_turbo", &"p1_yaw_right", &"p2_alt_up",
			&"p2_alt_down", &"p2_winch"]:
		Input.action_release(action)


func _assert(condition: bool, label: String) -> void:
	asserted.emit(condition, label)


## The turbo's wind at a third of the way from drifting to full speed: its own volume, the
## game's headroom and a third of the level, less half a dB of slack.
func _wind_at_third_db() -> float:
	for sound: SfxData in BANK.sounds:
		if sound.id == &"turbo_loop":
			return sound.volume_db + AudioManagerNode.HEADROOM_DB + linear_to_db(1.0 / 3.0) - 0.5
	return 0.0
