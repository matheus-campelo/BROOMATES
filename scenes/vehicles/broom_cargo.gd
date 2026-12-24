class_name BroomCargo
extends Node3D
## Cesto da vassoura em jogo (Onda 3): caixa depositada vira carga real —
## soma kg via Broom.set_cargo(kg, lateral_m), trava no CargoAnchor e
## entorta a vassoura para o lado de quem depositou (tilt de carga do
## GDD 3.2). Antes set_cargo so era chamado por teste; agora o loop e:
## segurar caixa perto da vassoura ancorada + verbo de agarrar (E do P1,
## [,] do P2, arbitrado em PlayerHands) guarda no cesto; verbo de tirar
## (F do P1, [,] do P2 sem nada nas maos) devolve a ultima caixa as maos.
##
## kg por massa do corpo: as caixas do greybox tem mass 1.5/8.0 (fisica de
## arremesso), mas na referencia de 200 kg da vassoura isso nao entortaria
## nada; CARGO_KG_PER_MASS traduz p/ peso de loot (leve ~7,5 kg, pesada
## ~40 kg). Slots = BroomData.cargo_slots. Lateral: sinal do lado do
## depositante em relacao ao eixo da vassoura (direita = +), magnitude
## fixa por slot — guardar dos dois lados equilibra o tilt.
##
## Arvore: Broom (RigidBody3D) > BroomCargo (Node3D, este script);
## marcadores Seat1..Seat4/CargoAnchor sao irmaos no broom.tscn.

signal cargo_deposited(body: RigidBody3D, total_kg: float)
signal cargo_retrieved(body: RigidBody3D, total_kg: float)
signal cargo_spilled(body: RigidBody3D)

const CARGO_KG_PER_MASS: float = 5.0
const DEPOSIT_RANGE_M: float = 3.2  # espelha SeatController.BOARD_RANGE_M
const SLOT_LATERAL_M: float = 0.55
const SLOT_OFFSET_X: float = 0.30
const SLOT_STACK_Y: float = 0.42

var _broom: Broom = null
var _bodies: Array[RigidBody3D] = []
var _laterals: Array[float] = []
var _saved_layers: Array[int] = []
var _saved_masks: Array[int] = []
var _spilling: bool = false  # derramando: score/kg ja valem 0


func _ready() -> void:
	_broom = get_parent() as Broom
	process_physics_priority = 2  # depois dos assentos (1), trava no anchor


## Componente de cesto da vassoura ancorada mais perto (null se nenhuma
## no alcance ou cesto cheio): arbitragem unica p/ maos dos dois magos.
static func find_deposit_target(tree: SceneTree,
		from_position: Vector3) -> BroomCargo:
	var best: BroomCargo = null
	var best_dist: float = DEPOSIT_RANGE_M
	for node: Node in tree.get_nodes_in_group(&"broom"):
		var broom: Broom = node as Broom
		if broom == null or not broom.is_anchored():
			continue
		var cargo: BroomCargo = broom.get_node_or_null(^"BroomCargo") as BroomCargo
		if cargo == null or cargo.is_full():
			continue
		var dist: float = from_position.distance_to(broom.global_position)
		if dist < best_dist:
			best = cargo
			best_dist = dist
	return best


## Cesto com caixa p/ tirar perto de quem pede (vassoura ancorada).
static func find_retrieve_target(tree: SceneTree,
		from_position: Vector3) -> BroomCargo:
	var best: BroomCargo = null
	var best_dist: float = DEPOSIT_RANGE_M
	for node: Node in tree.get_nodes_in_group(&"broom"):
		var broom: Broom = node as Broom
		if broom == null or not broom.is_anchored():
			continue
		var cargo: BroomCargo = broom.get_node_or_null(^"BroomCargo") as BroomCargo
		if cargo == null or cargo.get_count() == 0:
			continue
		var dist: float = from_position.distance_to(broom.global_position)
		if dist < best_dist:
			best = cargo
			best_dist = dist
	return best


func get_count() -> int:
	_prune_invalid()
	return _bodies.size()


func is_full() -> bool:
	return get_count() >= _slot_capacity()


## Pontos da carga no cesto (objetivo): pesada vale mais; meta
## score_value do item vence. Derramando (pouso duro) ja vale 0.
func get_score() -> int:
	_prune_invalid()
	if _spilling:
		return 0
	var total: int = 0
	for body: RigidBody3D in _bodies:
		total += int(body.get_meta(&"score_value",
			150 if bool(body.get_meta(&"heavy", false)) else 50))
	return total


## Marca o derrame antes do spill fisico (deferred): objetivo e kg
## param de contar a carga no mesmo tick da pancada.
func begin_spill() -> void:
	_spilling = true
	if _broom != null:
		_broom.set_cargo(0.0, 0.0)


## Pouso duro derrama: caixas voltam ao mundo voando p/ os lados.
func spill_all(base_impulse: Vector3) -> void:
	_prune_invalid()
	var bodies: Array[RigidBody3D] = _bodies.duplicate()
	_bodies.clear()
	_laterals.clear()
	_spilling = false
	for i: int in bodies.size():
		var body: RigidBody3D = bodies[i]
		var side: float = -1.0 if i % 2 == 0 else 1.0
		body.freeze = false
		body.global_position += Vector3.UP * 0.35
		body.linear_velocity = base_impulse + Vector3(side * 2.4, 3.6, side * 1.2)
		body.angular_velocity = Vector3(side * 4.0, 2.0, -side * 3.0)
		cargo_spilled.emit(body)
	_publish()


func get_total_kg() -> float:
	if _spilling:
		return 0.0
	_prune_invalid()
	var total: float = 0.0
	for body: RigidBody3D in _bodies:
		total += body.mass * CARGO_KG_PER_MASS
	return total


## Lateral ponderado pela massa (-1..1): o que set_cargo recebe e o que
## vira tilt. Guardar dos dois lados cancela; mesmo lado soma.
func get_lateral_m() -> float:
	_prune_invalid()
	var total_kg: float = get_total_kg()
	if total_kg <= 0.01:
		return 0.0
	var weighted: float = 0.0
	for i: int in _bodies.size():
		weighted += _bodies[i].mass * CARGO_KG_PER_MASS * _laterals[i]
	return clampf(weighted / total_kg, -1.0, 1.0)


## Guarda a caixa: congela cinematica, trava no slot do lado do
## depositante e publica kg/lateral na vassoura. False se cheio/invalida.
func deposit(body: RigidBody3D, depositor_position: Vector3) -> bool:
	if body == null or not is_instance_valid(body) or is_full() \
			or _bodies.has(body):
		return false
	var side: float = 0.0
	if _broom != null:
		var local: Vector3 = _broom.global_transform.affine_inverse() \
			* depositor_position
		side = signf(local.x) if absf(local.x) > 0.35 else 0.0
	_bodies.append(body)
	_laterals.append(side * SLOT_LATERAL_M)
	_saved_layers.append(body.collision_layer)
	_saved_masks.append(body.collision_mask)
	# Sem colisao enquanto carga: caixa cinematica sobreposta ao casco
	# catapultava a vassoura na decolagem (depenetration do solver).
	body.collision_layer = 0
	body.collision_mask = 0
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	_lock_bodies()
	_publish()
	cargo_deposited.emit(body, get_total_kg())
	return true


## Tira a ultima caixa guardada (LIFO) e a devolve solta p/ as maos
## agarrarem; null se cesto vazio.
func retrieve() -> RigidBody3D:
	_prune_invalid()
	if _bodies.is_empty():
		return null
	var body: RigidBody3D = _bodies.pop_back()
	_laterals.pop_back()
	body.collision_layer = _saved_layers.pop_back()
	body.collision_mask = _saved_masks.pop_back()
	body.freeze = false
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	_publish()
	cargo_retrieved.emit(body, get_total_kg())
	return body


func _physics_process(_delta: float) -> void:
	if not _bodies.is_empty():
		_lock_bodies()


## Caixa guardada acompanha o CargoAnchor (voo incluso), empilhada por
## slot e deslocada p/ o lado do peso — leitura visual do tilt.
func _lock_bodies() -> void:
	if _broom == null:
		return
	var anchor: Marker3D = _broom.get_node_or_null(^"CargoAnchor") as Marker3D
	if anchor == null:
		return
	_prune_invalid()
	for i: int in _bodies.size():
		var offset: Vector3 = Vector3(_laterals[i] * SLOT_OFFSET_X / SLOT_LATERAL_M,
			SLOT_STACK_Y * float(i), 0.0)
		_bodies[i].global_transform = anchor.global_transform \
			* Transform3D(Basis.IDENTITY, offset)


func _publish() -> void:
	if _broom != null:
		_broom.set_cargo(get_total_kg(), get_lateral_m())


func _slot_capacity() -> int:
	if _broom != null and _broom.data != null:
		return maxi(_broom.data.cargo_slots, 0)
	return 2


func _prune_invalid() -> void:
	for i: int in range(_bodies.size() - 1, -1, -1):
		if not is_instance_valid(_bodies[i]):
			_bodies.remove_at(i)
			_laterals.remove_at(i)
			_saved_layers.remove_at(i)
			_saved_masks.remove_at(i)
