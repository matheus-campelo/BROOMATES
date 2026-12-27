class_name GreyboxArena
extends Node3D
## Arena greybox do M0: spawns olhando p/ a vassoura, aneis, abismo com retorno seguro, rede
## fora dos limites, prompts contextuais (ArenaPrompts) e fiacao do juice (Audio/Vfx/HUD de
## voo). P1 e P2 sao o mesmo WizardPlayer (perfil local 0/1, camera compartilhada do P1): nao
## ha driver do P2 na arena. Retornos adiados (call_deferred).
signal ring_passed(ring_index: int, body: Node3D)
## A body is somewhere else at once, and why: only FELL is for the eyes and ears.
signal body_placed(body: Node3D, point: Vector3, reason: Move)
## The one thing that does not come back by itself: GrimoireSync floats it for a rescue.
signal grimoire_fell
## The number travels between computers (BodySnapshot): new reasons go at the end.
enum Move { FELL, SWAPPED, LAID_OUT, RESCUED, CORRECTED }
const PLAYER_LAYER_BIT: int = 2
const BROOM_LAYER_BIT: int = 4
const KILL_Y: float = -10.0
const RING_PULSE_SCALE: float = 1.18
const RING_PULSE_SEC: float = 0.35
## Frozen, they are in somebody's hands or in the basket, and fall with those.
const LOOSE_GROUPS: Array[StringName] = [&"broom", &"grabbable", &"detached_cosmetic"]
var _passed_rings: Dictionary = {}
var _return_queued: Dictionary = {}
var _p1: CharacterBody3D = null
var _p2: CharacterBody3D = null
var _broom: Node3D = null
## BroomSync puts the ones of an online arena here.
var prompts: ArenaPrompts = ArenaPrompts.new()
## Set by RescueSync, which brings back whoever falls instead of the arena.
var rescues_wizards: bool = false
var _juice_bound: bool = false
var _last_score: int = 0
var _objective_just_finished: bool = false
## Whatever leaves this comes back: the yard and 8 m around it, or a whole trip (Expedition).
var reach: AABB = AABB(Vector3(-28.0, KILL_Y, -28.0), Vector3(56.0, 500.0, 56.0))
## One per player of the scene: two in training, four online.
var _spawns: Array[Node] = []
var _broom_spawn: Marker3D = null
var _prop_return: Marker3D = null
@onready var _abyss_zone: Area3D = $Abyss/AbyssReturnZone
@onready var _rings_root: Node3D = $TestRings
func _ready() -> void:
	process_physics_priority = 11  # prompts apos magos/assentos
	return_to($SpawnPoints)
	_abyss_zone.body_entered.connect(_on_abyss_body_entered)
	var rings: Array[Node] = _rings_root.get_children()
	for index: int in rings.size():
		var ring: Area3D = rings[index] as Area3D
		if ring != null: ring.body_entered.connect(_on_ring_body_entered.bind(index))
	var world: Node = get_parent()
	if world != null:
		_p1 = world.get_node_or_null(^"WizardPlayer") as CharacterBody3D
		_p2 = world.get_node_or_null(^"WizardPlayerP2") as CharacterBody3D
		_broom = world.get_node_or_null(^"Broom") as Node3D
	_face_spawns.call_deferred()
	_bind_juice.call_deferred()
	MeshMerge.merge(self, [], 0.0, Broom.MESH_TRIANGLES)

func _face_spawns() -> void:
	if _p1 != null: _face_toward(_p1, _broom_spawn.global_position)
	if _p2 != null: _face_toward(_p2, _broom_spawn.global_position)
	prompts.setup(_p1, _p2, _broom)

func _physics_process(_delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.has_method(&"is_seated") and bool(node.call(&"is_seated")):
			continue  # sentado: quem retorna e a vassoura c/ a tripulacao
		var body: Node3D = node as Node3D
		if body != null and not is_position_inside_bounds(body.global_position):
			queue_return(body)
	for group: StringName in LOOSE_GROUPS:
		for node: Node in get_tree().get_nodes_in_group(group):
			var loose: RigidBody3D = node as RigidBody3D
			if loose != null and not loose.freeze and not is_position_inside_bounds(loose.global_position):
				queue_return(loose)
	prompts.update_prompts()
## From now on, everything that leaves the reach comes back to these points.
func return_to(points: Node3D) -> void:
	_spawns = points.find_children("SpawnPointP*", "Marker3D", false)
	_broom_spawn = points.get_node(^"BroomSpawnPoint")
	_prop_return = points.get_node(^"PropReturnPoint")
func get_spawn_point(player_index: int) -> Vector3: return (_spawns[player_index] as Marker3D).global_position
func get_broom_spawn_point() -> Vector3: return _broom_spawn.global_position
func get_prop_return_point() -> Vector3: return _prop_return.global_position
func get_ring_count() -> int: return _rings_root.get_child_count()
func get_passed_ring_count() -> int: return _passed_rings.size()
## Nova corrida do objetivo (ObjectiveDirector.reset_run).
func reset_rings() -> void: _passed_rings.clear()
## Coseno olhar inicial (camera yaw 0 = -Z) x direcao da vassoura; >0,9
## prova spawn olhando p/ ela, nao de costas (assert de onboarding).
func get_spawn_facing_dot(player_index: int) -> float:
	var to_broom: Vector3 = _broom_spawn.global_position - get_spawn_point(player_index)
	to_broom.y = 0.0
	return Vector3.FORWARD.dot(to_broom.normalized()) if to_broom.length() > 0.01 else 0.0
## On foot there, a wizard is falling: no island has ground that far below its spawns.
func is_in_abyss(position: Vector3) -> bool: return position.y < get_spawn_point(0).y - 1.0
func is_position_inside_bounds(position: Vector3) -> bool: return reach.has_point(position)
func queue_return(body: Node3D) -> void:
	if body == null or _return_queued.has(body.get_instance_id()): return
	# Online the host returns everything it moves, a guest's own wizard included.
	if not (body is DetachedProp or multiplayer.is_server()): return
	if rescues_wizards and body is CharacterBody3D: return
	_return_queued[body.get_instance_id()] = true
	_apply_return.call_deferred(body)
func _face_toward(body: Node3D, target: Vector3) -> void:
	var visual: Node3D = body.get_node_or_null(^"VisualRoot") as Node3D
	var to_target: Vector3 = target - body.global_position
	if visual != null and Vector2(to_target.x, to_target.z).length() > 0.01:
		visual.rotation.y = atan2(-to_target.x, -to_target.z)
func _on_abyss_body_entered(body: Node3D) -> void:
	if not (body is RigidBody3D and (body as RigidBody3D).freeze): queue_return(body)
func _on_ring_body_entered(body: Node3D, ring_index: int) -> void:
	var collision_body: CollisionObject3D = body as CollisionObject3D
	if collision_body == null or collision_body.collision_layer & (PLAYER_LAYER_BIT | BROOM_LAYER_BIT) == 0: return
	_passed_rings[ring_index] = true
	_pulse_ring(ring_index)
	ring_passed.emit(ring_index, body)
func _pulse_ring(ring_index: int) -> void:
	var ring: Area3D = _rings_root.get_child(ring_index) as Area3D
	var mesh: MeshInstance3D = ring.get_node_or_null(^"MeshInstance3D") as MeshInstance3D if ring != null else null
	if mesh == null: return
	var tween: Tween = create_tween()
	tween.tween_property(mesh, ^"scale", Vector3.ONE * RING_PULSE_SCALE, RING_PULSE_SEC * 0.5)
	tween.tween_property(mesh, ^"scale", Vector3.ONE, RING_PULSE_SEC * 0.5)
func _apply_return(body: Node3D) -> void:
	_return_queued.erase(body.get_instance_id())
	if not is_instance_valid(body): return
	if body is CharacterBody3D:
		return_wizard(body as CharacterBody3D, Move.FELL)
	elif body.is_in_group(&"grimoire"):
		grimoire_fell.emit()
	elif body is RigidBody3D:
		place(body as RigidBody3D, _broom_spawn.global_position if body.is_in_group(&"broom")
				else _prop_return.global_position, Move.FELL)
## To the nearest start that nobody stands on.
func return_wizard(wizard: CharacterBody3D, reason: Move) -> void:
	var target: Vector3 = _nearest_spawn(wizard.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var other: Node3D = node as Node3D
		if other != null and other != wizard and other.global_position.distance_to(target) < 1.2:
			target += Vector3(1.1, 0.0, 0.0)
	place(wizard, target, reason)
## A wizard ends up facing the broom; a rigid body stands still there, turned as `turn` says.
func place(body: PhysicsBody3D, target: Vector3, reason: Move,
		turn: Basis = _broom_spawn.global_basis) -> void:
	if body is CharacterBody3D:
		BodyJump.to(body as CharacterBody3D, target)
		_face_toward(body, _broom_spawn.global_position)
	else:
		BodyJump.still(body as RigidBody3D, target, turn)
	body_placed.emit(body, target, reason)
func _nearest_spawn(from_position: Vector3) -> Vector3:
	var nearest: Vector3 = get_spawn_point(0)
	for spawn: Marker3D in _spawns:
		if from_position.distance_to(spawn.global_position) < from_position.distance_to(nearest):
			nearest = spawn.global_position
	return nearest
## Juice: liga AudioDirector + VfxDirector + HUD de voo. Audio via
## bind_world (P1+P2); VFX por mago P1+P2 (camera/juice so no P1, dono
## unico e o rig); turbo/speedlines/impacto o VfxDirector resolve por
## velocidade/sinal; negacao -> shake minimo; HUD semeado dos getters.
func _bind_juice() -> void:
	if _juice_bound: return
	_juice_bound = true
	var world: Node = get_parent()
	if world == null or _p1 == null: return
	(world.get_node(^"AudioDirector") as AudioDirector).bind_world(world)
	var audio: AudioManagerNode = get_node(^"/root/AudioManager")
	_bind_objective(audio)
	var vfx: Node = world.get_node_or_null(^"VfxDirector")
	var juice: Node = null
	if vfx != null:
		for wizard: CharacterBody3D in [_p1, _p2]:  # paridade P2 no VFX
			if wizard == null: continue
			vfx.call(&"bind_wizard", wizard)
		vfx.call(&"bind_arena", self)
		vfx.call(&"bind_broom", _broom)
		var camera: Camera3D = _p1.get_node_or_null(^"CameraRig/SpringArm3D/Camera3D") as Camera3D
		if camera != null: juice = vfx.call(&"bind_camera", camera) as Node
	var hud: Node = _p1.get_node_or_null(^"PlayerHud")
	if hud == null or _broom == null: return
	_broom.connect(&"turbo_state_changed", Callable(hud, &"on_turbo_state_changed"))
	_broom.connect(&"landing_state_changed", Callable(hud, &"on_landing_state_changed"))
	for wizard: CharacterBody3D in [_p1, _p2]:
		var seat: Node = wizard.get_node_or_null(^"SeatController") if wizard != null else null
		if seat == null: continue
		for denied: StringName in [&"board_denied", &"disembark_denied"]:
			if seat.has_signal(denied):
				seat.connect(denied, Callable(hud, &"on_board_denied"))
				if juice != null:
					seat.connect(denied, func(_reason: StringName) -> void: juice.call(&"add_shake", 0.12))
	var shield: BroomShield = _broom.get_node_or_null(^"BroomShield") as BroomShield
	if shield != null and vfx != null:
		shield.blocked.connect(func(speed: float) -> void:
			vfx.call(&"play_ring_glow_at", shield.global_position, 1.4)
			vfx.call(&"feel_hit", speed * 0.4, shield.global_position))
	if vfx != null: BroomToolEffects.bind(_broom as Broom, vfx as VfxDirector)
	_bind_p2_verbs(audio, vfx)
	hud.call(&"on_turbo_state_changed", float(_broom.call(&"get_turbo_charge")),
			bool(_broom.call(&"is_turbo_active")), bool(_broom.call(&"is_turbo_overheated")))
	hud.call(&"on_landing_state_changed", int(_broom.call(&"get_landing_state")))

## Verbos do P2: campainha/ajuda do arbitro dele e cesto viram som/VFX
## pelos diretores existentes — hooks, sem gameplay novo aqui.
func _bind_p2_verbs(audio: AudioManagerNode, vfx: Node) -> void:
	var arbiter: Node = _p2.get_node_or_null(^"InteractionArbiter") if _p2 != null else null
	if arbiter != null:
		arbiter.bell_rung.connect(func(pitch: float) -> void:
			audio.play_at(&"bell", _broom.global_position, 1.0, pitch)
			if vfx != null: vfx.call(&"play_ring_glow_at", _broom.global_position + Vector3(0.0, 0.7, 0.0), 0.7))
		arbiter.assist_given.connect(show_help)
	var cargo: Node = _broom.get_node_or_null(^"BroomCargo")
	if cargo != null:
		cargo.connect(&"cargo_deposited", func(_b: RigidBody3D, _kg: float) -> void:
			audio.play_at(&"land", _broom.global_position, 0.7, 0.8))
		cargo.connect(&"cargo_retrieved", func(_b: RigidBody3D, _kg: float) -> void:
			audio.play_at(&"grab", _broom.global_position, 0.9, 1.2))

func show_help(friend: CharacterBody3D) -> void:
	(get_node(^"/root/AudioManager") as AudioManagerNode).play_at(&"grab", friend.global_position, 1.0, 1.4)
	(get_node(^"../VfxDirector") as VfxDirector).play_dust_at(friend.global_position, 0.8)

## Objetivo -> juice: os 4 sinais do ObjectiveDirector ganham ouvinte
## (antes 0). So SFX existentes do banco (ui_confirm/ui_denied/
## ring_success); HUD nao tem toast generico de pontos (so o de
## negacao de embarque), entao delta de score vira SFX de UI, nao toast.
func _bind_objective(audio: AudioManagerNode) -> void:
	var director: Node = get_node_or_null(^"ObjectiveDirector")
	if director == null: return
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
		if delta == 0 or _objective_just_finished: return
		if delta > 0:
			audio.play_ui(&"ui_confirm", 0.55, 1.3)
		else:
			audio.play_ui(&"ui_denied", 0.7, 0.9))
