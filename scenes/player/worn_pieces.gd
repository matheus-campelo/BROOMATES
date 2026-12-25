class_name WornPieces
extends Node3D
## The hat and the beard of one wizard (GDD 4.1 and 6.3): those of the model, or others in
## their place on the same two bones, where they spring, shake with the voice and fly off
## in a tumble just the same.
##
## Tree: VisualRoot > WornPieces (Node3D)
##       '- a hidden loose copy of each piece, for DetachedProp and HatParachute
##       Skeleton3D > Mount (BoneAttachment3D, one for each slot that wears another look)
##       '- Holder (Node3D) > the piece

const BONES: Dictionary[StringName, StringName] = {&"hat": &"HatBone", &"beard": &"BeardBone"}
const POP_S: float = 0.4

## Null in the greybox, which wears nothing else.
var _skeleton: Skeleton3D = null
## Where each piece is while there is no skeleton.
var _sockets: Dictionary = {}
## What the wizard comes with, and what it wears now, by slot.
var _own: Dictionary = {}
var _own_loose: Dictionary = {}
var _worn: Dictionary = {}
var _loose: Dictionary = {}
var _looks: Dictionary[StringName, CosmeticData] = {}
var _mounts: Dictionary[StringName, BoneAttachment3D] = {}


func take_from_model(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	for slot: StringName in BONES:
		var piece: MeshInstance3D = skeleton.get_node_or_null(String(slot)) as MeshInstance3D
		if piece == null:
			push_error("The wizard's model has no '%s' to show or to lose" % slot)
		_own[slot] = piece
		_own_loose[slot] = _add_loose_copy(piece)
	_wear_own()


func take_from_greybox(meshes: Dictionary, templates: Dictionary, sockets: Dictionary) -> void:
	_own = meshes
	_own_loose = templates
	_sockets = sockets
	_wear_own()


## Those that take the colour of the player.
func own_loose_copies() -> Array:
	return _own_loose.values()


## Null is what the wizard comes with. A piece that is off the head stays off.
func wear(slot: StringName, cosmetic: CosmeticData) -> void:
	if cosmetic == _looks.get(slot) or _skeleton == null:
		return
	var was_shown: bool = is_shown(slot)
	set_shown(slot, false)
	if _mounts.has(slot):
		_mounts[slot].queue_free()
		_mounts.erase(slot)
		(_loose[slot] as Node).queue_free()
	_looks[slot] = cosmetic
	_worn[slot] = _own[slot] if cosmetic == null else _mount(slot, cosmetic.make_piece())
	_loose[slot] = _own_loose[slot] if cosmetic == null else _add_loose_copy(_worn[slot])
	set_shown(slot, was_shown)


func set_shown(slot: StringName, shown: bool) -> void:
	var piece: Node3D = _worn.get(slot) as Node3D
	if piece != null:
		piece.visible = shown
	else:
		push_error("The wizard has no '%s' to show or to hide" % slot)


func is_shown(slot: StringName) -> bool:
	var piece: Node3D = _worn.get(slot) as Node3D
	return piece != null and piece.visible


func loose_copy(slot: StringName) -> Node3D:
	return _loose.get(slot) as Node3D


func place_of(slot: StringName) -> Vector3:
	if _skeleton != null:
		var bone: int = _skeleton.find_bone(BONES[slot])
		if bone >= 0:
			return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin
	var socket: Node3D = _sockets.get(slot) as Node3D
	return socket.global_position if socket != null else global_position


func _wear_own() -> void:
	_worn = _own.duplicate()
	_loose = _own_loose.duplicate()


## A piece is drawn around its bone as the wizard stands, and the beard's bone is upside
## down: the holder turns it back.
func _mount(slot: StringName, piece: Node3D) -> Node3D:
	var mount: BoneAttachment3D = BoneAttachment3D.new()
	mount.bone_name = BONES[slot]
	_skeleton.add_child(mount)
	_mounts[slot] = mount
	var holder: Node3D = Node3D.new()
	holder.basis = _skeleton.get_bone_global_rest(_skeleton.find_bone(BONES[slot])).basis.inverse()
	mount.add_child(holder)
	holder.add_child(piece)
	piece.scale = Vector3.ONE * 0.3
	piece.create_tween().tween_property(piece, ^"scale", Vector3.ONE, POP_S).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return piece


## Without bones, and with its middle at the origin, which is what it spins around.
func _add_loose_copy(piece: Node3D) -> Node3D:
	var wrapper: Node3D = Node3D.new()
	wrapper.visible = false
	add_child(wrapper)
	if piece == null:
		return wrapper
	var copy: Node3D = piece.duplicate() as Node3D
	var meshes: Array[Node] = copy.find_children("*", "MeshInstance3D", true, false)
	if copy is MeshInstance3D:
		meshes.append(copy)
		(copy as MeshInstance3D).skeleton = NodePath("")
		(copy as MeshInstance3D).skin = null
	var room: AABB = (meshes[0] as MeshInstance3D).mesh.get_aabb()
	for part: MeshInstance3D in meshes:
		room = room.merge(part.mesh.get_aabb())
	copy.visible = true
	copy.transform = Transform3D(Basis.IDENTITY, -room.get_center())
	wrapper.add_child(copy)
	return wrapper
