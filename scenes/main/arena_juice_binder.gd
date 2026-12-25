class_name ArenaJuiceBinder
extends RefCounted
## Fiacao de AudioDirector, VfxDirector, HUD de voo, verbos do P2 e
## sinais do ObjectiveDirector (extraido de greybox_arena.gd pelo teto
## de 250 linhas efetivas). Sem estado de gameplay proprio.

var _arena: Node3D
var _p1: CharacterBody3D
var _p2: CharacterBody3D
var _broom: Node3D
var _juice_bound: bool = false
var _last_score: int = 0
var _objective_just_finished: bool = false


func _init(arena: Node3D) -> void:
	_arena = arena


func bind(p1: CharacterBody3D, p2: CharacterBody3D, broom: Node3D) -> void:
	if _juice_bound:
		return
	_juice_bound = true
	_p1 = p1
	_p2 = p2
	_broom = broom
	var world: Node = _arena.get_parent()
	if world == null or _p1 == null:
		return
	(world.get_node(^"AudioDirector") as AudioDirector).bind_world(world)
	var audio: AudioManagerNode = _arena.get_node(^"/root/AudioManager")
	_bind_objective(audio)
	var vfx: Node = world.get_node_or_null(^"VfxDirector")
	var juice: Node = _bind_vfx(vfx)
	var hud: Node = _p1.get_node_or_null(^"PlayerHud")
	if hud == null or _broom == null:
		return
	_broom.connect(&"turbo_state_changed", Callable(hud, &"on_turbo_state_changed"))
	_broom.connect(&"landing_state_changed", Callable(hud, &"on_landing_state_changed"))
	for wizard: CharacterBody3D in [_p1, _p2]:
		var seat: Node = wizard.get_node_or_null(^"SeatController") if wizard != null else null
		if seat == null:
			continue
		for denied: StringName in [&"board_denied", &"disembark_denied"]:
			if seat.has_signal(denied):
				seat.connect(denied, Callable(hud, &"on_board_denied"))
				if juice != null:
					seat.connect(denied, func(_reason: StringName) -> void: juice.call(&"add_shake", 0.12))
	var shield: BroomShield = _broom.get_node_or_null(^"BroomShield") as BroomShield
	if shield != null and vfx != null:
		shield.blocked.connect(func(speed: float) -> void:
			vfx.call(&"play_ring_glow_at", shield.global_position, 1.4)
			if juice != null:
				juice.call(&"add_shake", clampf(speed * 0.04, 0.15, 0.4)))
	if vfx != null:
		BroomToolEffects.bind(_broom as Broom, vfx as VfxDirector)
	_bind_p2_verbs(audio, vfx)
	hud.call(&"on_turbo_state_changed", float(_broom.call(&"get_turbo_charge")),
			bool(_broom.call(&"is_turbo_active")), bool(_broom.call(&"is_turbo_overheated")))
	hud.call(&"on_landing_state_changed", int(_broom.call(&"get_landing_state")))


func show_help(friend: CharacterBody3D) -> void:
	var audio: AudioManagerNode = _arena.get_node(^"/root/AudioManager")
	audio.play_at(&"grab", friend.global_position, 1.0, 1.4)
	var vfx: VfxDirector = _arena.get_node(^"../VfxDirector") as VfxDirector
	vfx.play_dust_at(friend.global_position, 0.8)


func release() -> void:
	_arena = null
	_p1 = null
	_p2 = null
	_broom = null


func _bind_vfx(vfx: Node) -> Node:
	if vfx == null:
		return null
	for wizard: CharacterBody3D in [_p1, _p2]:
		if wizard == null:
			continue
		vfx.call(&"bind_wizard", wizard)
	vfx.call(&"bind_arena", _arena)
	vfx.call(&"bind_broom", _broom)
	var camera: Camera3D = _p1.get_node_or_null(^"CameraRig/SpringArm3D/Camera3D") as Camera3D
	return vfx.call(&"bind_camera", camera) as Node if camera != null else null


func _bind_p2_verbs(audio: AudioManagerNode, vfx: Node) -> void:
	var arbiter: Node = _p2.get_node_or_null(^"InteractionArbiter") if _p2 != null else null
	if arbiter != null:
		arbiter.bell_rung.connect(func(pitch: float) -> void:
			audio.play_at(&"bell", _broom.global_position, 1.0, pitch)
			if vfx != null:
				vfx.call(&"play_ring_glow_at", _broom.global_position + Vector3(0.0, 0.7, 0.0), 0.7))
		arbiter.assist_given.connect(show_help)
	var cargo: Node = _broom.get_node_or_null(^"BroomCargo")
	if cargo != null:
		cargo.connect(&"cargo_deposited", func(_b: RigidBody3D, _kg: float) -> void:
			audio.play_at(&"land", _broom.global_position, 0.7, 0.8))
		cargo.connect(&"cargo_retrieved", func(_b: RigidBody3D, _kg: float) -> void:
			audio.play_at(&"grab", _broom.global_position, 0.9, 1.2))


func _bind_objective(audio: AudioManagerNode) -> void:
	var director: Node = _arena.get_node_or_null(^"ObjectiveDirector")
	if director == null:
		return
	director.connect(&"objective_started", func() -> void:
		_objective_just_finished = false
		_last_score = int(director.call(&"get_score"))
		audio.play_ui(&"ui_confirm", 0.9, 1.15))
	director.connect(&"objective_finished", func(_final: int) -> void:
		_objective_just_finished = true
		audio.play_at(&"ring_success", _broom.global_position, 1.0, 0.8))
	director.connect(&"objective_time_up", func() -> void:
		audio.play_ui(&"ui_denied", 0.9, 0.85))
	director.connect(&"score_changed", func(score: int) -> void:
		var delta: int = score - _last_score
		_last_score = score
		if delta == 0 or _objective_just_finished:
			return
		if delta > 0:
			audio.play_ui(&"ui_confirm", 0.55, 1.3)
		else:
			audio.play_ui(&"ui_denied", 0.7, 0.9))
