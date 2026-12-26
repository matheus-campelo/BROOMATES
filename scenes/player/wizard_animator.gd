class_name WizardAnimator
extends AnimationPlayer
## Maquina de estados de animacao do mago (M0.5): escolhe a animacao
## procedural de `WizardAnimations` pelo estado do player, com blending
## por transicao e histerese nos limiares (nao pisca idle/walk/run).
## Prioridade: tombo > recolher > sentado > pouso > ar > agachar >
## carregar > locomocao. CARRY COMPOE: agachar/pular/cair/pousar
## carregando usa clips *_carry_* (bracos segurando), nunca solta o
## objeto; sentado nao recolhe (pickup ignorado) e tombo solta (correto).
## `speed_scale` vem da tabela unica de WizardAnimations (escala linear,
## patinagem minima documentada la) com rampa de start/stop.
## `gait_phase()` expoe a fase REAL do clip p/ a camada de vida pulsar
## em fase com o passo (cotovelo/bob), sem relogio paralelo.

signal jumped
## Feet first, at that many m/s: never seated, nor thrown to the floor.
signal landed(impact: float)

const BLEND_DEFAULT: float = 0.18
const WALK_ENTER_SPEED: float = 0.55
const WALK_EXIT_SPEED: float = 0.28
const RUN_ENTER_SPEED: float = WizardAnimations.RUN_ENTER_SPEED
const RUN_EXIT_SPEED: float = 5.7
const JUMP_MIN_VY: float = 1.0
const LAND_MIN_IMPACT: float = 3.5  # abaixo: degrau pequeno, sem pouso
const LAND_HARD_IMPACT: float = 7.5
const LAND_TUMBLE_IMPACT: float = 10.5  # >=: player tomba, nao brigar
const SCALE_RAMP_PER_SEC: float = 2.4

var _ready_anim: bool = false
var _current: StringName = &""
var _lock_timer: float = 0.0
var _lock_anim: StringName = &""
var _was_locked: bool = false
var _prev_grounded: bool = true
var _air_vy_min: float = 0.0
var _land_timer: float = 0.0
var _scale_smooth: float = 1.0
var _seated: bool = false

## Idempotente: setup duplo troca a library e zera o estado, sem duplicar.
func setup(skeleton: Skeleton3D, skeleton_path: NodePath) -> void:
	if skeleton == null:
		return
	if has_animation_library(&""):
		remove_animation_library(&"")
	add_animation_library(&"", WizardAnimations.build_library(skeleton, skeleton_path))
	_ready_anim = true
	_clear_state()
	_current = &""
	_play(&"idle", 0.0, 1.0)

func is_ready_anim() -> bool:
	return _ready_anim

func current_animation_name() -> StringName:
	return _current

func has_wizard_animation(anim_name: StringName) -> bool:
	return _ready_anim and has_animation(anim_name)

## Fase do passo em radianos [0, TAU) do clip de gait tocando, ou -1
## fora de gait. Convencao das chaves: sin(fase) = swing da coxa direita;
## cotovelo direito flexiona maximo em sin(fase) = -1.
func gait_phase() -> float:
	if not _ready_anim or not WizardAnimations.is_gait(_current):
		return -1.0
	if current_animation != _current or not has_animation(_current):
		return -1.0
	var length: float = get_animation(_current).length
	if length <= 0.0:
		return -1.0
	return TAU * fmod(current_animation_position / length, 1.0)

func _clear_state() -> void:
	_lock_anim = &""; _lock_timer = 0.0; _land_timer = 0.0
	_was_locked = false; _seated = false; _prev_grounded = true
	_air_vy_min = 0.0; _scale_smooth = 1.0

func play_tumble(duration: float) -> void:
	if not _ready_anim:
		return
	_lock_anim = &"tumble"
	_lock_timer = duration
	_land_timer = 0.0
	_play(&"tumble", 0.18, 1.6 / maxf(duration, 0.1))

func play_pickup() -> void:
	# Sentado no cabo nao recolhe: nao rouba a pose do sit_idle.
	if not _ready_anim or _lock_anim == &"tumble" or _seated:
		return
	_lock_anim = &"pickup"
	_lock_timer = 0.55
	_land_timer = 0.0
	_play(&"pickup", 0.08, 1.0)

## Respawn/teleporte: zera locks/timers/histerese. A camada de vida tem
## o proprio reset (WizardLifeRig.reset); quem teleporta chama os dois.
func reset_pose() -> void:
	if not _ready_anim:
		return
	_clear_state()
	_play(&"RESET", 0.0, 1.0)
	advance(0.0)
	_current = &""
	_play(&"idle", 0.0, 1.0)

## `hold_weight`: 0 livre, 1 uma mao, 2 duas maos (clampado no contrato).
func update_locomotion(delta: float, horizontal_speed: float, grounded: bool,
		vertical_velocity: float, crouching: bool, hold_weight: int, tumbled: bool,
		seated: bool = false) -> void:
	if not _ready_anim:
		return
	hold_weight = clampi(hold_weight, 0, 2)
	_seated = seated
	if not grounded:
		_air_vy_min = minf(_air_vy_min, vertical_velocity)
	# Fotografa o pouso antes de qualquer ramo consumir o estado:
	# durante lock/sentado o impacto e descartado, nao dispara depois.
	var just_landed: bool = grounded and not _prev_grounded
	var impact: float = -_air_vy_min if just_landed else 0.0
	if not (tumbled or seated):
		if just_landed and impact >= LAND_MIN_IMPACT: landed.emit(impact)
		elif _prev_grounded and not grounded and vertical_velocity > JUMP_MIN_VY: jumped.emit()
	_prev_grounded = grounded
	if grounded:
		_air_vy_min = 0.0
	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)
		var jump_cancels_pickup: bool = _lock_anim == &"pickup" \
			and not grounded and vertical_velocity > JUMP_MIN_VY
		if (_lock_timer > 0.0 or tumbled) and not jump_cancels_pickup:
			return
		_lock_anim = &""
		_was_locked = true
	if seated:
		_land_timer = 0.0
		_play(&"sit_idle", _blend_for(_current, &"sit_idle"), 1.0)
		return
	if _try_start_land(just_landed, impact, crouching, tumbled,
			horizontal_speed, hold_weight):
		return
	if _land_timer > 0.0:
		_land_timer = maxf(0.0, _land_timer - delta)
		if _land_timer > 0.0 and grounded and not tumbled:
			return
		_land_timer = 0.0
	var target: StringName = _pick(horizontal_speed, grounded, vertical_velocity,
		crouching, hold_weight)
	var target_scale: float = WizardAnimations.gait_scale(target, horizontal_speed)
	if WizardAnimations.is_gait(target):
		if not WizardAnimations.is_gait(_current):
			_scale_smooth = minf(_scale_smooth, target_scale * 0.65)
		_scale_smooth = move_toward(_scale_smooth, target_scale,
			SCALE_RAMP_PER_SEC * delta)
	else:
		_scale_smooth = target_scale
	var blend: float = _blend_for(_current, target)
	if _was_locked and target != _current:
		blend = maxf(blend, 0.22)  # saida de tombo/recolher com settle
		_was_locked = false
	_play(target, blend, _scale_smooth)

## Pouso na transicao ar->chao; degrau pequeno, agachado ou queda de
## tombo nao disparam. Carregando pousa segurando (land_*_carry_*).
func _try_start_land(just_landed: bool, impact: float, crouching: bool,
		tumbled: bool, horizontal_speed: float, hold_weight: int) -> bool:
	if not just_landed or crouching or tumbled or _land_timer > 0.0:
		return false
	if impact < LAND_MIN_IMPACT or impact >= LAND_TUMBLE_IMPACT:
		return false
	var hard: bool = impact >= LAND_HARD_IMPACT
	var suffix: String = ["", "_carry_light", "_carry_heavy"][hold_weight]
	var anim_name: StringName = StringName(("land_hard" if hard else "land") + suffix)
	var duration: float = 0.36 if hard else 0.26
	if horizontal_speed >= RUN_ENTER_SPEED:
		duration *= 0.7  # pouso correndo flui p/ o run, sem travar
	_land_timer = duration
	_play(anim_name, _blend_for(_current, anim_name), (0.38 if hard else 0.28) / duration)
	return true

func _pick(speed: float, grounded: bool, vy: float, crouching: bool,
		hold_weight: int) -> StringName:
	var suffix: String = ["", "_carry_light", "_carry_heavy"][hold_weight]
	if not grounded:
		return StringName(("jump" if vy > JUMP_MIN_VY else "fall") + suffix)
	var moving: bool = speed >= (WALK_EXIT_SPEED
		if WizardAnimations.is_gait(_current) else WALK_ENTER_SPEED)
	if crouching:
		return StringName("crouch" + suffix + ("_walk" if moving else "_idle")) \
			if hold_weight > 0 else (&"crouch_walk" if moving else &"crouch_idle")
	if hold_weight > 0:
		return StringName("carry_light_walk" if hold_weight == 1 and moving else
			"carry_light_idle" if hold_weight == 1 else
			"carry_heavy_walk" if moving else "carry_heavy_idle")
	var running: bool = speed >= (RUN_EXIT_SPEED if _current == &"run"
		else RUN_ENTER_SPEED)
	if running:
		return &"run"
	return &"walk" if moving else &"idle"

## Matriz de blends (s) por familia: o pulo entra rapido (resposta), o pouso da tempo aos bracos,
## start/stop/crouch/sentado tem settle mais longo.
func _blend_for(from_anim: StringName, to_anim: StringName) -> float:
	if from_anim == to_anim or from_anim == &"": return BLEND_DEFAULT
	var from_fam: StringName = _family(from_anim)
	var to_fam: StringName = _family(to_anim)
	if String(to_anim).begins_with("jump"): return 0.07
	if to_fam == &"land": return 0.1
	if from_fam == &"land": return 0.16
	if to_fam == &"sit" or from_fam == &"sit": return 0.35 if to_fam == &"sit" else 0.3
	if from_fam == &"air" and to_fam == &"air": return 0.22
	if from_fam == &"air" or to_fam == &"air": return 0.12
	if to_fam == &"crouch" and from_fam != &"crouch": return 0.26
	if from_fam == &"crouch" and to_fam != &"crouch": return 0.24
	if from_fam == &"crouch" and to_fam == &"crouch": return 0.2
	if from_fam == &"carry" or to_fam == &"carry": return 0.22
	if from_anim == &"idle" and to_anim == &"walk": return 0.24
	if from_anim == &"walk" and to_anim == &"idle": return 0.28
	if from_anim == &"walk" and to_anim == &"run": return 0.2
	if from_anim == &"run" and to_anim == &"walk": return 0.26
	if to_anim == &"idle": return 0.26
	return BLEND_DEFAULT

func _family(anim_name: StringName) -> StringName:
	var n: String = String(anim_name)
	if n.begins_with("crouch"): return &"crouch"
	if n.begins_with("land"): return &"land"
	if n.begins_with("jump") or n.begins_with("fall"): return &"air"
	if n.contains("carry"): return &"carry"
	return &"sit" if anim_name == &"sit_idle" else anim_name

func _play(anim_name: StringName, blend: float, speed_scale_value: float) -> void:
	if anim_name == _current and is_playing():
		speed_scale = speed_scale_value
		return
	if anim_name == _current and String(anim_name).begins_with("jump") \
			and has_animation(anim_name):
		# Ar longo subindo: segura a ultima chave, nao re-agacha em loop.
		speed_scale = 0.0
		seek(get_animation(anim_name).length - 0.001, true)
		return
	_current = anim_name
	speed_scale = speed_scale_value
	play(anim_name, blend)
