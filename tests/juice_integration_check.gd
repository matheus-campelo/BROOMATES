extends SceneTree
## Prova de integracao do juice (Onda 2): instancia o game_world REAL e
## dirige o loop curto embarcar -> decolar -> turbo -> pousar ->
## desembarcar -> tombo, conferindo que som (AudioDirector.sfx_played),
## VFX (TurboTrail/TumbleStars/CameraJuice shake+FOV) e HUD de voo
## (barra de turbo, indicador de pouso, toast de negacao) disparam dos
## sinais reais, sem mock. Fases de voo/tombo em JuiceFlightPhase;
## aqui orquestracao, locomocao, abismo/anel e o log de sinais
## (JUICE-LOG). Rodar:
##   godot --headless --path . --script res://tests/juice_integration_check.gd

const WORLD: PackedScene = preload("res://scenes/main/game_world.tscn")

var _passed: int = 0
var _failed: int = 0
var _sfx: Array[StringName] = []
var _events: Array[String] = []
var _p1: WizardPlayer
var _p2: WizardPlayer
var _broom: Broom
var _audio: AudioDirector
var _vfx: VfxDirector
var _hud: PlayerHud
var _camera: Camera3D
var _juice: CameraJuice
var _flight: JuiceFlightPhase = JuiceFlightPhase.new()


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var world: Node3D = WORLD.instantiate() as Node3D
	_p1 = world.get_node(^"WizardPlayer") as WizardPlayer
	_p2 = world.get_node(^"WizardPlayerP2") as WizardPlayer
	_broom = world.get_node(^"Broom") as Broom
	_audio = world.get_node_or_null(^"AudioDirector") as AudioDirector
	_vfx = world.get_node_or_null(^"VfxDirector") as VfxDirector
	_hud = _p1.get_node(^"PlayerHud") as PlayerHud
	_camera = _p1.get_node(^"CameraRig/SpringArm3D/Camera3D") as Camera3D
	_assert(_audio != null and _vfx != null,
			"AudioDirector+VfxDirector no game_world")
	if _audio == null or _vfx == null:
		quit(1)
		return
	_flight.setup(self, _p1, _p2, _broom, _audio, _hud, _camera, _sfx, _events)
	_flight.asserted.connect(_assert)
	_connect_log(world)  # antes da arvore: captura ate a ancora inicial
	root.add_child(world)
	await _flight.frames(90)
	_juice = _vfx.camera_juice()
	_flight.juice = _juice
	_assert(_juice != null and _juice.is_bound() and _juice.is_rig_owned(),
			"CameraJuice contribuinte do rig (dono unico) na camera do P1")
	_assert(_p2.get_node_or_null(^"TumbleStars") != null
			and _p2.get_node_or_null(^"DustPuff") != null,
			"TumbleStars+DustPuff filhos do P2 (paridade VFX)")
	_assert(_audio.bound_wizard_count() == 2
			and _vfx.bound_wizard_count() == 2,
			"audio+VFX ligados nos 2 magos")
	_assert(_audio.beds_playing() and AudioServer.get_bus_index(&"SFX") > 0,
			"ambience/music tocando + bus SFX existe")
	_assert(_broom.get_node_or_null(^"TurboTrail") != null,
			"TurboTrail filho da vassoura")
	_assert(_p1.get_node_or_null(^"TumbleStars") != null
			and _p1.get_node_or_null(^"DustPuff") != null,
			"TumbleStars+DustPuff filhos do P1")
	_assert(_audio.get_child_count() >= 13,
			"pool de audio montado (%d nos)" % _audio.get_child_count())
	_assert(_broom.is_anchored() and _sfx.has(&"anchor"),
			"ancora inicial tocou sfx anchor")
	_assert(_hud.get_landing_state() == PlayerHud.LANDING_ANCHORED,
			"HUD semeado: pouso=ANCORADO")
	await _locomotion_sfx()
	await _flight.board_denied()
	await _flight.board_and_fly()
	await _flight.land_and_disembark()
	await _flight.tumble(world)
	await _abyss_and_ring()
	_flight.release_all()
	print("JUICE SUMMARY: %d passed, %d failed | sfx=%s"
			% [_passed, _failed, str(_sfx)])
	quit(0 if _failed == 0 else 1)


func _connect_log(world: Node3D) -> void:
	_audio.sfx_played.connect(func(id: StringName) -> void:
		_sfx.append(id)
		_log("sfx_played(%s)" % id))
	_audio.turbo_changed.connect(func(active: bool) -> void:
		_log("audio.turbo_changed(%s)" % active))
	_broom.turbo_state_changed.connect(
			func(charge: float, active: bool, hot: bool) -> void:
				_log("turbo_state_changed(charge=%.2f active=%s hot=%s)"
						% [charge, active, hot]))
	_broom.landing_state_changed.connect(func(state: int) -> void:
		_log("landing_state_changed(%d)" % state))
	_broom.anchor_engaged.connect(func() -> void: _log("anchor_engaged"))
	_broom.anchor_released.connect(func() -> void: _log("anchor_released"))
	_broom.impact_wobble.connect(func(speed: float) -> void:
		_log("impact_wobble(%.1f)" % speed))
	var seat: SeatController = _p1.get_node(^"SeatController") as SeatController
	seat.boarded.connect(func(i: int) -> void: _log("boarded(%d)" % i))
	seat.disembarked.connect(func() -> void: _log("disembarked"))
	seat.board_denied.connect(func(r: StringName) -> void:
		_log("board_denied(%s)" % r))
	seat.disembark_denied.connect(func(r: StringName) -> void:
		_log("disembark_denied(%s)" % r))
	var arena: GreyboxArena = world.get_node(^"GreyboxArena") as GreyboxArena
	arena.ring_passed.connect(func(i: int, _b: Node3D) -> void:
		_log("ring_passed(%d)" % i))
	arena.body_returned.connect(func(_b: Node3D, _p: Vector3) -> void:
		_log("body_returned"))
	_p1.tumble_started.connect(func(d: float, _dir: Vector3) -> void:
		_log("tumble_started(%.1fs)" % d))


func _locomotion_sfx() -> void:
	_flight.teleport(_p1, Vector3(-8.0, 0.05, 16.0))
	await _flight.frames(10)
	var dust: DustPuff = _p1.get_node(^"DustPuff") as DustPuff
	var dust_seen: bool = false
	Input.action_press(&"move_right")
	Input.action_press(&"sprint")
	for i: int in 100:
		await _flight.frames(1)
		if dust != null and dust.is_playing():
			dust_seen = true
	Input.action_release(&"move_right")
	Input.action_release(&"sprint")
	_assert(_sfx.has(&"footstep"), "corrida tocou sfx footstep (polling)")
	_assert(dust_seen, "poeira de corrida emitindo (polling)")
	await _flight.frames(30)
	await _flight.tap(&"jump")
	await _flight.frames(80)
	_assert(_sfx.has(&"jump") and _sfx.has(&"land"),
			"pulo+pouso tocaram sfx jump/land")


func _abyss_and_ring() -> void:
	for i: int in 300:
		await _flight.frames(1)
		if not _p1.is_tumbled():
			break
	_flight.teleport(_p1, Vector3(15.0, 0.5, 14.0))
	_p1.velocity = Vector3(0.0, -2.0, 0.0)
	for i: int in 240:
		await _flight.frames(1)
		if _sfx.has(&"abyss_return"):
			break
	_assert(_events.has("body_returned") and _sfx.has(&"abyss_return"),
			"abismo: body_returned + sfx abyss_return (+splash)")
	_broom.break_anchor()
	_broom.freeze = false
	_broom.global_position = Vector3(0.0, 3.6, -10.2)
	_broom.linear_velocity = Vector3(0.0, 0.0, -6.0)
	for i: int in 120:
		await _flight.frames(1)
		if _sfx.has(&"ring_success"):
			break
	_assert(_sfx.has(&"ring_success"),
			"anel: ring_passed + sfx ring_success (+glow/FOV)")


func _log(event: String) -> void:
	_events.append(event)
	print("JUICE-LOG ", event)


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("PASS: ", label)
	else:
		_failed += 1
		push_error("FAIL: " + label)
