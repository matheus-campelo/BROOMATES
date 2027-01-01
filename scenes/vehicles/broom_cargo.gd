class_name BroomCargo
extends Node3D
## What the broom carries (GDD 3.2): each thing that somebody puts in weighs on it and
## leans it to the side it came from, so loading from both sides keeps it level.
## SeatController and PlayerHands say who may; a group's host answers for all (CrateSync).
##
## The grabbable bodies are light, for throwing: at the broom's 200 kg they would lean
## nothing, so CARGO_KG_PER_MASS makes a light one 7.5 kg and a heavy one 40 kg.
##
## Tree: Broom (RigidBody3D) > BroomCargo (Node3D), with the markers Seat1..Seat4 and
##       CargoAnchor beside it in broom.tscn

signal cargo_deposited(body: RigidBody3D, total_kg: float)
signal cargo_retrieved(body: RigidBody3D, total_kg: float)
signal cargo_spilled(body: RigidBody3D)
## The load left its place in the basket, by a knock in flight or a hard landing:
## somebody held it, or it all fell out. Hosts tell guests this one (BroomSync).
signal cargo_slid(held: bool)

const CARGO_KG_PER_MASS: float = 5.0
const SLOT_LATERAL_M: float = 0.55
const SLOT_OFFSET_X: float = 0.30
const SLOT_STACK_Y: float = 0.42
## Up to this many go one on top of the other in the basket.
const PILE_SLOTS: int = 3
## On the deck of the bigger brooms (cargo_cage.tscn), three in a row and two on top, or
## the pile would hide the way from the camera. From the CargoAnchor.
const DECK: Array[Vector3] = [Vector3(0.0, 0.42, 0.6), Vector3(-0.49, 0.42, 0.6),
		Vector3(0.49, 0.42, 0.6), Vector3(-0.25, 0.84, 0.6), Vector3(0.25, 0.84, 0.6)]

var _broom: Broom = null
var _items: Array[CargoItem] = []
var _spilling: bool = false  # derramando: score/kg ja valem 0


func _ready() -> void:
	_broom = get_parent() as Broom
	process_physics_priority = 2  # depois dos assentos (1), trava no anchor


## Componente de cesto da vassoura ancorada mais perto (null se nenhuma
## no alcance ou cesto cheio): arbitragem unica p/ maos dos dois magos.
static func find_deposit_target(tree: SceneTree,
		from_position: Vector3) -> BroomCargo:
	return _nearest(tree, from_position,
			func(cargo: BroomCargo) -> bool: return not cargo.is_full())


## Cesto com caixa p/ tirar perto de quem pede (vassoura ancorada).
static func find_retrieve_target(tree: SceneTree,
		from_position: Vector3) -> BroomCargo:
	return _nearest(tree, from_position,
			func(cargo: BroomCargo) -> bool: return cargo.get_count() > 0)


static func _nearest(tree: SceneTree, from_position: Vector3,
		is_wanted: Callable) -> BroomCargo:
	var best: BroomCargo = null
	var best_dist: float = Reaches.BROOM_M
	for node: Node in tree.get_nodes_in_group(&"broom"):
		var broom: Broom = node as Broom
		if broom == null or not broom.is_anchored():
			continue
		var cargo: BroomCargo = broom.get_node_or_null(^"BroomCargo") as BroomCargo
		if cargo == null or not bool(is_wanted.call(cargo)):
			continue
		var dist: float = from_position.distance_to(broom.global_position)
		if dist < best_dist:
			best = cargo
			best_dist = dist
	return best


## What is in it, from the bottom up.
func get_items() -> Array[CargoItem]:
	_prune_invalid()
	return _items


func holds(body: RigidBody3D) -> bool:
	return get_items().any(func(item: CargoItem) -> bool: return item.body == body)


func get_count() -> int:
	return get_items().size()


func is_full() -> bool:
	return get_count() >= _slot_capacity()


## Pontos da carga no cesto (objetivo). Derramando (pouso duro) ja vale 0.
func get_score() -> int:
	if _spilling:
		return 0
	var total: int = 0
	for item: CargoItem in get_items():
		total += ItemWorth.points_of(item.body)
	return total


## Marca o derrame antes do spill fisico (deferred): objetivo e kg
## param de contar a carga no mesmo tick da pancada.
func begin_spill() -> void:
	_spilling = true
	if _broom != null:
		_broom.set_cargo(0.0, 0.0)


## Pouso duro derrama: caixas voltam ao mundo voando p/ os lados.
func spill_all(base_impulse: Vector3) -> void:
	var fallen: Array[CargoItem] = get_items().duplicate()
	_items.clear()
	_spilling = false
	var side: float = 1.0
	for item: CargoItem in fallen:
		side = -side
		item.fall_out(_broom, base_impulse + Vector3(side * 2.4, 3.6, side * 1.2),
				Vector3(side * 4.0, 2.0, -side * 3.0))
		cargo_spilled.emit(item.body)
	_publish()
	if not fallen.is_empty():
		cargo_slid.emit(false)


## A knock this hard in flight sends the load sliding out of the basket, unless
## somebody who is between seats right then holds on to it.
func slide(speed: float, base_impulse: Vector3) -> void:
	if get_count() == 0 or speed < _broom.data.cargo_spill_speed:
		return
	var is_held: bool = _broom.get_crew().occupants().any(
			func(wizard: Node) -> bool: return SeatController.of(wizard).is_sliding())
	if is_held:
		cargo_slid.emit(true)
	else:
		spill_all(base_impulse)


func get_total_kg() -> float:
	if _spilling:
		return 0.0
	var total: float = 0.0
	for item: CargoItem in get_items():
		total += item.body.mass * CARGO_KG_PER_MASS
	return total


## Lateral ponderado pela massa (-1..1): o que set_cargo recebe e o que
## vira tilt. Guardar dos dois lados cancela; mesmo lado soma.
func get_lateral_m() -> float:
	var total_kg: float = get_total_kg()
	if total_kg <= 0.01:
		return 0.0
	var weighted: float = 0.0
	for item: CargoItem in get_items():
		weighted += item.body.mass * CARGO_KG_PER_MASS * item.lateral_m
	return clampf(weighted / total_kg, -1.0, 1.0)


## Guarda a caixa: congela cinematica, trava no slot do lado do
## depositante e publica kg/lateral na vassoura. False se cheio/invalida.
func deposit(body: RigidBody3D, depositor_position: Vector3) -> bool:
	if body == null or not is_instance_valid(body) or is_full() \
			or holds(body):
		return false
	var side: float = 0.0
	if _broom != null:
		var local: Vector3 = _broom.global_transform.affine_inverse() \
			* depositor_position
		side = signf(local.x) if absf(local.x) > 0.35 else 0.0
	_put_in(body, side * SLOT_LATERAL_M)
	return true


## Tira a ultima caixa guardada (LIFO) e a devolve solta p/ as maos
## agarrarem; null se cesto vazio.
func retrieve() -> RigidBody3D:
	return _take_out(_items.size() - 1) if get_count() > 0 else null


func take(body: RigidBody3D) -> void:
	for index: int in range(get_count() - 1, -1, -1):
		if _items[index].body == body:
			_take_out(index)


## On a guest's computer the host says what is in it.
func show_load(bodies: Array[RigidBody3D], laterals: PackedFloat32Array) -> void:
	for index: int in range(get_count() - 1, -1, -1):
		if not bodies.has(_items[index].body):
			_take_out(index)
	for index: int in bodies.size():
		if not holds(bodies[index]):
			_put_in(bodies[index], laterals[index])


func _put_in(body: RigidBody3D, lateral_m: float) -> void:
	_items.append(CargoItem.new(body, lateral_m))
	_lock_bodies()
	_publish()
	cargo_deposited.emit(body, get_total_kg())


func _take_out(index: int) -> RigidBody3D:
	var item: CargoItem = _items.pop_at(index)
	_publish()
	# In flight there are no hands at the basket: a guest sees it slide out.
	if _broom.is_anchored():
		cargo_retrieved.emit(item.body, get_total_kg())
	return item.release()


func _physics_process(_delta: float) -> void:
	if not _items.is_empty():
		_lock_bodies()


## Caixa guardada acompanha o CargoAnchor (voo incluso), empilhada por
## slot e deslocada p/ o lado do peso — leitura visual do tilt.
func _lock_bodies() -> void:
	if _broom == null:
		return
	var anchor: Marker3D = _broom.get_node_or_null(^"CargoAnchor") as Marker3D
	if anchor == null:
		return
	for i: int in get_count():
		var offset: Vector3 = DECK[i] if _slot_capacity() > PILE_SLOTS else Vector3(
				_items[i].lateral_m * SLOT_OFFSET_X / SLOT_LATERAL_M, SLOT_STACK_Y * i, 0.0)
		_items[i].body.global_transform = anchor.global_transform \
			* Transform3D(Basis.IDENTITY, offset)


func _publish() -> void:
	if _broom != null:
		_broom.set_cargo(get_total_kg(), get_lateral_m())


func _slot_capacity() -> int:
	if _broom != null and _broom.data != null:
		return maxi(_broom.data.cargo_slots, 0)
	return 2


func _prune_invalid() -> void:
	for i: int in range(_items.size() - 1, -1, -1):
		if not is_instance_valid(_items[i].body):
			_items.remove_at(i)
