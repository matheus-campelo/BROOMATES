class_name AltarName
extends Label3D
## What a spell altar says above itself. It gives way to a sign: it fades while, from where the
## player looks, it would cover the title of a SignBoard behind it. A sign tells where the wizard
## is, and a step to the side shows the name again.

const FADE_S: float = 0.2
## Of a title, about one letter of ten: with less than that covered it is still read.
const COVERED: float = 0.1
## vision_occluder, docs/contracts/01-collision-layers.md.
const WALLS: int = 1 << 9


func _physics_process(delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null and eye.global_position.distance_to(global_position) < visibility_range_end:
		transparency = move_toward(transparency, float(covers_a_sign(eye)), delta / FADE_S)


func covers_a_sign(eye: Camera3D) -> bool:
	if eye.is_position_behind(global_position):
		return false
	# The box of a Label3D that turns to the eye is a cube, much higher than its words.
	var mine: Rect2 = _in_picture(eye, Transform3D(eye.global_basis, global_position),
			ThemeDB.fallback_font.get_multiline_string_size(text, horizontal_alignment, -1, font_size) * pixel_size)
	return get_tree().get_nodes_in_group(MeshMerge.STILL).any(func(node: Node) -> bool:
		return node is SignBoard and _covers(mine, eye, node.get_node(^"Title") as Label3D))


func _covers(mine: Rect2, eye: Camera3D, title: Label3D) -> bool:
	var from: Vector3 = eye.global_position
	var there: Vector3 = title.global_position
	var far_m: float = from.distance_to(there)
	if (not title.is_visible_in_tree() or far_m < from.distance_to(global_position)
			or far_m > title.visibility_range_end or eye.is_position_behind(there)
			or title.global_basis.z.dot(from - there) < 0.0):
		return false
	var words: AABB = title.get_aabb()
	var read: Rect2 = _in_picture(eye, title.global_transform, Vector2(words.size.x, words.size.y))
	return (mine.intersection(read).get_area() > COVERED * read.get_area()
			and get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(from, there, WALLS)).is_empty())


static func _in_picture(eye: Camera3D, middle: Transform3D, size: Vector2) -> Rect2:
	var seen: Rect2 = Rect2(eye.unproject_position(middle.origin), Vector2.ZERO)
	for side: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		seen = seen.expand(eye.unproject_position(middle * Vector3(size.x * side.x, size.y * side.y, 0.0)))
	return seen
