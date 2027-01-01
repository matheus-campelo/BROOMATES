class_name PlayerInput
extends InputSnapshot
## Costura unica de input do mago (Onda 3 arquitetura): TODO gameplay le
## o snapshot daqui, ninguem mais chama Input.* nem tecla hardcoded.
## Dois perfis locais no mesmo processo: P1 (acoes canonicas, gamepad 0)
## e P2 (acoes p2_*, gamepad 1) — o P2 e o mesmo WizardPlayer com
## local_player_index=1, sem driver externo na arena. Um teste
## preenche o snapshot com inject_snapshot_data(), que o proximo poll()
## consome uma vez. Em rede o mago de outro jogador nao tem PlayerInput:
## viaja o lugar dele, nunca a tecla (RemoteWizard, CONTRACTS 7.2).
##
## Snapshot COMPLETO (verbos + assento), serializavel em Dictionary via
## make_snapshot()/inject_snapshot_data(): movimento/olhar analogicos,
## sprint/agachar/pulo, interagir, agarrar, arremessar, campainha/verbo
## do assento, eixos yaw/altitude, turbo/freio, troca de assento e os
## verbos de Grimorio/voz/ping. A vassoura le os campos seat_* do ocupante.
##
## Amostragem: _physics_process com prioridade -10 (antes do arbitro e
## do mago), uma vez por tick fisico (poll_if_stale). poll() direto
## continua existindo p/ teste unitario sincrono. Analogico proporcional
## com deadzone radial + curva (shape_analog); coyote + jump buffer sao
## semantica de input e vivem aqui.
## Arvore: WizardPlayer (CharacterBody3D) > PlayerInput (Node, este)

@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.15
## 0 = P1 (canonico/gamepad 0), 1 = P2 (p2_*/gamepad 1).
@export_range(0, 1) var local_player_index: int = 0

## Lets through what the wizard's state uses; null outside a wizard.
var gate: InputGate = null

var _local_enabled: bool = true
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _grounded: bool = false
var _mouse_look_accum: Vector2 = Vector2.ZERO
var _last_poll_frame: int = -1
## Latch de borda: is_action_just_pressed e estado por process frame;
## sem isto, ticks de fisica em burst (fps baixo) repetem o verbo
## (embarca+desembarca no mesmo toque). Cache por acao:
## [process_frame, poll_serial, resultado] — mesma poll le o mesmo
## valor (interact/grab do P1 sao a mesma acao), poll seguinte no
## mesmo process frame recebe false. Borda entregue uma unica vez.
var _edge_cache: Dictionary = {}
var _poll_serial: int = 0


func _ready() -> void:
	process_physics_priority = -10


func _physics_process(delta: float) -> void:
	poll_if_stale(delta)


## Amostra no maximo uma vez por tick fisico (o mago/arbitro chamam sem
## risco de reamostrar e perder borda).
func poll_if_stale(delta: float) -> void:
	if _last_poll_frame == Engine.get_physics_frames():
		return
	poll(delta)


## Le o input uma vez e atualiza o snapshot. Injetado tem prioridade.
func poll(delta: float) -> void:
	_last_poll_frame = Engine.get_physics_frames()
	_poll_serial += 1
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if not _injected.is_empty():
		_apply_snapshot_data(_injected)
		_injected = {}
	elif _local_enabled:
		_read_local()
	else:
		_apply_snapshot_data({})
	if gate != null:
		gate.apply(self)
	if jump_just_pressed:
		_jump_buffer_timer = jump_buffer_time


## Borda de acao entregue uma unica vez por process frame (ver latch
## acima). Dentro da mesma poll, leituras repetidas da mesma acao
## retornam o mesmo valor.
func _edge(action: StringName) -> bool:
	var frame: int = Engine.get_process_frames()
	var cached: Array = _edge_cache.get(action, [])
	if cached.size() == 3 and int(cached[0]) == frame:
		return bool(cached[2]) if int(cached[1]) == _poll_serial else false
	var pressed: bool = Input.is_action_just_pressed(action)
	_edge_cache[action] = [frame, _poll_serial, pressed]
	return pressed


func _read_local() -> void:
	var p2: bool = local_player_index == 1
	var raw_move: Vector2 = Input.get_vector(
		_act(&"move_left"), _act(&"move_right"),
		_act(&"move_forward"), _act(&"move_back"), 0.0)
	var raw_look: Vector2 = Input.get_vector(
		_act(&"camera_left"), _act(&"camera_right"),
		_act(&"camera_up"), _act(&"camera_down"), 0.0)
	move_vector = shape_analog(raw_move, analog_deadzone, analog_curve_exponent)
	look_vector = shape_analog(raw_look, analog_deadzone, analog_curve_exponent)
	sprint_held = Input.is_action_pressed(_act(&"sprint"))
	crouch_held = Input.is_action_pressed(_act(&"crouch"))
	jump_held = Input.is_action_pressed(_act(&"jump"))
	jump_just_pressed = _edge(_act(&"jump"))
	interact_held = Input.is_action_pressed(_act(&"interact"))
	interact_just_pressed = _edge(_act(&"interact"))
	grab_held = Input.is_action_pressed(_act(&"grab"))
	grab_just_pressed = _edge(_act(&"grab"))
	throw_held = Input.is_action_pressed(_act(&"throw"))
	throw_just_pressed = _edge(_act(&"throw"))
	bell_just_pressed = _edge(_act(&"bell"))
	seat_yaw_axis = Input.get_axis(_act(&"seat_yaw_left"), _act(&"seat_yaw_right"))
	seat_alt_axis = Input.get_axis(_act(&"seat_alt_down"), _act(&"seat_alt_up"))
	seat_turbo_held = Input.is_action_pressed(_act(&"seat_turbo"))
	seat_brake_held = Input.is_action_pressed(_act(&"seat_brake"))
	seat_verb_held = Input.is_action_pressed(_act(&"seat_verb"))
	seat_verb_just_pressed = _edge(_act(&"seat_verb"))
	seat_swap_just_pressed = p2 == false and _edge(&"broom_seat_swap")
	seat_winch_just_pressed = p2 == false and _edge(&"broom_winch")
	seat_crane_just_pressed = p2 == false and _edge(&"broom_crane")
	seat_flight_just_pressed = p2 == false and _edge(&"broom_flight_mode")
	cast_just_pressed = p2 == false and _edge(&"cast_spell")
	inspect_grimoire_held = p2 == false and Input.is_action_pressed(&"inspect_grimoire")
	inspect_contract_held = p2 == false and Input.is_action_pressed(&"inspect_contract")
	spell_next_just_pressed = p2 == false and _edge(&"spell_cycle_next")
	spell_prev_just_pressed = p2 == false and _edge(&"spell_cycle_prev")
	ping_held = p2 == false and Input.is_action_pressed(&"ping_wheel")
	ping_just_pressed = p2 == false and _edge(&"ping_wheel")
	voice_ptt_held = p2 == false and Input.is_action_pressed(&"voice_ptt")


## Nome da acao no InputMap p/ este perfil (unico lugar que conhece o
## prefixo p2_; CONTRACTS 2.2 lista os bindings).
func _act(verb: StringName) -> StringName:
	if local_player_index == 0:
		match verb:
			&"interact", &"grab":
				return &"grab_interact"
			&"throw":
				return &"throw_use"
			&"bell":
				return &"broom_horn"
			&"seat_yaw_left":
				return &"p1_yaw_left"
			&"seat_yaw_right":
				return &"p1_yaw_right"
			&"seat_alt_down":
				return &"broom_pitch_down"
			&"seat_alt_up":
				return &"broom_pitch_up"
			&"seat_turbo":
				return &"p1_turbo"
			&"seat_brake":
				return &"broom_brake"
			&"seat_verb":
				return &"broom_action_primary"
			_:
				return verb
	match verb:
		&"interact":
			return &"p2_interact"
		&"grab":
			return &"p2_grab"
		&"bell":
			return &"p2_bell"
		&"seat_yaw_left":
			return &"p2_move_left"
		&"seat_yaw_right":
			return &"p2_move_right"
		&"seat_alt_down":
			return &"p2_alt_down"
		&"seat_alt_up":
			return &"p2_alt_up"
		&"seat_turbo":
			return &"p2_sprint"
		&"seat_brake":
			return &"p2_winch"
		&"seat_verb":
			return &"p2_bell"
		_:
			return StringName("p2_" + String(verb))


## O mago informa o chao a cada tick (coyote renova/decai aqui).
func note_grounded(grounded: bool, delta: float) -> void:
	_grounded = grounded
	if grounded:
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)


## True uma vez se ha pulo bufferizado e chao/coyote permite.
func try_consume_jump() -> bool:
	if _jump_buffer_timer <= 0.0:
		return false
	if not _grounded and _coyote_timer <= 0.0:
		return false
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	return true


## Descarta o pulo bufferizado (Enter contextual virou embarque/ajuda).
func discard_jump_buffer() -> void:
	_jump_buffer_timer = 0.0


func is_jump_buffered() -> bool:
	return _jump_buffer_timer > 0.0


func coyote_remaining() -> float:
	return _coyote_timer


## False = avatar sem device proprio: poll() zera o snapshot.
func set_local_enabled(enabled: bool) -> void:
	_local_enabled = enabled
	if not enabled:
		_mouse_look_accum = Vector2.ZERO


func is_local_enabled() -> bool:
	return _local_enabled


func _input(event: InputEvent) -> void:
	if local_player_index == 0:
		InputGlyphs.live.observe(event, analog_deadzone, _local_enabled)


## Mouse acumulado (so P1 dono da camera); camera consome no _process.
func consume_mouse_look() -> Vector2:
	var accum: Vector2 = _mouse_look_accum
	_mouse_look_accum = Vector2.ZERO
	return accum


func _unhandled_input(event: InputEvent) -> void:
	if not _local_enabled or local_player_index != 0:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_mouse_look_accum += mm.relative
