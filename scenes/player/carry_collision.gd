class_name CarryCollision
extends RefCounted
## Geometria anti-teleporte do carry (extraido de PlayerHands pelo teto de
## linhas): alvo clampado por raycast peito->hold, movimento do item com
## sweep da shape real (cast_motion) + um slide, e LOS do grab. Item nunca
## atravessa world_static, interactable, carry_block ou carry_under (CONTRACTS §1).

## world_static + interactable. Not the broom: its hull is lower than the chest, so the ray
## lands on top of it, and read as a wall that pulls the item into the wizard's body.
const WORLD_MASK: int = 1 | 128
const WALL_MARGIN: float = 0.035
## carry_block: what only a carried item meets and goes over, the seats, seat signs, winch,
## horn and raised shield of the broom.
const CARRY_BLOCK_MASK: int = 1 << 12
## carry_under: what only a carried item meets and goes under, the boards of the arena signs,
## which are too tall to lift anything over.
const CARRY_UNDER_MASK: int = 1 << 13
## What the item is swept against. Not the wall ray: these are passed, not backed off from.
const SWEEP_MASK: int = WORLD_MASK | CARRY_BLOCK_MASK | CARRY_UNDER_MASK
## How high over the chest the broom's shield reaches, the tallest that an item rises over.
const BLOCKS_OVER_CHEST_M: float = 1.25
## From the chest of a wizard down to their feet.
const CHEST_HEIGHT: float = 1.0
## Taken for a body without a collision shape.
const NO_SHAPE: AABB = AABB(Vector3(-0.15, -0.15, -0.15), Vector3(0.3, 0.3, 0.3))

var _carrier: CollisionObject3D = null
var _held: RigidBody3D = null
var _held_aabb: AABB = NO_SHAPE


func setup(carrier: CollisionObject3D) -> void:
	_carrier = carrier


## In the hands it is a body that nothing moves, so the broom must not feel it: it would hold
## a friend's take-off down.
func set_held(body: RigidBody3D) -> void:
	for node: Node in _carrier.get_tree().get_nodes_in_group(&"broom"):
		var broom: PhysicsBody3D = node as PhysicsBody3D
		if is_instance_valid(_held):
			broom.remove_collision_exception_with(_held)
		if body != null:
			broom.add_collision_exception_with(body)
	_held = body
	if body != null:
		_held_aabb = bounds_of(body)


## HoldPoint nunca alem de parede: recua pela extensao do item.
func clamp_target(chest: Vector3, desired: Vector3) -> Vector3:
	var to_desired: Vector3 = desired - chest
	var dist: float = to_desired.length()
	if dist < 0.001 or _held == null:
		return desired
	var dir: Vector3 = to_desired / dist
	# Raio bem alem do alvo: parede obliqua a menos de uma extensao (na
	# normal) do alvo tambem clampaa; o clamp por plano limita t ao alvo.
	# Never down: there it would meet low furniture, which is no wall. lift_over() has that.
	var ahead: Vector3 = Vector3(dir.x, maxf(dir.y, 0.0), dir.z).normalized()
	var hit: Dictionary = _raycast(chest, chest + ahead * (dist + 1.2), WORLD_MASK)
	if hit.is_empty():
		return desired
	var hit_pos: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	# Centro a pelo menos uma extensao (na normal da parede) do plano:
	# extensao ao longo do raio nao basta girando diagonal encostado.
	var denom: float = -dir.dot(normal)
	if denom <= 0.001:
		return desired
	var plane_gap: float = (chest - hit_pos).dot(normal) \
		- _clearance_along(normal) - WALL_MARGIN
	return chest + dir * clampf(plane_gap / denom, 0.0, dist)


## How far up the item goes to be over what is lower than the chest, or over a part of the
## broom, and not in it. A cast passes by what the item is in where it starts: what is taller
## stops it in sweep().
func lift_over(chest: Vector3, target: Vector3) -> float:
	return maxf(_lift_onto(chest.y, target, WORLD_MASK), lift_over_blocks(chest, target))


func lift_over_blocks(chest: Vector3, target: Vector3) -> float:
	return _lift_onto(chest.y + BLOCKS_OVER_CHEST_M, target, CARRY_BLOCK_MASK)


## How far down the item goes to be under a board, and not in it: cast up from where it would
## rest at the feet. Never down into what is there, such as a ledge: the board stops it then.
func duck_under(chest: Vector3, target: Vector3) -> float:
	var rise_m: float = target.y - (chest.y - CHEST_HEIGHT + _clearance_along(Vector3.UP))
	if rise_m <= 0.0:
		return 0.0
	var safe: float = _cast_safe_fraction(
		target + Vector3.DOWN * rise_m, Vector3.UP * rise_m, CARRY_UNDER_MASK)
	if safe >= 1.0:
		return 0.0
	var drop_m: float = rise_m * (1.0 - safe) + WALL_MARGIN
	return 0.0 if _lift_onto(chest.y, target + Vector3.DOWN * drop_m, WORLD_MASK) > 0.0 else drop_m


func _lift_onto(from_y: float, target: Vector3, mask: int) -> float:
	var fall_m: float = from_y + _clearance_along(Vector3.UP) - target.y
	if fall_m <= 0.0:
		return 0.0
	var safe: float = _cast_safe_fraction(
		target + Vector3.UP * fall_m, Vector3.DOWN * fall_m, mask)
	return fall_m * (1.0 - safe) + WALL_MARGIN if safe < 1.0 else 0.0


## Movimento do item com sweep + um slide ao longo da normal de contato.
func sweep(from_pos: Vector3, to_pos: Vector3) -> Vector3:
	var motion: Vector3 = to_pos - from_pos
	if motion.length_squared() < 0.0000001 or _held == null:
		return to_pos
	var safe: float = _cast_safe_fraction(from_pos, motion)
	if safe >= 1.0:
		return to_pos
	var contact: Vector3 = from_pos + motion * safe
	var remainder: Vector3 = motion * (1.0 - safe)
	var normal: Vector3 = _rest_normal(contact, remainder)
	if normal == Vector3.ZERO:
		normal = _rest_normal(from_pos, Vector3.ZERO)
	if normal == Vector3.ZERO:
		return contact  # sem normal confiavel: para, nunca atravessa
	if safe <= 0.001:
		# Ja encostado/penetrando: libera sair e deslizar, bloqueia entrar.
		return from_pos + motion - normal * minf(motion.dot(normal), 0.0)
	if remainder.dot(normal) >= 0.0:
		return contact + remainder * _cast_safe_fraction(contact, remainder)
	var slide: Vector3 = remainder - normal * remainder.dot(normal)
	if slide.length_squared() < 0.0000001:
		return contact
	return contact + slide * _cast_safe_fraction(contact, slide)


## Parede entre o peito e o centro do alvo bloqueia o grab (sem agarrar
## atraves de parede); tolerancia cobre alvo encostado na parede do lado certo.
func has_line_of_sight(chest: Vector3, target_pos: Vector3) -> bool:
	var hit: Dictionary = _raycast(chest, target_pos, WORLD_MASK)
	if hit.is_empty():
		return true
	var hit_pos: Vector3 = hit["position"]
	return chest.distance_to(hit_pos) >= chest.distance_to(target_pos) - 0.08


func _space() -> PhysicsDirectSpaceState3D:
	var anchor: Node3D = _held if _held != null else _carrier
	return anchor.get_world_3d().direct_space_state


func _exclude_rids() -> Array[RID]:
	var rids: Array[RID] = []
	if _held != null and is_instance_valid(_held):
		rids.append(_held.get_rid())
	if _carrier != null:
		rids.append(_carrier.get_rid())
	return rids


func _raycast(from_pos: Vector3, to_pos: Vector3, mask: int) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from_pos, to_pos, mask, _exclude_rids())
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return _space().intersect_ray(query)


func _held_shapes() -> Array[CollisionShape3D]:
	var shapes: Array[CollisionShape3D] = []
	for child: Node in _held.get_children():
		var shape_node: CollisionShape3D = child as CollisionShape3D
		if shape_node != null and shape_node.shape != null and not shape_node.disabled:
			shapes.append(shape_node)
	return shapes


func _shape_params(shape_node: CollisionShape3D, at_pos: Vector3,
		motion: Vector3, mask: int = SWEEP_MASK) -> PhysicsShapeQueryParameters3D:
	var params: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	params.shape = shape_node.shape
	params.transform = Transform3D(shape_node.global_basis,
		shape_node.global_position + (at_pos - _held.global_position))
	params.motion = motion
	params.collision_mask = mask
	params.exclude = _exclude_rids()
	params.collide_with_areas = false
	params.collide_with_bodies = true
	return params


func _cast_safe_fraction(at_pos: Vector3, motion: Vector3, mask: int = SWEEP_MASK) -> float:
	var safe: float = 1.0
	for shape_node: CollisionShape3D in _held_shapes():
		var fractions: PackedFloat32Array = _space().cast_motion(
			_shape_params(shape_node, at_pos, motion, mask))
		if fractions.size() >= 1:
			safe = minf(safe, fractions[0])
	return safe


func _rest_normal(at_pos: Vector3, motion: Vector3) -> Vector3:
	var shapes: Array[CollisionShape3D] = _held_shapes()
	if shapes.is_empty():
		return Vector3.ZERO
	var rest: Dictionary = _space().get_rest_info(_shape_params(shapes[0], at_pos, motion))
	if rest.is_empty():
		return Vector3.ZERO
	var normal: Vector3 = rest["normal"]
	return normal


## Extensao do item (AABB local) ao longo de uma direcao global.
func _clearance_along(dir: Vector3) -> float:
	var basis: Basis = _held.global_basis.orthonormalized()
	var half: Vector3 = _held_aabb.size * 0.5
	return absf(basis.x.dot(dir)) * half.x + absf(basis.y.dot(dir)) * half.y \
		+ absf(basis.z.dot(dir)) * half.z


## What the collision shapes of a body take up, in its own space.
static func bounds_of(body: RigidBody3D) -> AABB:
	var result: AABB = AABB()
	var first: bool = true
	for child: Node in body.get_children():
		var shape_node: CollisionShape3D = child as CollisionShape3D
		if shape_node == null or shape_node.shape == null:
			continue
		var local: AABB = shape_node.transform * shape_node.shape.get_debug_mesh().get_aabb()
		result = local if first else result.merge(local)
		first = false
	return result if not first else NO_SHAPE
