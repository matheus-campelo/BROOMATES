class_name GrabTargeting
extends RefCounted
## Busca de alvo das maos (extraido de player_hands.gd pelo teto de
## linhas): cosmetico solto recolhivel e item grabbable mais perto no
## GrabArea, exigindo linha de visao do peito (sem grab atraves de
## parede) e frente do torso p/ item. As maos decidem o verbo; aqui
## so se responde "o que esta ao alcance".

var _owner: Node3D = null
var _grab_area: Area3D = null
var _collision: CarryCollision = null
var _can_reattach_cb: Callable = Callable()


func setup(owner: Node3D, grab_area: Area3D, collision: CarryCollision,
		can_reattach_slot: Callable) -> void:
	_owner = owner
	_grab_area = grab_area
	_collision = collision
	_can_reattach_cb = can_reattach_slot


## A loose one, or the free end of a heavy one that somebody carries alone.
static func can_be_taken(body: RigidBody3D) -> bool:
	if body.is_in_group(&"grabbable"):
		return true
	var carrier: CarryHands = CarryHands.on(body) if bool(body.get_meta(&"heavy", false)) else null
	return carrier != null and not carrier.is_shared()


func closest_cosmetic(chest_position: Vector3) -> DetachedProp:
	var best: DetachedProp = null
	var best_dist_sq: float = INF
	for body: Node3D in _grab_area.get_overlapping_bodies():
		var prop: DetachedProp = body as DetachedProp
		if prop == null or not prop.can_be_collected():
			continue
		if _can_reattach_cb.is_valid() and not bool(_can_reattach_cb.call(prop.slot)):
			continue
		if not _collision.has_line_of_sight(chest_position, prop.global_position):
			continue
		var dist_sq: float = _owner.global_position.distance_squared_to(prop.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = prop
	return best


func closest_grabbable(chest_position: Vector3) -> RigidBody3D:
	var best: RigidBody3D = null
	var best_dist_sq: float = INF
	var forward: Vector3 = -_owner.global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	for body: Node3D in _grab_area.get_overlapping_bodies():
		var rb: RigidBody3D = body as RigidBody3D
		if rb == null or not can_be_taken(rb):
			continue
		var to_item: Vector3 = rb.global_position - _owner.global_position
		to_item.y = 0.0
		if to_item.length() > 0.01 and forward.dot(to_item.normalized()) < -0.05:
			continue  # atras do torso nao agarra: contexto e a frente
		if not _collision.has_line_of_sight(chest_position, rb.global_position):
			continue
		var dist_sq: float = _owner.global_position.distance_squared_to(rb.global_position)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best = rb
	return best
