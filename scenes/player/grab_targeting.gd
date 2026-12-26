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


## Rim/highlight SO no interagivel que as maos tomariam agora
## (ART_DIRECTION secao 1): overlay local ambar pulsando na faixa
## 1.2-1.8 da escada de emissao, nenhum outline global. Quem decide
## o alvo e PlayerHands (precedencia peca/item/vassoura e maos
## ocupadas ja resolvidas la); aqui so se pinta e se restaura o
## overlay anterior ao trocar/soltar. Vassoura nao recebe rim: o
## reticulo ja sinaliza o embarque.
const RIM_COLOR: Color = Color(1.0, 0.72, 0.25)
var _rim_target: Node3D = null
var _rim_meshes: Array[MeshInstance3D] = []
var _rim_previous: Array[Material] = []
var _rim_material: StandardMaterial3D = null


## Chamado todo tick de fisica pelas maos, com o alvo ou null.
func highlight(target: Node3D) -> void:
	if not is_instance_valid(_rim_target):
		_rim_target = null
		_rim_meshes.clear()
		_rim_previous.clear()
	if target != _rim_target:
		_clear_rim()
		if target != null:
			_apply_rim(target)
	if _rim_target == null:
		return
	# Reafirma o overlay: outro jogador pode ter pintado o mesmo item
	# e limpado depois; o rim de quem ainda mira nao some.
	for mesh: MeshInstance3D in _rim_meshes:
		if is_instance_valid(mesh) and mesh.material_overlay != _rim_material:
			mesh.material_overlay = _rim_material
	var pulse: float = 1.5 + 0.3 * sin(float(Time.get_ticks_msec()) / 1000.0 * 6.0)
	_rim_material.emission_energy_multiplier = pulse


func _apply_rim(target: Node3D) -> void:
	if _rim_material == null:
		_rim_material = StandardMaterial3D.new()
		_rim_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rim_material.albedo_color = Color(RIM_COLOR, 0.04)
		_rim_material.roughness = 0.85
		_rim_material.metallic_specular = 0.35
		_rim_material.rim_enabled = true
		_rim_material.rim = 1.0
		_rim_material.rim_tint = 1.0
		_rim_material.emission_enabled = true
		_rim_material.emission = RIM_COLOR
		_rim_material.emission_energy_multiplier = 1.5
	_rim_target = target
	var meshes: Array[Node] = target.find_children("*", "MeshInstance3D", true, false)
	if target is MeshInstance3D:
		meshes.append(target)
	for node: Node in meshes:
		var mesh: MeshInstance3D = node as MeshInstance3D
		_rim_meshes.append(mesh)
		_rim_previous.append(mesh.material_overlay)
		mesh.material_overlay = _rim_material


func _clear_rim() -> void:
	for index: int in _rim_meshes.size():
		var mesh: MeshInstance3D = _rim_meshes[index]
		# So restaura o que ainda e nosso: nao apaga overlay alheio.
		if is_instance_valid(mesh) and mesh.material_overlay == _rim_material:
			mesh.material_overlay = _rim_previous[index]
	_rim_meshes.clear()
	_rim_previous.clear()
	_rim_target = null
