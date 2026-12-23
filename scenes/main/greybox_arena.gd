class_name GreyboxArena
extends Node3D
## Arena greybox integrada do M0 (M0.4): spawns locais, anéis de teste,
## abismo com retorno seguro e rede de segurança fora dos limites.
##
## Árvore esperada (declarada no PR do M0.4, ver docs/CONTRACTS.md §12):
##   GreyboxArena (Node3D, este script)
##   ├── SpawnPoints/SpawnPointP1, SpawnPointP2 (Marker3D)
##   ├── SpawnPoints/BroomSpawnPoint, PropReturnPoint (Marker3D)
##   ├── LandingPad, PerimeterWalls/*, Obstacles/* (StaticBody3D)
##   ├── TestRings/TestRing1..3 (Area3D, layer 7, detecta player+broom)
##   └── Abyss/AbyssReturnZone (Area3D, layer 7), AbyssPitFloor, AbyssRim*
##
## A vassoura em si é o M0.3: aqui só existe o espaço (pad de pouso,
## anéis, obstáculos e retorno do abismo) para ela integrar depois.
## Retornos são adiados (call_deferred) para não teleportar corpos
## durante o flush de física do sinal body_entered.

signal ring_passed(ring_index: int, body: Node3D)
signal body_returned(body: Node3D, return_point: Vector3)

const PLAYER_LAYER_BIT: int = 2
const BROOM_LAYER_BIT: int = 4
const ARENA_HALF_EXTENT: float = 20.0
const OUT_OF_BOUNDS_MARGIN: float = 8.0
const KILL_Y: float = -10.0
const RING_PULSE_SCALE: float = 1.18
const RING_PULSE_SEC: float = 0.35

var _passed_rings: Dictionary = {}
var _return_queued: Dictionary = {}

@onready var _spawn_p1: Marker3D = $SpawnPoints/SpawnPointP1
@onready var _spawn_p2: Marker3D = $SpawnPoints/SpawnPointP2
@onready var _broom_spawn: Marker3D = $SpawnPoints/BroomSpawnPoint
@onready var _prop_return: Marker3D = $SpawnPoints/PropReturnPoint
@onready var _abyss_zone: Area3D = $Abyss/AbyssReturnZone
@onready var _rings_root: Node3D = $TestRings


func _ready() -> void:
	_abyss_zone.body_entered.connect(_on_abyss_body_entered)
	var rings: Array[Node] = _rings_root.get_children()
	for index: int in rings.size():
		var ring: Area3D = rings[index] as Area3D
		if ring != null:
			ring.body_entered.connect(_on_ring_body_entered.bind(index))


func _physics_process(_delta: float) -> void:
	# Rede de segurança: nenhum mago fica caindo no vazio fora da arena,
	# mesmo se escapar por cima do muro perimetral voando (M0.3).
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		# Sentado (M0.3), quem retorna e a vassoura com a tripulacao travada;
		# teleportar so o mago o jogaria de volta ao assento em queda (loop).
		if node.has_method(&"is_seated") and bool(node.call(&"is_seated")):
			continue
		var body: Node3D = node as Node3D
		if body != null and not is_position_inside_bounds(body.global_position):
			queue_return(body)
	# A vassoura tambem: escapar por cima do muro nao pode cair p/ sempre
	# com a tripulacao (retorna ao pad, ver _apply_return).
	for node: Node in get_tree().get_nodes_in_group(&"broom"):
		var broom_body: Node3D = node as Node3D
		if broom_body != null and not is_position_inside_bounds(broom_body.global_position):
			queue_return(broom_body)


func get_spawn_point(player_index: int) -> Vector3:
	return _spawn_p2.global_position if player_index == 1 else _spawn_p1.global_position


func get_broom_spawn_point() -> Vector3:
	return _broom_spawn.global_position


func get_prop_return_point() -> Vector3:
	return _prop_return.global_position


func get_ring_count() -> int:
	return _rings_root.get_child_count()


func get_passed_ring_count() -> int:
	return _passed_rings.size()


func is_position_inside_bounds(position: Vector3) -> bool:
	var limit: float = ARENA_HALF_EXTENT + OUT_OF_BOUNDS_MARGIN
	return (
		position.y >= KILL_Y
		and absf(position.x) <= limit
		and absf(position.z) <= limit
	)


func queue_return(body: Node3D) -> void:
	if body == null or _return_queued.has(body.get_instance_id()):
		return
	_return_queued[body.get_instance_id()] = true
	_apply_return.call_deferred(body)


func _on_abyss_body_entered(body: Node3D) -> void:
	queue_return(body)


func _on_ring_body_entered(body: Node3D, ring_index: int) -> void:
	var collision_body: CollisionObject3D = body as CollisionObject3D
	if collision_body == null:
		return
	var relevant: int = PLAYER_LAYER_BIT | BROOM_LAYER_BIT
	if collision_body.collision_layer & relevant == 0:
		return
	_passed_rings[ring_index] = true
	_pulse_ring(ring_index)
	ring_passed.emit(ring_index, body)


func _pulse_ring(ring_index: int) -> void:
	var ring: Area3D = _rings_root.get_child(ring_index) as Area3D
	if ring == null:
		return
	var mesh: MeshInstance3D = ring.get_node_or_null(^"MeshInstance3D") as MeshInstance3D
	if mesh == null:
		return
	var tween: Tween = create_tween()
	tween.tween_property(mesh, ^"scale", Vector3.ONE * RING_PULSE_SCALE, RING_PULSE_SEC * 0.5)
	tween.tween_property(mesh, ^"scale", Vector3.ONE, RING_PULSE_SEC * 0.5)


func _apply_return(body: Node3D) -> void:
	_return_queued.erase(body.get_instance_id())
	if not is_instance_valid(body):
		return
	var character: CharacterBody3D = body as CharacterBody3D
	if character != null:
		var target: Vector3 = _nearest_spawn(character.global_position)
		# Spawn ocupado (ex.: P2 parado nele): desloca p/ nao lancar o mago
		# na depenetração das capsulas sobrepostas.
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			var other: Node3D = node as Node3D
			if other != null and other != character and other.global_position.distance_to(target) < 1.2:
				target += Vector3(1.1, 0.0, 0.0)
		character.global_position = target
		character.velocity = Vector3.ZERO
		body_returned.emit(body, target)
		return
	var rigid: RigidBody3D = body as RigidBody3D
	if rigid != null:
		# Vassoura volta ao pad (tripulacao segue nos assentos); props, a borda.
		var target: Vector3 = _broom_spawn.global_position if rigid.is_in_group(&"broom") else _prop_return.global_position
		var was_frozen: bool = rigid.freeze
		rigid.freeze = true
		rigid.global_position = target
		rigid.linear_velocity = Vector3.ZERO
		rigid.angular_velocity = Vector3.ZERO
		rigid.freeze = was_frozen
		rigid.sleeping = false
		body_returned.emit(body, target)


func _nearest_spawn(from_position: Vector3) -> Vector3:
	var p1: Vector3 = _spawn_p1.global_position
	var p2: Vector3 = _spawn_p2.global_position
	return p2 if from_position.distance_squared_to(p2) < from_position.distance_squared_to(p1) else p1
