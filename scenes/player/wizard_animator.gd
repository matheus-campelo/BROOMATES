class_name WizardAnimator
extends AnimationPlayer
## Maquina de estados de animacao do mago (M0.5): escolhe a animacao
## procedural de `WizardAnimations` pelo estado do `WizardPlayer` e toca
## com blending. Prioridade: tombo > recolher > ar > agachar > carregar >
## locomocao. Sem modelo (fallback greybox) fica inerte.

const BLEND_SEC: float = 0.18
const WALK_MIN_SPEED: float = 0.4
const RUN_MIN_SPEED: float = 6.4
const JUMP_MIN_VY: float = 1.0

var _ready_anim: bool = false
var _current: StringName = &""
var _lock_timer: float = 0.0
var _lock_anim: StringName = &""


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
	_play(&"tumble", 0.12, 1.6 / maxf(duration, 0.1))


func play_pickup() -> void:
	if not _ready_anim or _lock_anim == &"tumble":
		return
	_lock_anim = &"pickup"
	_lock_timer = 0.55
	_play(&"pickup", 0.1, 1.0)


func reset_pose() -> void:
	if not _ready_anim:
		return
	_lock_anim = &""
	_lock_timer = 0.0
	_play(&"RESET", 0.0, 1.0)
	advance(0.0)
	_current = &""
	_play(&"idle", 0.0, 1.0)


func update_locomotion(delta: float, horizontal_speed: float, grounded: bool,
		vertical_velocity: float, crouching: bool, hold_weight: int, tumbled: bool) -> void:
	if not _ready_anim:
		return
	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)
		if _lock_timer > 0.0 or tumbled:
			return
		_lock_anim = &""
	var target: StringName = _pick(horizontal_speed, grounded, vertical_velocity,
		crouching, hold_weight)
	var speed_scale_value: float = 1.0
	if target == &"walk" or target == &"carry_light_walk" or target == &"carry_heavy_walk":
		speed_scale_value = clampf(horizontal_speed / 5.2, 0.65, 1.35)
	elif target == &"run":
		speed_scale_value = clampf(horizontal_speed / 8.2, 0.8, 1.25)
	elif target == &"crouch_walk":
		speed_scale_value = clampf(horizontal_speed / 2.8, 0.6, 1.3)
	_play(target, BLEND_SEC, speed_scale_value)


func _pick(speed: float, grounded: bool, vy: float, crouching: bool, hold_weight: int) -> StringName:
	if not grounded:
		return &"jump" if vy > JUMP_MIN_VY else &"fall"
	if crouching:
		return &"crouch_walk" if speed >= WALK_MIN_SPEED else &"crouch_idle"
	if hold_weight == 2:
		return &"carry_heavy_walk" if speed >= WALK_MIN_SPEED else &"carry_heavy_idle"
	if hold_weight == 1:
		return &"carry_light_walk" if speed >= WALK_MIN_SPEED else &"carry_light_idle"
	if speed >= RUN_MIN_SPEED:
		return &"run"
	if speed >= WALK_MIN_SPEED:
		return &"walk"
	return &"idle"


func _play(anim_name: StringName, blend: float, speed_scale_value: float) -> void:
	if anim_name == _current and is_playing():
		speed_scale = speed_scale_value
		return
	_current = anim_name
	speed_scale = speed_scale_value
	play(anim_name, blend)
