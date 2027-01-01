class_name SignBoard
extends Node3D
## Any board or paper of the world with something to read: a title, and under it whatever
## else it says. The words take the size that the board has room for, so they never run over
## its edge nor over each other, whatever they come to say. The look is the scene's: wood
## (sign_board.tscn), promotion (sign_promo.tscn), paper (poster.tscn) or note (post_it.tscn).
## A board of the arena, on its post, also keeps carried items out of itself.
##
## Tree: SignBoard (Node3D, in the group of MeshMerge.STILL), its back on the wall, facing +Z
##       |- Frame (MeshInstance3D), the model at the size of this board
##       '- Title, Body (Label3D)

## How big the body is next to the title, and how much bigger it may get where a long title
## leaves room under it.
const BODY_TO_TITLE: float = 0.5
const MOST_BODY_TO_TITLE: float = 0.7
## Words smaller than 5 pixels at 1080p are not read, and would still cost a draw call.
const SEEN_M_PER_EM: float = 150.0
## The import of a model rounds its points, and leaves those of the middle a little to one side.
const MIDDLE_M: float = 0.001

## With one mesh, whose corners stretching moves whole: only what may grow crosses its middle.
@export var model: PackedScene:
	set(value):
		model = value
		_stretch()
@export var size: Vector2 = Vector2(2.0, 1.0):
	set(value):
		size = value
		_stretch()
		_write()
## Whether an item in somebody's hands passes under it instead of through it.
@export var keeps_carried_items: bool = false:
	set(value):
		keeps_carried_items = value
		_stretch()
## Between the edge and the words.
@export var margin_m: float = 0.14:
	set(value):
		margin_m = value
		_write()
@export var title: String = "":
	set(value):
		title = value
		_write()
@export_multiline var body: String = "":
	set(value):
		body = value
		_write()

var _is_whole: bool = false


## The modules of the market are merged before they enter the tree, when _ready is still to come.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		_is_whole = true
		_stretch()
		_write()
	elif what == NOTIFICATION_TRANSLATION_CHANGED:
		_write()


func _stretch() -> void:
	if not _is_whole:
		return
	var source: Node = model.instantiate()
	var plain: Mesh = (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	var bounds: Vector3 = plain.get_aabb().size
	var grow: Vector3 = Vector3(size.x - bounds.x, size.y - bounds.y, 0.0) * 0.5
	var arrays: Array = plain.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in points.size():
		points[index] += points[index].snappedf(MIDDLE_M).sign() * grow
	arrays[Mesh.ARRAY_VERTEX] = points
	var stretched: ArrayMesh = ArrayMesh.new()
	stretched.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	stretched.surface_set_material(0, plain.surface_get_material(0))
	($Frame as MeshInstance3D).mesh = stretched
	if keeps_carried_items:
		_block_carried_items(stretched.get_aabb())


## A shape that only a carried item sees.
func _block_carried_items(bounds: AABB) -> void:
	var shape_node: CollisionShape3D = get_node_or_null(^"CarryBlock/Shape") as CollisionShape3D
	if shape_node == null:
		var block: StaticBody3D = StaticBody3D.new()
		block.name = &"CarryBlock"
		block.collision_layer = CarryCollision.CARRY_UNDER_MASK
		block.collision_mask = 0
		add_child(block)
		shape_node = CollisionShape3D.new()
		shape_node.name = &"Shape"
		shape_node.shape = BoxShape3D.new()
		block.add_child(shape_node)
	(shape_node.shape as BoxShape3D).size = bounds.size
	shape_node.position = bounds.get_center()


func _write() -> void:
	if not _is_whole:
		return
	var room: Vector2 = size - Vector2.ONE * margin_m * 2.0
	var title_label: Label3D = $Title
	var body_label: Label3D = $Body
	var title_px: Vector2 = _pixels(title_label, title)
	var body_px: Vector2 = _pixels(body_label, body)
	var title_scale: float = _fit(title_px, Vector2(room.x, room.y * title_px.y
			/ maxf(title_px.y + body_px.y * BODY_TO_TITLE, 1.0)))
	var title_m: float = title_px.y * title_scale
	var body_scale: float = _fit(body_px, Vector2(room.x, room.y - title_m))
	if not title.is_empty():
		body_scale = minf(body_scale, title_scale * MOST_BODY_TO_TITLE)
	var body_m: float = body_px.y * body_scale
	_set_words(title_label, title, title_scale, body_m * 0.5)
	_set_words(body_label, body, body_scale, -title_m * 0.5)


func _pixels(label: Label3D, words: String) -> Vector2:
	return Vector2.ZERO if words.is_empty() else ThemeDB.fallback_font.get_multiline_string_size(
			tr(words), HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size)


## Meters for each pixel of the words.
func _fit(pixels: Vector2, room: Vector2) -> float:
	return minf(room.x / maxf(pixels.x, 1.0), room.y / maxf(pixels.y, 1.0))


func _set_words(label: Label3D, words: String, pixel_size: float, height: float) -> void:
	label.text = tr(words)
	label.visible = not words.is_empty()
	label.pixel_size = pixel_size
	label.position.y = height
	label.visibility_range_end = pixel_size * label.font_size * SEEN_M_PER_EM
