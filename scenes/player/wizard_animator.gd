class_name WizardAnimator
extends AnimationPlayer
## Maquina de estados de animacao do mago (M0.5): escolhe a animacao
## procedural de `WizardAnimations` pelo estado do `WizardPlayer` e toca
## com blending por transicao (matriz em `_blend_for`, sem corte seco).
## Prioridade: tombo > recolher > sentado > pouso > ar > agachar >
## carregar > locomocao. Sem modelo (fallback greybox) fica inerte.
## `speed_scale` dos ciclos acompanha a velocidade com rampa suave
## (antecipacao de start/stop) e os limiares tem histerese p/ nao
## piscar entre idle/walk/run quando a velocidade oscila no limiar.

const BLEND_DEFAULT: float = 0.18
const WALK_ENTER_SPEED: float = 0.55
const WALK_EXIT_SPEED: float = 0.28
const RUN_ENTER_SPEED: float = 6.4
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

func setup(skeleton: Skeleton3D, skeleton_path: NodePath) -> void:
	if skeleton == null:
		return
	if has_animation_library(&""):
		remove_animation_library(&"")
	add_animation_library(&"", WizardAnimations.build_library(skeleton, skeleton_path))
	_ready_anim = true
	_play(&"idle", 0.0, 1.0)

func is_ready_anim() -> bool:
	return _ready_anim

func current_animation_name() -> StringName:
	return _current

func has_wizard_animation(anim_name: StringName) -> bool:
	return _ready_anim and has_animation(anim_name)

func play_tumble(duration: float) -> void:
	if not _ready_anim:
		return
	_lock_anim = &"tumble"
	_lock_timer = duration
	_land_timer = 0.0
	_play(&"tumble", 0.1, 1.6 / maxf(duration, 0.1))

func play_pickup() -> void:
	if not _ready_anim or _lock_anim == &"tumble":
		return
	_lock_anim = &"pickup"
	_lock_timer = 0.55
	_land_timer = 0.0
	_play(&"pickup", 0.08, 1.0)

func reset_pose() -> void:
	if not _ready_anim:
		return
	_lock_anim = &""
	_lock_timer = 0.0
	_land_timer = 0.0
	_prev_grounded = true
	_air_vy_min = 0.0
	_scale_smooth = 1.0
	_play(&"RESET", 0.0, 1.0)
	advance(0.0)
	_current = &""
	_play(&"idle", 0.0, 1.0)

## `seated` opcional no fim: sentado na vassoura (`sit_idle`), mesmo
## no ar. O feed vem do player/visual (orquestrador).
func update_locomotion(delta: float, horizontal_speed: float, grounded: bool,
		vertical_velocity: float, crouching: bool, hold_weight: int, tumbled: bool,
		seated: bool = false) -> void:
	if not _ready_anim:
		return
	_track_air(grounded, vertical_velocity)
	# Fotografa o pouso antes de qualquer ramo consumir o estado:
	# durante lock/sentado o impacto e descartado, nao dispara depois.
	var just_landed: bool = grounded and not _prev_grounded
	var impact: float = -_air_vy_min if just_landed else 0.0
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
	if _try_start_land(just_landed, impact, crouching, tumbled, horizontal_speed):
		return
	if _land_timer > 0.0:
		_land_timer = maxf(0.0, _land_timer - delta)
		if _land_timer > 0.0 and grounded and not tumbled:
			return
		_land_timer = 0.0
	var target: StringName = _pick(horizontal_speed, grounded, vertical_velocity,
		crouching, hold_weight)
	var target_scale: float = _target_scale(target, horizontal_speed)
	if _is_gait(target):
		if not _is_gait(_current):
			# Start: entra abaixo do alvo e acelera (antecipacao).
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

func _track_air(grounded: bool, vy: float) -> void:
	if not grounded:
		_air_vy_min = minf(_air_vy_min, vy)

## Dispara `land`/`land_hard` na transicao ar->chao pela velocidade
## de impacto; degrau pequeno (< 3.5 m/s), agachado ou queda de tombo
## (>= 10.5 m/s) nao disparam. Retorna true se o pouso assumiu.
func _try_start_land(just_landed: bool, impact: float, crouching: bool,
		tumbled: bool, horizontal_speed: float) -> bool:
	if not just_landed or crouching or tumbled or _land_timer > 0.0: return false
	if impact < LAND_MIN_IMPACT or impact >= LAND_TUMBLE_IMPACT: return false
	var hard: bool = impact >= LAND_HARD_IMPACT
	var anim_name: StringName = &"land_hard" if hard else &"land"
	var duration: float = 0.36 if hard else 0.26
	if horizontal_speed >= RUN_ENTER_SPEED:
		duration *= 0.7  # pouso correndo flui p/ o run, sem travar
	_land_timer = duration
	var anim_len: float = 0.38 if hard else 0.28
	_play(anim_name, 0.05, anim_len / duration)
	return true

func _pick(speed: float, grounded: bool, vy: float, crouching: bool, hold_weight: int) -> StringName:
	if not grounded: return &"jump" if vy > JUMP_MIN_VY else &"fall"
	var moving: bool = speed >= (WALK_EXIT_SPEED if _is_gait(_current)
		else WALK_ENTER_SPEED)
	if crouching: return &"crouch_walk" if moving else &"crouch_idle"
	if hold_weight == 2: return &"carry_heavy_walk" if moving else &"carry_heavy_idle"
	if hold_weight == 1: return &"carry_light_walk" if moving else &"carry_light_idle"
	var running: bool = speed >= (RUN_EXIT_SPEED if _current == &"run"
		else RUN_ENTER_SPEED)
	if running: return &"run"
	if moving: return &"walk"
	return &"idle"

func _target_scale(target: StringName, speed: float) -> float:
	# Referencia = velocidade de design do player (scale 1 nela);
	# piso baixo p/ o pe nao patinar andando devagar.
	match target:
		&"walk", &"carry_light_walk", &"carry_heavy_walk":
			return clampf(speed / 5.2, 0.3, 1.35)
		&"run":
			return clampf(speed / 8.2, 0.55, 1.25)
		&"crouch_walk":
			return clampf(speed / 2.8, 0.35, 1.3)
	return 1.0

## Matriz de blends (s) por familia de transicao: pulo e pouso entram
## rapido (resposta), start/stop e crouch tem settle mais longo.
func _blend_for(from_anim: StringName, to_anim: StringName) -> float:
	if from_anim == to_anim or from_anim == &"": return BLEND_DEFAULT
	var from_fam: StringName = _family(from_anim)
	var to_fam: StringName = _family(to_anim)
	if to_anim == &"jump": return 0.07
	if to_fam == &"land": return 0.05
	if from_fam == &"land": return 0.16
	if to_fam == &"sit" or from_fam == &"sit": return 0.35 if to_fam == &"sit" else 0.3
	if from_anim == &"jump" and to_anim == &"fall": return 0.22
	if from_fam == &"air" or to_fam == &"air": return 0.12
	if to_fam == &"crouch" and from_fam != &"crouch": return 0.26  # entrada do crouch com settle
	if from_fam == &"crouch" and to_fam != &"crouch": return 0.24
	if from_fam == &"crouch" and to_fam == &"crouch": return 0.2
	if from_fam == &"carry" or to_fam == &"carry": return 0.22
	if from_anim == &"idle" and to_anim == &"walk": return 0.24
	if from_anim == &"walk" and to_anim == &"idle": return 0.28  # stop com settle
	if from_anim == &"walk" and to_anim == &"run": return 0.2
	if from_anim == &"run" and to_anim == &"walk": return 0.26
	if to_anim == &"idle": return 0.26
	return BLEND_DEFAULT

func _family(anim_name: StringName) -> StringName:
	match anim_name:
		&"crouch_idle", &"crouch_walk":
			return &"crouch"
		&"carry_light_idle", &"carry_light_walk", &"carry_heavy_idle", &"carry_heavy_walk":
			return &"carry"
		&"jump", &"fall":
			return &"air"
		&"land", &"land_hard":
			return &"land"
		&"sit_idle":
			return &"sit"
	return anim_name

func _is_gait(anim_name: StringName) -> bool:
	return anim_name in [&"walk", &"run", &"crouch_walk",
		&"carry_light_walk", &"carry_heavy_walk"]


func _play(anim_name: StringName, blend: float, speed_scale_value: float) -> void:
	if anim_name == _current and is_playing():
		speed_scale = speed_scale_value
		return
	_current = anim_name
	speed_scale = speed_scale_value
	play(anim_name, blend)
